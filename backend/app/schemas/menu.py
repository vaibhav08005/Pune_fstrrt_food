"""
Menu Pydantic Schemas

Request/response validation for menu-related API endpoints.
"""

from pydantic import BaseModel, Field
from typing import Optional
from datetime import datetime


class MenuItemBase(BaseModel):
    """Base schema with common menu item fields."""
    name_en: str = Field(..., min_length=1, max_length=100, description="English name")
    name_hi: str = Field(..., min_length=1, max_length=100, description="Hindi name")
    name_mr: str = Field(..., min_length=1, max_length=100, description="Marathi name")
    description_en: Optional[str] = Field(None, description="English description")
    description_hi: Optional[str] = Field(None, description="Hindi description")
    description_mr: Optional[str] = Field(None, description="Marathi description")
    price: float = Field(..., gt=0, description="Price in INR")
    half_price: Optional[float] = Field(None, gt=0, description="Half portion price")
    meal_type: str = Field(default="both", pattern="^(breakfast|lunch|dinner|both)$")
    category: Optional[str] = Field(None, max_length=50, description="Category for grouping")
    is_dynamic: bool = Field(default=False, description="Is this a daily-changing item?")
    image_url: Optional[str] = Field(None, description="URL path to item image")
    special_subji_en: Optional[str] = Field(None, description="Current special sabji (English)")
    special_subji_hi: Optional[str] = Field(None, description="Current special sabji (Hindi)")
    special_subji_mr: Optional[str] = Field(None, description="Current special sabji (Marathi)")


class MenuItemCreate(MenuItemBase):
    """Schema for creating a new menu item."""
    available_quantity: int = Field(default=50, ge=0)
    is_available: bool = Field(default=True)


class MenuItemUpdate(BaseModel):
    """Schema for updating an existing menu item (all fields optional)."""
    name_en: Optional[str] = Field(None, min_length=1, max_length=100)
    name_hi: Optional[str] = Field(None, min_length=1, max_length=100)
    name_mr: Optional[str] = Field(None, min_length=1, max_length=100)
    description_en: Optional[str] = None
    description_hi: Optional[str] = None
    description_mr: Optional[str] = None
    price: Optional[float] = Field(None, gt=0)
    half_price: Optional[float] = Field(None, gt=0)
    available_quantity: Optional[int] = Field(None, ge=0)
    is_available: Optional[bool] = None
    meal_type: Optional[str] = Field(None, pattern="^(breakfast|lunch|dinner|both)$")
    category: Optional[str] = Field(None, max_length=50)
    is_dynamic: Optional[bool] = None
    image_url: Optional[str] = None
    special_subji_en: Optional[str] = None
    special_subji_hi: Optional[str] = None
    special_subji_mr: Optional[str] = None


class MenuItemResponse(BaseModel):
    """Schema for menu item API response."""
    id: int
    name_en: str
    name_hi: str
    name_mr: str
    description_en: Optional[str] = None
    description_hi: Optional[str] = None
    description_mr: Optional[str] = None
    price: float
    half_price: Optional[float] = None
    available_quantity: int
    is_available: bool
    meal_type: str
    category: Optional[str] = None
    is_dynamic: bool = False
    image_url: Optional[str] = None
    special_subji_en: Optional[str] = None
    special_subji_hi: Optional[str] = None
    special_subji_mr: Optional[str] = None
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None
    
    class Config:
        from_attributes = True


class MenuResponse(BaseModel):
    """Schema for full menu response with metadata."""
    items: list[MenuItemResponse]
    current_meal_types: list[str] = []
    discount_active: bool = False
    discount_percentage: float = 0.0
    message: Optional[str] = None
