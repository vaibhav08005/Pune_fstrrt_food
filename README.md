# Street Food Vendor AI Ordering App

A production-ready AI-powered food ordering app for a street food vendor in Pune (Hinjewadi Phase 2). Built with **Flutter** (mobile) and **FastAPI** (backend).

## 🌟 Features

- **Natural Language Ordering** - Order using Marathi, Hindi, or English via chat or voice
- **Gemini AI Integration** - Smart order parsing with context awareness
- **Multilingual Support** - Full support for English, Hindi, and Marathi
- **Siri Integration** - Order directly through Siri on iOS
- **Discount System** - Automatic 5% early-bird discounts
- **Vendor Dashboard** - Manage menu and track live orders

## 📱 Demo

### Customer Flow
1. **View Menu** - See today's available items with prices
2. **Order via AI** - Chat naturally: "मला 2 मिसळ पाव द्या"
3. **Confirm Order** - Review items, discount, and total
4. **Pay at Counter** - Cash payment when picking up

### Siri Commands
- "Order lunch from Street Food Pune"
- "Is poha available at Street Food Pune?"
- "What's on the menu at Street Food Pune?"

## 🚀 Quick Start

### Backend

```bash
cd backend

# Create virtual environment
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Set Gemini API key
export GEMINI_API_KEY="your-api-key"

# Run server
uvicorn app.main:app --reload
```

### Flutter App

```bash
cd flutter_app

# Get dependencies
flutter pub get

# Run on device/emulator
flutter run
```

## 📂 Project Structure

```
antigravity_project/
├── backend/                    # FastAPI backend
│   ├── app/
│   │   ├── main.py            # App entry point
│   │   ├── config.py          # Configuration
│   │   ├── database.py        # SQLite setup
│   │   ├── models/            # Database models
│   │   ├── schemas/           # Pydantic schemas
│   │   ├── routers/           # API endpoints
│   │   ├── services/          # Business logic
│   │   └── prompts/           # Gemini prompts
│   └── requirements.txt
│
├── flutter_app/               # Flutter mobile app
│   ├── lib/
│   │   ├── main.dart
│   │   ├── config/            # App configuration
│   │   ├── models/            # Data models
│   │   ├── providers/         # State management
│   │   ├── screens/           # UI screens
│   │   ├── services/          # API & voice
│   │   └── widgets/           # Reusable widgets
│   ├── ios/Runner/AppIntents/ # Siri integration
│   └── pubspec.yaml
│
└── README.md
```

## 🍽️ Default Menu

| Item | Hindi | Marathi | Price | Available |
|------|-------|---------|-------|-----------|
| Misal Pav | मिसल पाव | मिसळ पाव | ₹60 | Lunch |
| Thali | थाली | थाळी | ₹100 | All Day |
| Aloo Paratha | आलू पराठा | आलू पराठा | ₹60 | All Day |
| Paneer Paratha | पनीर पराठा | पनीर पराठा | ₹80 | All Day |
| Pulav with Raita | पुलाव रायता | पुलाव रायता | ₹80 | Lunch |
| Dal Rice | दाल चावल | डाळ भात | ₹70 | Dinner |

## ⏰ Order Windows & Discounts

| Meal | Order Hours | Discount Period | Discount |
|------|-------------|-----------------|----------|
| Lunch | 8:00 AM - 1:00 PM | 8:00 - 10:00 AM | 5% |
| Dinner | 4:00 PM - 10:00 PM | 4:00 - 6:00 PM | 5% |

## 🔌 API Endpoints

### Menu
- `GET /api/menu` - Get today's menu
- `PUT /api/menu/{id}` - Update menu item

### Orders
- `POST /api/orders` - Create new order
- `GET /api/orders` - List orders
- `PUT /api/orders/{id}/status` - Update order status

### AI Chat
- `POST /api/ai/chat` - Send message to AI
- `POST /api/ai/voice` - Process voice input

## 🤖 Gemini AI Behavior

The AI is configured to:
- Detect language automatically
- Respond in the user's language
- Validate order time windows
- Apply discounts when eligible
- Suggest alternatives for unavailable items
- Calculate totals correctly

## 📱 iOS Siri Setup

1. Build the app for iOS
2. Open Settings > Siri & Search
3. Enable "Street Food Pune"
4. Use phrases like "Hey Siri, order lunch from Street Food Pune"

## 🔧 Configuration

### Environment Variables (Backend)

| Variable | Description | Default |
|----------|-------------|---------|
| `GEMINI_API_KEY` | Google Gemini API key | Required |
| `DATABASE_URL` | Database connection string | SQLite |
| `DEBUG` | Enable debug mode | `true` |

### Flutter Config

Edit `lib/config/app_config.dart`:
- `apiBaseUrl` - Backend server URL
- `vendorName` - Display name for the vendor
- `vendorLocation` - Pickup location

## 📄 License

MIT License - Built for educational and pilot deployment purposes.
