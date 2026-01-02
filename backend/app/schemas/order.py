"""
Order Pydantic Schemas

Request/response validation for order-related API endpoints.
"""

from pydantic import BaseModel, Field
from typing import Optional
from datetime import datetime


class OrderItemSchema(BaseModel):
    """Schema for an individual item in an order."""
    item_id: int
    name: str
    quantity: int = Field(..., ge=1)
    price: float


class OrderCreate(BaseModel):
    """Schema for creating a new order (from parsed AI response)."""
    items: list[OrderItemSchema]
    pickup_time: str = Field(..., description="Pickup time like '12:30 PM'")
    meal_type: str = Field(..., pattern="^(lunch|dinner)$")
    language: str = Field(default="en", pattern="^(en|hi|mr)$")


class OrderResponse(BaseModel):
    """Schema for order API response."""
    id: int
    order_number: str
    items: list[dict]
    subtotal: float
    discount_percentage: float
    discount_amount: float
    total: float
    pickup_time: str
    meal_type: str
    status: str
    language: str
    created_at: Optional[datetime] = None
    
    class Config:
        from_attributes = True


class OrderStatusUpdate(BaseModel):
    """Schema for updating order status (vendor dashboard)."""
    status: str = Field(..., pattern="^(pending|confirmed|preparing|ready|completed|cancelled)$")


class OrderListResponse(BaseModel):
    """Schema for listing orders with pagination."""
    orders: list[OrderResponse]
    total: int
    page: int
    page_size: int
