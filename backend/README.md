# Street Food Vendor API - Backend

## Quick Start

```bash
# Create virtual environment
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Set environment variable for Gemini API key
export GEMINI_API_KEY="your-api-key-here"

# Run the server
uvicorn app.main:app --reload
```

## API Endpoints

### Menu
- `GET /api/menu` - Get today's menu
- `GET /api/menu/all` - Get all menu items (vendor)
- `POST /api/menu` - Create menu item (vendor)
- `PUT /api/menu/{id}` - Update menu item (vendor)
- `DELETE /api/menu/{id}` - Delete menu item (vendor)

### Orders
- `POST /api/orders` - Create new order
- `GET /api/orders` - List orders (vendor)
- `GET /api/orders/{order_number}` - Get order by number
- `PUT /api/orders/{id}/status` - Update order status (vendor)

### AI Chat
- `POST /api/ai/chat` - Process customer message
- `POST /api/ai/voice` - Process voice input
- `GET /api/ai/status` - Check AI service status
- `DELETE /api/ai/session/{id}` - Clear session

## Environment Variables

| Variable | Description | Required |
|----------|-------------|----------|
| `GEMINI_API_KEY` | Google Gemini API key | Yes |
| `DATABASE_URL` | SQLite connection string | No (default: sqlite) |
| `DEBUG` | Enable debug mode | No (default: true) |
