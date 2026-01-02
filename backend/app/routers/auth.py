"""
Authentication API Router

Endpoints for vendor authentication and device registration.
"""

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from datetime import datetime

from ..database import get_db
from ..models.vendor import Vendor
from ..schemas.vendor import (
    VendorLogin,
    VendorLoginResponse,
    DeviceRegistration,
    DeviceRegistrationResponse
)
from ..config import settings

router = APIRouter(prefix="/auth", tags=["Authentication"])


@router.post("/vendor/login", response_model=VendorLoginResponse)
async def vendor_login(
    login_data: VendorLogin,
    db: AsyncSession = Depends(get_db)
):
    """
    Vendor login with mobile number and password.
    
    Password is validated against the configured vendor_password.
    """
    # Validate password
    if login_data.password != settings.vendor_password:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid password"
        )
    
    # Check if vendor exists
    result = await db.execute(
        select(Vendor).where(Vendor.mobile_number == login_data.mobile_number)
    )
    vendor = result.scalar_one_or_none()
    
    if not vendor:
        # Auto-create vendor for MVP
        vendor = Vendor(
            mobile_number=login_data.mobile_number,
            name="Vendor",
            is_active=True
        )
        db.add(vendor)
        await db.commit()
        await db.refresh(vendor)
    
    # Update last login
    vendor.last_login = datetime.utcnow()
    await db.commit()
    
    return VendorLoginResponse(
        success=True,
        vendor_id=vendor.id,
        name=vendor.name,
        mobile_number=vendor.mobile_number,
        message="Login successful"
    )


@router.post("/vendor/register-device", response_model=DeviceRegistrationResponse)
async def register_device(
    registration: DeviceRegistration,
    db: AsyncSession = Depends(get_db)
):
    """
    Register FCM token for push notifications.
    
    Call this after login to enable order notifications.
    """
    result = await db.execute(
        select(Vendor).where(Vendor.id == registration.vendor_id)
    )
    vendor = result.scalar_one_or_none()
    
    if not vendor:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Vendor not found"
        )
    
    vendor.fcm_token = registration.fcm_token
    await db.commit()
    
    return DeviceRegistrationResponse(
        success=True,
        message="Device registered for notifications"
    )


@router.get("/vendor/{vendor_id}")
async def get_vendor(vendor_id: int, db: AsyncSession = Depends(get_db)):
    """Get vendor details by ID."""
    result = await db.execute(
        select(Vendor).where(Vendor.id == vendor_id)
    )
    vendor = result.scalar_one_or_none()
    
    if not vendor:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Vendor not found"
        )
    
    return vendor.to_dict()
