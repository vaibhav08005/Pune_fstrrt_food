
import asyncio
import sys
import os
from sqlalchemy import select

# Add backend directory to path
sys.path.append(os.path.abspath(os.path.join(os.path.dirname(__file__), '../backend')))

from app.database import AsyncSessionLocal
from app.models.menu import MenuItem

async def seed_menu():
    async with AsyncSessionLocal() as db:
        print("🌱 Seeding menu items...")

        # 1. Misal Pav (Lunch, 60)
        misal = (await db.execute(select(MenuItem).where(MenuItem.name_en == "Misal Pav"))).scalar_one_or_none()
        if not misal:
            misal = MenuItem(
                name_en="Misal Pav",
                name_hi="मिसल पाव",
                name_mr="मिसळ पाव",
                description_en="Spicy curry with bread",
                price=60.0,
                meal_type="lunch",
                category="snacks",
                is_available=True,
                available_quantity=50
            )
            db.add(misal)
            print("Created Misal Pav")
        else:
            misal.price = 60.0
            misal.meal_type = "lunch"
            misal.is_available = True
            print("Updated Misal Pav")

        # 2. Pulav with Raita (Lunch, 80)
        pulav = (await db.execute(select(MenuItem).where(MenuItem.name_en == "Pulav with Raita"))).scalar_one_or_none()
        if not pulav:
            pulav = MenuItem(
                name_en="Pulav with Raita",
                name_hi="पुलाव रायता",
                name_mr="पुलाव रायता",
                description_en="Rice with yogurt side",
                price=80.0,
                meal_type="lunch",
                category="rice",
                is_available=True,
                available_quantity=30
            )
            db.add(pulav)
            print("Created Pulav with Raita")
        else:
            pulav.price = 80.0
            pulav.meal_type = "lunch"
            pulav.is_available = True
            print("Updated Pulav with Raita")

        # 3. Thali (Update)
        thali = (await db.execute(select(MenuItem).where(MenuItem.name_en == "Thali"))).scalar_one_or_none()
        if thali:
            thali.description_en = "3 Chapati + Tinde + Pulav"
            thali.special_subji_en = "Tinde"
            thali.meal_type = "both"
            thali.price = 100.0
            print("Updated Thali")

        # 4. Parathas (Ensure All Day)
        paratha_names = ["Aloo Paratha", "Paneer Paratha"]
        for name in paratha_names:
            item = (await db.execute(select(MenuItem).where(MenuItem.name_en == name))).scalar_one_or_none()
            if item:
                item.meal_type = "both"
                print(f"Updated {name} to All Day")

        await db.commit()
        print("✅ Menu seeding completed!")

if __name__ == "__main__":
    asyncio.run(seed_menu())
