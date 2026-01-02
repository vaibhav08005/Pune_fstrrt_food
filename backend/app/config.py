"""
Street Food Vendor AI Ordering App - Backend Configuration

This module handles all configuration settings including:
- API keys (loaded from environment)
- Business rules (order windows, discounts)
- Database settings
"""

import os
from datetime import time, datetime, timezone, timedelta
from pydantic_settings import BaseSettings
from typing import Optional

# Indian Standard Time offset (UTC+5:30)
IST = timezone(timedelta(hours=5, minutes=30))


def get_ist_now() -> datetime:
    """Get current datetime in Indian Standard Time (IST)."""
    return datetime.now(IST)


class Settings(BaseSettings):
    """Application settings loaded from environment variables."""
    
    # API Configuration
    app_name: str = "Street Food Vendor API"
    app_version: str = "1.0.0"
    debug: bool = True
    
    # Gemini API
    gemini_api_key: Optional[str] = None
    
    # Database
    database_url: str = "sqlite+aiosqlite:///./street_food.db"
    
    # Vendor Configuration
    vendor_name: str = "Street Food Pune"
    vendor_location: str = "Hinjewadi Phase 2, Pune"
    
    # Breakfast: 7:00 AM - 12:00 PM
    breakfast_start_hour: int = 7
    breakfast_end_hour: int = 12

    # Lunch: 8:00 AM - 4:00 PM
    lunch_start_hour: int = 8
    lunch_end_hour: int = 16
    lunch_discount_end_hour: int = 10
    
    # Dinner: 4:00 PM - 10:00 PM
    dinner_start_hour: int = 16
    dinner_end_hour: int = 22
    dinner_discount_end_hour: int = 18  # 5% discount until 6:00 PM
    
    # Discount percentage
    discount_percentage: float = 5.0
    
    # FCM Configuration for push notifications
    fcm_server_key: Optional[str] = None
    
    # Vendor authentication password
    vendor_password: str
    
    class Config:
        env_file = ".env"
        env_file_encoding = "utf-8"


# Global settings instance
settings = Settings()


def get_current_meal_type(hour: int) -> list[str]:
    """
    Determine the current meal type(s) based on the hour.
    Returns empty list if outside order windows.
    Possible values: "breakfast", "lunch", "dinner"
    """
    active_meals = []
    
    if settings.breakfast_start_hour <= hour < settings.breakfast_end_hour:
        active_meals.append("breakfast")
        
    if settings.lunch_start_hour <= hour < settings.lunch_end_hour:
        active_meals.append("lunch")
        
    if settings.dinner_start_hour <= hour < settings.dinner_end_hour:
        active_meals.append("dinner")
        
    return active_meals


def is_discount_applicable(hour: int, meal_type: str) -> bool:
    """
    Check if discount is applicable based on current time.
    Lunch: 5% discount from 8:00 AM - 10:00 AM
    Dinner: 5% discount from 4:00 PM - 6:00 PM
    """
    if meal_type == "lunch":
        return settings.lunch_start_hour <= hour < settings.lunch_discount_end_hour
    elif meal_type == "dinner":
        return settings.dinner_start_hour <= hour < settings.dinner_discount_end_hour
    return False
