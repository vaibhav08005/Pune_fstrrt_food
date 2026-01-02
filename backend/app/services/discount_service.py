"""
Discount Service

Handles discount calculation based on order time and meal type.
Business rules:
- Lunch: 5% discount from 8:00 AM - 10:00 AM
- Dinner: 5% discount from 4:00 PM - 6:00 PM
"""

from datetime import datetime
from ..config import settings, is_discount_applicable, get_current_meal_type, get_ist_now


class DiscountService:
    """Service for calculating and applying discounts."""
    
    @staticmethod
    def calculate_discount(subtotal: float, current_hour: int, meal_type: str) -> tuple[float, float]:
        """
        Calculate discount amount based on time and meal type.
        
        Args:
            subtotal: Order subtotal before discount
            current_hour: Current hour (0-23)
            meal_type: "lunch" or "dinner"
            
        Returns:
            Tuple of (discount_percentage, discount_amount)
        """
        if is_discount_applicable(current_hour, meal_type):
            discount_percentage = settings.discount_percentage
            discount_amount = round(subtotal * (discount_percentage / 100), 2)
            return discount_percentage, discount_amount
        return 0.0, 0.0
    
    @staticmethod
    def is_discount_active_now() -> tuple[bool, float, str]:
        """
        Check if discount is currently active.
        
        Returns:
            Tuple of (is_active, discount_percentage, message)
        """
        current_hour = get_ist_now().hour
        meal_types = get_current_meal_type(current_hour)
        
        if not meal_types:
            return False, 0.0, "Currently outside order hours"
        
        # Check if discount applies to ANY active meal type
        for meal_type in meal_types:
            if is_discount_applicable(current_hour, meal_type):
                messages = {
                    "lunch": "🎉 5% early bird discount active until 10:00 AM!",
                    "dinner": "🎉 5% early bird discount active until 6:00 PM!"
                }
                # Return the first applicable discount found
                return True, settings.discount_percentage, messages.get(meal_type, "🎉 Discount active!")
        
        return False, 0.0, ""
    
    @staticmethod
    def get_discount_message(meal_type: str, language: str = "en") -> str:
        """
        Get localized discount message.
        
        Args:
            meal_type: "lunch" or "dinner"
            language: "en", "hi", or "mr"
        """
        messages = {
            "lunch": {
                "en": "5% discount applied for ordering before 10:00 AM!",
                "hi": "सुबह 10:00 बजे से पहले ऑर्डर करने पर 5% छूट!",
                "mr": "सकाळी 10:00 वाजेपूर्वी ऑर्डर केल्यावर 5% सवलत!"
            },
            "dinner": {
                "en": "5% discount applied for ordering before 6:00 PM!",
                "hi": "शाम 6:00 बजे से पहले ऑर्डर करने पर 5% छूट!",
                "mr": "संध्याकाळी 6:00 वाजेपूर्वी ऑर्डर केल्यावर 5% सवलत!"
            }
        }
        return messages.get(meal_type, {}).get(language, messages[meal_type]["en"])
