"""
Vendor Authentication Schemas

Request/response validation for vendor auth endpoints.
"""

from pydantic import BaseModel, Field
from typing import Optional


class VendorLogin(BaseModel):
    """Schema for vendor login request."""
    mobile_number: str = Field(..., min_length=10, max_length=15, pattern=r"^\d{10,15}$")
    password: str = Field(..., min_length=1)


class VendorLoginResponse(BaseModel):
    """Schema for vendor login response."""
    success: bool
    vendor_id: int
    name: str
    mobile_number: str
    message: str


class DeviceRegistration(BaseModel):
    """Schema for registering FCM token."""
    vendor_id: int
    fcm_token: str = Field(..., min_length=10)


class DeviceRegistrationResponse(BaseModel):
    """Schema for device registration response."""
    success: bool
    message: str
