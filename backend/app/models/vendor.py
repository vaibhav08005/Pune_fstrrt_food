"""
Vendor Model

Represents a vendor with mobile number and FCM token for notifications.
"""

from sqlalchemy import Column, Integer, String, Boolean, DateTime
from sqlalchemy.sql import func
from ..database import Base


class Vendor(Base):
    """
    Database model for vendors.
    
    For MVP, we support a single vendor who logs in via mobile number.
    FCM token is used for push notifications when orders are placed.
    """
    __tablename__ = "vendors"
    
    id = Column(Integer, primary_key=True, index=True)
    
    # Mobile number (primary identifier)
    mobile_number = Column(String(15), unique=True, index=True, nullable=False)
    
    # Vendor name
    name = Column(String(100), default="Vendor")
    
    # FCM token for push notifications
    fcm_token = Column(String(500), nullable=True)
    
    # Status
    is_active = Column(Boolean, default=True)
    
    # Timestamps
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    last_login = Column(DateTime(timezone=True), nullable=True)
    
    def to_dict(self) -> dict:
        """Convert to dictionary for API response."""
        return {
            "id": self.id,
            "mobile_number": self.mobile_number,
            "name": self.name,
            "is_active": self.is_active,
            "created_at": self.created_at.isoformat() if self.created_at else None
        }
