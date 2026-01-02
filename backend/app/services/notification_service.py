"""
Notification Service

Handles sending push notifications via Firebase Cloud Messaging (FCM).
"""

import httpx
from typing import Optional
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from ..models.vendor import Vendor
from ..config import settings


class NotificationService:
    """Service for sending FCM push notifications."""
    
    FCM_URL = "https://fcm.googleapis.com/fcm/send"
    
    def __init__(self, db: AsyncSession):
        self.db = db
    
    async def notify_vendor_new_order(
        self,
        order_number: str,
        items_count: int,
        total: float,
        pickup_time: str
    ) -> bool:
        """
        Send push notification to all active vendors about a new order.
        
        Returns True if notification was sent successfully.
        """
        # Get all active vendors with FCM tokens
        result = await self.db.execute(
            select(Vendor).where(
                Vendor.is_active == True,
                Vendor.fcm_token.isnot(None)
            )
        )
        vendors = result.scalars().all()
        
        if not vendors:
            print("No vendors with FCM tokens found")
            return False
        
        # Prepare notification payload
        notification_data = {
            "title": "🍽️ New Order Received!",
            "body": f"Order {order_number}: {items_count} item(s) - ₹{total:.0f}\nPickup: {pickup_time}",
            "click_action": "FLUTTER_NOTIFICATION_CLICK",
            "sound": "default"
        }
        
        data_payload = {
            "order_number": order_number,
            "type": "new_order",
            "items_count": str(items_count),
            "total": str(total),
            "pickup_time": pickup_time
        }
        
        success = False
        for vendor in vendors:
            result = await self._send_fcm_notification(
                vendor.fcm_token,
                notification_data,
                data_payload
            )
            if result:
                success = True
        
        return success
    
    async def _send_fcm_notification(
        self,
        fcm_token: str,
        notification: dict,
        data: dict
    ) -> bool:
        """Send FCM notification to a specific device."""
        if not settings.fcm_server_key:
            print("FCM server key not configured")
            return False
        
        headers = {
            "Authorization": f"key={settings.fcm_server_key}",
            "Content-Type": "application/json"
        }
        
        payload = {
            "to": fcm_token,
            "notification": notification,
            "data": data,
            "priority": "high"
        }
        
        try:
            async with httpx.AsyncClient() as client:
                response = await client.post(
                    self.FCM_URL,
                    json=payload,
                    headers=headers,
                    timeout=10.0
                )
                
                if response.status_code == 200:
                    result = response.json()
                    if result.get("success", 0) > 0:
                        print(f"FCM notification sent successfully")
                        return True
                    else:
                        print(f"FCM notification failed: {result}")
                        return False
                else:
                    print(f"FCM request failed: {response.status_code}")
                    return False
                    
        except Exception as e:
            print(f"FCM notification error: {e}")
            return False
