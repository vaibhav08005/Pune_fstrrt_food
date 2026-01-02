"""
Menu Item Model

Represents a food item on the vendor's menu with multilingual support.
Supports dynamic items like "Today's Special Paratha" or changing Thali sabji.
"""

from sqlalchemy import Column, Integer, String, Float, Boolean, DateTime, Text
from sqlalchemy.sql import func
from ..database import Base


class MenuItem(Base):
    """
    Database model for menu items.
    
    Supports:
    - Multilingual names (English, Hindi, Marathi)
    - Dynamic descriptions (e.g., "Today's sabji: Aloo Gobi")
    - Meal type restrictions (lunch/dinner/both)
    - Availability tracking
    - Category for grouping (e.g., "paratha" for dynamic paratha items)
    """
    __tablename__ = "menu_items"
    
    id = Column(Integer, primary_key=True, index=True)
    
    # Multilingual names
    name_en = Column(String(100), nullable=False)  # English name
    name_hi = Column(String(100), nullable=False)  # Hindi name
    name_mr = Column(String(100), nullable=False)  # Marathi name
    
    # Dynamic description (e.g., "Today: Aloo Gobi" for Thali)
    description_en = Column(Text, nullable=True)
    description_hi = Column(Text, nullable=True)
    description_mr = Column(Text, nullable=True)
    
    # Special item of the day (e.g., "Aloo Gobi")
    special_subji_en = Column(String(100), nullable=True)
    special_subji_hi = Column(String(100), nullable=True)
    special_subji_mr = Column(String(100), nullable=True)
    
    # Pricing
    price = Column(Float, nullable=False)
    
    # Half portion price (nullable - only for items that offer half portions)
    half_price = Column(Float, nullable=True)
    
    # Image URL (relative path like /static/images/item.jpg)
    image_url = Column(String(255), nullable=True)
    
    # Availability
    available_quantity = Column(Integer, default=50)
    is_available = Column(Boolean, default=True)
    
    # Meal type: "lunch", "dinner", or "both"
    meal_type = Column(String(10), default="both")
    
    # Category for grouping (paratha, thali, rice, etc.)
    # Helps with suggesting alternatives
    category = Column(String(50), nullable=True)
    
    # Is this a dynamic/special item that changes daily?
    is_dynamic = Column(Boolean, default=False)
    
    # Timestamps
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())
    
    def get_name(self, language: str = "en") -> str:
        """Get item name in specified language."""
        names = {
            "en": self.name_en,
            "hi": self.name_hi,
            "mr": self.name_mr
        }
        return names.get(language, self.name_en)
    
    def get_description(self, language: str = "en") -> str:
        """Get item description in specified language."""
        descriptions = {
            "en": self.description_en,
            "hi": self.description_hi,
            "mr": self.description_mr
        }
        return descriptions.get(language) or ""
    
    def to_dict(self, language: str = "en") -> dict:
        """Convert to dictionary for API response."""
        return {
            "id": self.id,
            "name": self.get_name(language),
            "name_en": self.name_en,
            "name_hi": self.name_hi,
            "name_mr": self.name_mr,
            "description": self.get_description(language),
            "price": self.price,
            "half_price": self.half_price,
            "available_quantity": self.available_quantity,
            "is_available": self.is_available,
            "meal_type": self.meal_type,
            "category": self.category,
            "is_dynamic": self.is_dynamic,
            "image_url": self.image_url,
            "special_subji_en": self.special_subji_en,
            "special_subji_hi": self.special_subji_hi,
            "special_subji_mr": self.special_subji_mr
        }
