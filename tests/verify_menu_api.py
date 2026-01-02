
import sys
import os
import pytest
from unittest.mock import AsyncMock, MagicMock

# Add backend directory to path
sys.path.append(os.path.abspath(os.path.join(os.path.dirname(__file__), '../backend')))

from app.routers.menu import get_menu
from app.models.menu import MenuItem

@pytest.mark.asyncio
async def test_get_menu_returns_all_items():
    # Mock DB session
    mock_db = AsyncMock()
    mock_result = MagicMock()
    
    # Create mock items with different meal types
    defaults = {
        "name_hi": "Test", "name_mr": "Test", 
        "available_quantity": 10, "is_dynamic": False,
        "price": 100, "is_available": True
    }
    items = [
        MenuItem(id=1, name_en="Lunch Item", meal_type="lunch", **defaults),
        MenuItem(id=2, name_en="Dinner Item", meal_type="dinner", **defaults),
        MenuItem(id=3, name_en="Breakfast Item", meal_type="breakfast", **defaults),
        MenuItem(id=4, name_en="Both Item", meal_type="both", **defaults),
    ]
    
    mock_result.scalars.return_value.all.return_value = items
    mock_db.execute.return_value = mock_result
    
    # Call get_menu without specific meal_type filter
    response = await get_menu(db=mock_db)
    
    # Verify all items are returned
    assert len(response.items) == 4
    print("\n✅ PASS: API returned all 4 items regardless of current time")
    
    # Verify current_meal_types is populated (it relies on actual time logic which is mocked/or real)
    print(f"Current meal types detected: {response.current_meal_types}")

if __name__ == "__main__":
    # verification script hack to run async test
    import asyncio
    asyncio.run(test_get_menu_returns_all_items())
