"""
Menu API Router

Endpoints for managing menu items:
- GET /menu - Get today's menu with availability
- POST /menu - Create a new menu item (vendor)
- PUT /menu/{id} - Update menu item (vendor)
- DELETE /menu/{id} - Remove menu item (vendor)
"""

from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import Optional

from ..database import get_db
from ..models.menu import MenuItem
from ..schemas.menu import (
    MenuItemCreate, 
    MenuItemUpdate, 
    MenuItemResponse, 
    MenuResponse
)
from ..config import get_current_meal_type, get_ist_now
from ..services.discount_service import DiscountService

router = APIRouter(prefix="/menu", tags=["Menu"])


@router.get("", response_model=MenuResponse)
async def get_menu(
    language: str = "en",
    meal_type: Optional[str] = None,
    db: AsyncSession = Depends(get_db)
):
    """
    Get today's menu with availability and discount information.
    
    - **language**: Response language (en, hi, mr)
    - **meal_type**: Filter by meal type (lunch, dinner, both)
    """
    current_hour = get_ist_now().hour
    current_meal_types = get_current_meal_type(current_hour)
    
    # Build query
    query = select(MenuItem).where(MenuItem.is_available == True)
    
    # Filter by meal type
    if meal_type:
        # If user requests specific meal type
        query = query.where(
            (MenuItem.meal_type == meal_type) | (MenuItem.meal_type == "both")
        )
    elif current_meal_types:
        # Show items for ANY of the currently active meal types, plus "both"
        query = query.where(
            (MenuItem.meal_type.in_(current_meal_types)) | (MenuItem.meal_type == "both")
        )
    
    
    result = await db.execute(query)
    items = result.scalars().all()
    
    # Check discount status
    discount_active, discount_percentage, discount_message = DiscountService.is_discount_active_now()
    
    return MenuResponse(
        items=[MenuItemResponse.model_validate(item) for item in items],
        current_meal_types=current_meal_types,
        discount_active=discount_active,
        discount_percentage=discount_percentage,
        message=discount_message if discount_active else None
    )


@router.get("/all", response_model=list[MenuItemResponse])
async def get_all_menu_items(db: AsyncSession = Depends(get_db)):
    """
    Get all menu items (for vendor dashboard).
    Includes unavailable items.
    """
    result = await db.execute(select(MenuItem))
    items = result.scalars().all()
    return [MenuItemResponse.model_validate(item) for item in items]


@router.get("/{item_id}", response_model=MenuItemResponse)
async def get_menu_item(item_id: int, db: AsyncSession = Depends(get_db)):
    """Get a specific menu item by ID."""
    result = await db.execute(select(MenuItem).where(MenuItem.id == item_id))
    item = result.scalar_one_or_none()
    
    if not item:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Menu item not found"
        )
    
    return MenuItemResponse.model_validate(item)


@router.post("", response_model=MenuItemResponse, status_code=status.HTTP_201_CREATED)
async def create_menu_item(
    item_data: MenuItemCreate,
    db: AsyncSession = Depends(get_db)
):
    """
    Create a new menu item (vendor only).
    
    In production, this would require authentication.
    """
    item = MenuItem(**item_data.model_dump())
    db.add(item)
    await db.commit()
    await db.refresh(item)
    
    return MenuItemResponse.model_validate(item)


@router.put("/{item_id}", response_model=MenuItemResponse)
async def update_menu_item(
    item_id: int,
    item_data: MenuItemUpdate,
    db: AsyncSession = Depends(get_db)
):
    """
    Update an existing menu item (vendor only).
    
    Useful for:
    - Updating daily availability
    - Changing Thali's daily sabji description
    - Adjusting prices
    - Adding new paratha specials
    """
    result = await db.execute(select(MenuItem).where(MenuItem.id == item_id))
    item = result.scalar_one_or_none()
    
    if not item:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Menu item not found"
        )
    
    # Update only provided fields
    update_data = item_data.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(item, field, value)
    
    await db.commit()
    await db.refresh(item)
    
    return MenuItemResponse.model_validate(item)


@router.delete("/{item_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_menu_item(item_id: int, db: AsyncSession = Depends(get_db)):
    """Delete a menu item (vendor only)."""
    result = await db.execute(select(MenuItem).where(MenuItem.id == item_id))
    item = result.scalar_one_or_none()
    
    if not item:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Menu item not found"
        )
    
    await db.delete(item)
    await db.commit()


@router.post("/{item_id}/toggle-availability", response_model=MenuItemResponse)
async def toggle_availability(item_id: int, db: AsyncSession = Depends(get_db)):
    """Quick toggle for item availability (vendor dashboard convenience)."""
    result = await db.execute(select(MenuItem).where(MenuItem.id == item_id))
    item = result.scalar_one_or_none()
    
    if not item:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Menu item not found"
        )
    
    item.is_available = not item.is_available
    await db.commit()
    await db.refresh(item)
    
    return MenuItemResponse.model_validate(item)


@router.put("/special/thali-sabji", response_model=MenuItemResponse)
async def update_thali_sabji(
    sabji_en: str,
    sabji_hi: str,
    sabji_mr: str,
    db: AsyncSession = Depends(get_db)
):
    """
    Update the "Today's Special Sabji" for the Thali.
    Finds the first menu item with category 'thali' and is_dynamic=True.
    """
    query = select(MenuItem).where(
        MenuItem.category == "thali",
        MenuItem.is_dynamic == True
    )
    result = await db.execute(query)
    item = result.scalar_one_or_none()
    
    if not item:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Dynamic Thali menu item not found"
        )
    
    item.special_subji_en = sabji_en
    item.special_subji_hi = sabji_hi
    item.special_subji_mr = sabji_mr
    
    # Also update description to reflect the change
    item.description_en = f"3 Chapati + {sabji_en} + Pulav"
    item.description_hi = f"3 चपाती + {sabji_hi} + पुलाव"
    item.description_mr = f"3 चपाती + {sabji_mr} + पुलाव"
    
    await db.commit()
    await db.refresh(item)
    
    return MenuItemResponse.model_validate(item)
