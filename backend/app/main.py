"""
Street Food Vendor AI Ordering App - FastAPI Main Entry Point

This is the main FastAPI application that serves:
- Customer ordering APIs
- Vendor dashboard APIs
- Gemini AI integration for natural language ordering
"""

from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .database import init_db, AsyncSessionLocal
from .config import settings
from .routers import menu, orders, ai, auth
from .models.menu import MenuItem
from .models.vendor import Vendor
from fastapi.staticfiles import StaticFiles
import os


@asynccontextmanager
async def lifespan(app: FastAPI):
    """
    Application lifespan handler.
    - On startup: Initialize database and seed menu
    - On shutdown: Cleanup resources
    """
    # Startup
    await init_db()
    await seed_default_menu()
    yield
    # Shutdown (cleanup if needed)


app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
    description="""
    Street Food Vendor AI Ordering App API
    
    Features:
    - View today's menu with real-time availability
    - Natural language ordering via Gemini AI
    - Voice input support
    - Multilingual support (English, Hindi, Marathi)
    - Automatic discount calculation
    - Vendor dashboard for order management
    """,
    lifespan=lifespan
)

# CORS configuration - allow Flutter app to connect
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, restrict to app domains
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Register routers
app.include_router(menu.router, prefix="/api")
app.include_router(orders.router, prefix="/api")
app.include_router(ai.router, prefix="/api")
app.include_router(auth.router, prefix="/api")

# Mount static files
static_dir = os.path.join(os.path.dirname(__file__), "../static")
os.makedirs(static_dir, exist_ok=True)
app.mount("/static", StaticFiles(directory=static_dir), name="static")



@app.get("/")
async def root():
    """Root endpoint with API info."""
    return {
        "name": settings.app_name,
        "version": settings.app_version,
        "vendor": settings.vendor_name,
        "location": settings.vendor_location,
        "status": "running"
    }


@app.get("/api/health")
async def health_check():
    """Health check endpoint for monitoring."""
    return {
        "status": "healthy",
        "database": "connected",
        "ai_configured": settings.gemini_api_key is not None
    }


async def seed_default_menu():
    """
    Seed the database with default menu items if empty.
    
    Menu items based on user specification:
    - Misal Pav - ₹60 (Lunch)
    - Thali - ₹100 (Lunch/Dinner, dynamic sabji)
    - Aloo Paratha - ₹60 (Both)
    - Paneer Paratha - ₹80 (Both)
    - Pulav with Raita - ₹80 (Lunch)
    - Dal Rice - ₹70 (Dinner)
    """
    async with AsyncSessionLocal() as db:
        # Check if menu already seeded
        from sqlalchemy import select, func
        result = await db.execute(select(func.count()).select_from(MenuItem))
        count = result.scalar()
        
        if count > 0:
            return  # Already seeded
        
        default_items = [
            MenuItem(
                name_en="Misal Pav",
                name_hi="मिसल पाव",
                name_mr="मिसळ पाव",
                price=60.0,
                available_quantity=50,
                meal_type="lunch",
                category="snack",
                is_dynamic=False,
                image_url="/static/images/misal_pav.jpg"
            ),
            MenuItem(
                name_en="Thali",
                name_hi="थाली",
                name_mr="थाळी",
                description_en="3 Chapati + Sabji + Pulav (Today's special)",
                description_hi="3 चपाती + सब्जी + पुलाव (आज की स्पेशल)",
                description_mr="3 चपाती + भाजी + पुलाव (आजची स्पेशल)",
                price=100.0,
                available_quantity=30,
                meal_type="both",
                category="thali",
                is_dynamic=True,  # Sabji changes daily
                image_url="/static/images/thali.jpg",
                special_subji_en="Aloo Gobi",
                special_subji_hi="आलू गोभी",
                special_subji_mr="आलू गोभी"
            ),
            MenuItem(
                name_en="Aloo Paratha",
                name_hi="आलू पराठा",
                name_mr="आलू पराठा",
                price=60.0,
                available_quantity=40,
                meal_type="both",
                category="paratha",
                is_dynamic=False,
                image_url="/static/images/aloo_paratha.jpg"
            ),
            MenuItem(
                name_en="Paneer Paratha",
                name_hi="पनीर पराठा",
                name_mr="पनीर पराठा",
                price=80.0,
                available_quantity=30,
                meal_type="both",
                category="paratha",
                is_dynamic=False,
                image_url="/static/images/paneer_paratha.jpg"
            ),
            MenuItem(
                name_en="Pulav with Raita",
                name_hi="पुलाव रायता के साथ",
                name_mr="पुलाव रायत्यासोबत",
                price=80.0,
                half_price=50.0,  # Half portion price
                available_quantity=25,
                meal_type="lunch",
                category="rice",
                is_dynamic=False,
                image_url="/static/images/pulav.jpg"
            ),
            MenuItem(
                name_en="Dal Rice",
                name_hi="दाल चावल",
                name_mr="डाळ भात",
                price=70.0,
                half_price=40.0,  # Half portion price
                available_quantity=30,
                meal_type="dinner",
                category="rice",
                is_dynamic=False,
                image_url="/static/images/dal_rice.jpg"
            ),
            # Litti Chokha
            MenuItem(
                name_en="Litti Chokha",
                name_hi="लिट्टी चोखा",
                name_mr="लिट्टी चोखा",
                description_en="Traditional wood-fired littis served with spicy chokha",
                description_hi="पारंपरिक लकड़ी से बनी लिट्टी और तीखा चोखा",
                description_mr="पारंपारिक चुलीवरची लिट्टी आणि तिखट चोखा",
                price=80.0,
                available_quantity=25,
                meal_type="dinner",
                category="main",
                is_dynamic=False,
                is_available=False,  # Enable on Saturday/Sunday
                image_url="/static/images/litti_chokha.jpg"
            ),
            # New Items requested
            MenuItem(
                name_en="Maggi",
                name_hi="मैगी",
                name_mr="मॅगी",
                price=50.0,
                available_quantity=50,
                meal_type="both",
                category="snack",
                is_dynamic=False,
                image_url="/static/images/maggi.jpg"
            ),
            MenuItem(
                name_en="Matki Bhel",
                name_hi="मटकी भेल",
                name_mr="मटकी भेळ",
                price=50.0,
                available_quantity=40,
                meal_type="both",
                category="snack",
                is_dynamic=False,
                image_url="/static/images/matki_bhel.jpg"
            ),
            MenuItem(
                name_en="Roti",
                name_hi="रोटी",
                name_mr="पोळी",
                price=10.0,
                available_quantity=100,
                meal_type="both",
                category="paratha", # Using closest category
                is_dynamic=False,
                image_url="/static/images/roti.jpg"
            ),
            MenuItem(
                name_en="Poha",
                name_hi="पोहा",
                name_mr="पोहे",
                price=25.0,
                available_quantity=60,
                meal_type="breakfast",
                category="snack",
                is_dynamic=False,
                image_url="/static/images/poha.jpg"
            ),
        ]
        
        for item in default_items:
            db.add(item)
        
        await db.commit()
        print("✅ Default menu items seeded successfully!")


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host="0.0.0.0", port=8000, reload=True)
