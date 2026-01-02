"""
Order Model

Represents a customer order with items, quantities, and status tracking.
"""

from sqlalchemy import Column, Integer, String, Float, Boolean, DateTime, JSON
from sqlalchemy.sql import func
from ..database import Base
import uuid


class Order(Base):
    """
    Database model for customer orders.
    
    Order lifecycle:
    1. pending - Order placed by customer
    2. confirmed - Order auto-accepted (MVP: all orders auto-accept)
    3. preparing - Vendor started preparing
    4. ready - Order ready for pickup
    5. completed - Customer picked up order
    6. cancelled - Order was cancelled
    """
    __tablename__ = "orders"
    
    id = Column(Integer, primary_key=True, index=True)
    
    # Unique order number for customer reference (e.g., "ORD-ABC123")
    order_number = Column(String(20), unique=True, index=True)
    
    # Order items stored as JSON array
    # Format: [{"item_id": 1, "name": "Misal Pav", "quantity": 2, "price": 60}]
    items = Column(JSON, nullable=False)
    
    # Pricing breakdown
    subtotal = Column(Float, nullable=False)
    discount_percentage = Column(Float, default=0.0)
    discount_amount = Column(Float, default=0.0)
    total = Column(Float, nullable=False)
    
    # Pickup details
    pickup_time = Column(String(20), nullable=False)  # e.g., "12:30 PM"
    meal_type = Column(String(10), nullable=False)  # "lunch" or "dinner"
    
    # Order status
    status = Column(String(20), default="confirmed")  # Auto-confirmed for MVP
    
    # Customer's preferred language for notifications
    language = Column(String(5), default="en")
    
    # Timestamps
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())
    
    @staticmethod
    def generate_order_number() -> str:
        """Generate a unique, human-readable order number."""
        short_uuid = uuid.uuid4().hex[:6].upper()
        return f"ORD-{short_uuid}"
    
    def to_dict(self) -> dict:
        """Convert to dictionary for API response."""
        return {
            "id": self.id,
            "order_number": self.order_number,
            "items": self.items,
            "subtotal": self.subtotal,
            "discount_percentage": self.discount_percentage,
            "discount_amount": self.discount_amount,
            "total": self.total,
            "pickup_time": self.pickup_time,
            "meal_type": self.meal_type,
            "status": self.status,
            "language": self.language,
            "created_at": self.created_at.isoformat() if self.created_at else None
        }
