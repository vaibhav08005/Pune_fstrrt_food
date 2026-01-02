"""
Order Service

Handles order creation, validation, and business logic.
"""

from datetime import datetime
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import Optional

from ..models.order import Order
from ..models.menu import MenuItem
from ..schemas.order import OrderCreate
from ..config import settings, get_current_meal_type, get_ist_now
from .discount_service import DiscountService
from .notification_service import NotificationService


class OrderService:
    """Service for managing orders."""
    
    def __init__(self, db: AsyncSession):
        self.db = db
        self.discount_service = DiscountService()
        self.notification_service = NotificationService(db)
    
    async def create_order(self, order_data: OrderCreate) -> Order:
        """
        Create a new order with discount calculation.
        
        Args:
            order_data: Validated order creation data
            
        Returns:
            Created Order instance
        """
        # Calculate subtotal
        subtotal = sum(item.price * item.quantity for item in order_data.items)
        
        # Calculate discount
        current_hour = get_ist_now().hour
        discount_percentage, discount_amount = self.discount_service.calculate_discount(
            subtotal, current_hour, order_data.meal_type
        )
        
        # Calculate total
        total = round(subtotal - discount_amount, 2)
        
        # Create order
        order = Order(
            order_number=Order.generate_order_number(),
            items=[
                {
                    "item_id": item.item_id,
                    "name": item.name,
                    "quantity": item.quantity,
                    "price": item.price
                }
                for item in order_data.items
            ],
            subtotal=subtotal,
            discount_percentage=discount_percentage,
            discount_amount=discount_amount,
            total=total,
            pickup_time=order_data.pickup_time,
            meal_type=order_data.meal_type,
            status="confirmed",  # Auto-confirm for MVP
            language=order_data.language
        )
        
        self.db.add(order)
        await self.db.commit()
        await self.db.refresh(order)
        
        # Update inventory (decrease available quantities)
        await self._update_inventory(order_data.items)
        
        # Notify vendor about new order
        items_count = sum(item.quantity for item in order_data.items)
        await self.notification_service.notify_vendor_new_order(
            order_number=order.order_number,
            items_count=items_count,
            total=total,
            pickup_time=order_data.pickup_time
        )
        
        return order
    
    async def _update_inventory(self, items: list) -> None:
        """Decrease available quantity for ordered items."""
        for item in items:
            result = await self.db.execute(
                select(MenuItem).where(MenuItem.id == item.item_id)
            )
            menu_item = result.scalar_one_or_none()
            if menu_item:
                menu_item.available_quantity = max(0, menu_item.available_quantity - item.quantity)
        await self.db.commit()
    
    async def get_order_by_number(self, order_number: str) -> Optional[Order]:
        """Get an order by its order number."""
        result = await self.db.execute(
            select(Order).where(Order.order_number == order_number)
        )
        return result.scalar_one_or_none()
    
    async def get_orders(
        self, 
        status: Optional[str] = None,
        meal_type: Optional[str] = None,
        page: int = 1,
        page_size: int = 20
    ) -> tuple[list[Order], int]:
        """
        Get orders with optional filtering and pagination.
        
        Returns:
            Tuple of (orders list, total count)
        """
        query = select(Order)
        
        if status:
            query = query.where(Order.status == status)
        if meal_type:
            query = query.where(Order.meal_type == meal_type)
        
        # Order by newest first
        query = query.order_by(Order.created_at.desc())
        
        # Get total count
        from sqlalchemy import func
        count_query = select(func.count()).select_from(Order)
        if status:
            count_query = count_query.where(Order.status == status)
        if meal_type:
            count_query = count_query.where(Order.meal_type == meal_type)
        
        count_result = await self.db.execute(count_query)
        total = count_result.scalar()
        
        # Apply pagination
        query = query.offset((page - 1) * page_size).limit(page_size)
        
        result = await self.db.execute(query)
        orders = result.scalars().all()
        
        return list(orders), total
    
    async def update_order_status(self, order_id: int, new_status: str) -> Optional[Order]:
        """Update the status of an order."""
        result = await self.db.execute(
            select(Order).where(Order.id == order_id)
        )
        order = result.scalar_one_or_none()
        
        if order:
            order.status = new_status
            await self.db.commit()
            await self.db.refresh(order)
        
        return order
    
    @staticmethod
    def validate_order_time(pickup_time: str, meal_type: str) -> tuple[bool, str]:
        """
        Validate that the pickup time is within allowed order window.
        
        Returns:
            Tuple of (is_valid, error_message)
        """
        current_hour = get_ist_now().hour
        current_meal_types = get_current_meal_type(current_hour)
        
        if not current_meal_types:
            if current_hour < settings.breakfast_start_hour:
                return False, f"Orders open at {settings.breakfast_start_hour}:00 AM for breakfast"
            elif current_hour < settings.lunch_start_hour: # Should be covered above but safe fallback
                return False, f"Orders open at {settings.lunch_start_hour}:00 AM for lunch"
            elif current_hour < settings.dinner_start_hour:
                return False, f"Orders closed. Dinner orders open at {settings.dinner_start_hour - 12}:00 PM"
            else:
                return False, "Orders closed for today. Please order tomorrow!"
        
        # Allow orders if meal_type matches ANY current meal OR if it's "both" (all-day items)
        if meal_type not in current_meal_types and meal_type != "both":
            return False, f"Currently accepting {', '.join(current_meal_types)} orders only"
        
        return True, ""
