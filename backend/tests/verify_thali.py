
import asyncio
import httpx

async def test_thali_update():
    async with httpx.AsyncClient(base_url="http://localhost:8000") as client:
        # Update Thali Special
        print("Updating Thali special sabji...")
        response = await client.put(
            "/api/menu/special/thali-sabji",
            params={
                "sabji_en": "Paneer Masala",
                "sabji_hi": "पनीर मसाला",
                "sabji_mr": "पनीर मसाला"
            }
        )
        print(f"Update Status: {response.status_code}")
        if response.status_code == 200:
            print(f"Response: {response.json()['description_en']}")
        
        # Verify in menu
        print("\nFetching menu...")
        response = await client.get("/api/menu")
        items = response.json()['items']
        thali = next(item for item in items if "Thali" in item['name_en'] or item['category'] == 'thali')
        print(f"Thali Description (EN): {thali['description_en']}")
        print(f"Thali Special Sabji (EN): {thali['special_subji_en']}")

if __name__ == "__main__":
    try:
        asyncio.run(test_thali_update())
    except Exception as e:
        print(f"Test failed: {e}. (Make sure the server is running)")
