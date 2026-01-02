"""
Orders API Router

Endpoints for managing orders:
- POST /orders - Create a new order
- GET /orders - List orders (vendor dashboard)
- GET /orders/{order_number} - Get order by order number
- PUT /orders/{id}/status - Update order status (vendor)
"""

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.ext.asyncio import AsyncSession
from typing import Optional

from ..database import get_db
from ..schemas.order import (
    OrderCreate,
    OrderResponse,
    OrderStatusUpdate,
    OrderListResponse
)
from ..services.order_service import OrderService

router = APIRouter(prefix="/orders", tags=["Orders"])


@router.post("", response_model=OrderResponse, status_code=status.HTTP_201_CREATED)
async def create_order(
    order_data: OrderCreate,
    db: AsyncSession = Depends(get_db)
):
    """
    Create a new order.
    
    This endpoint is typically called after AI has parsed and confirmed the order.
    Orders are auto-confirmed (no manual approval needed for MVP).
    
    Returns:
        Created order with order number, totals, and discount info
    """
    order_service = OrderService(db)
    
    # Validate order time
    is_valid, error_msg = order_service.validate_order_time(
        order_data.pickup_time, 
        order_data.meal_type
    )
    if not is_valid:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=error_msg
        )
    
    # Create the order
    order = await order_service.create_order(order_data)
    
    return OrderResponse.model_validate(order)


@router.get("", response_model=OrderListResponse)
async def list_orders(
    status_filter: Optional[str] = Query(None, alias="status"),
    meal_type: Optional[str] = None,
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    db: AsyncSession = Depends(get_db)
):
    """
    List orders with optional filtering and pagination.
    
    For vendor dashboard to see incoming and active orders.
    
    - **status**: Filter by order status (pending, confirmed, preparing, ready, completed, cancelled)
    - **meal_type**: Filter by meal type (lunch, dinner)
    - **page**: Page number (1-indexed)
    - **page_size**: Items per page (max 100)
    """
    order_service = OrderService(db)
    orders, total = await order_service.get_orders(
        status=status_filter,
        meal_type=meal_type,
        page=page,
        page_size=page_size
    )
    
    return OrderListResponse(
        orders=[OrderResponse.model_validate(o) for o in orders],
        total=total,
        page=page,
        page_size=page_size
    )


@router.get("/{order_number}", response_model=OrderResponse)
async def get_order(order_number: str, db: AsyncSession = Depends(get_db)):
    """
    Get an order by its order number.
    
    Customers can use this to check their order status.
    """
    order_service = OrderService(db)
    order = await order_service.get_order_by_number(order_number)
    
    if not order:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Order not found"
        )
    
    return OrderResponse.model_validate(order)


@router.put("/{order_id}/status", response_model=OrderResponse)
async def update_order_status(
    order_id: int,
    status_update: OrderStatusUpdate,
    db: AsyncSession = Depends(get_db)
):
    """
    Update order status (vendor dashboard).
    
    Status flow:
    - confirmed → preparing (vendor starts cooking)
    - preparing → ready (order ready for pickup)
    - ready → completed (customer picked up)
    - Any status → cancelled (order cancelled)
    """
    order_service = OrderService(db)
    order = await order_service.update_order_status(order_id, status_update.status)
    
    if not order:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Order not found"
        )
    
    return OrderResponse.model_validate(order)


@router.get("/active/count")
async def get_active_orders_count(db: AsyncSession = Depends(get_db)):
    """
    Get count of active orders (for dashboard badge).
    
    Active = pending, confirmed, or preparing
    """
    order_service = OrderService(db)
    
    counts = {}
    for status in ["confirmed", "preparing", "ready"]:
        orders, total = await order_service.get_orders(status=status, page=1, page_size=1)
        counts[status] = total
    
    return {
        "active_count": counts["confirmed"] + counts["preparing"],
        "ready_count": counts["ready"],
        "by_status": counts
    }
