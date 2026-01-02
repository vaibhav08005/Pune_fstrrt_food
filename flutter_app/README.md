# Street Food Pune - Flutter App

A Flutter mobile application for ordering street food in Pune.

## Getting Started

### Prerequisites

- Flutter SDK 3.10.0+
- Dart SDK 3.0.0+
- Android Studio / Xcode
- Backend server running (see `/backend`)

### Installation

```bash
# Get dependencies
flutter pub get

# Run in debug mode
flutter run

# Build for Android
flutter build apk

# Build for iOS
flutter build ios
```

### Configuration

1. Update API URL in `lib/config/app_config.dart`:
   - Android emulator: `http://10.0.2.2:8000/api`
   - iOS simulator: `http://localhost:8000/api`
   - Physical device: Use your computer's IP

## Project Structure

```
lib/
├── main.dart              # App entry point
├── config/
│   ├── app_config.dart    # Configuration constants
│   └── app_theme.dart     # Theme and colors
├── models/
│   ├── menu_item.dart     # Menu item model
│   ├── order.dart         # Order model
│   └── chat_message.dart  # Chat message model
├── providers/
│   ├── menu_provider.dart # Menu state
│   ├── order_provider.dart# Order state
│   └── chat_provider.dart # Chat/AI state
├── screens/
│   ├── customer/
│   │   ├── home_screen.dart
│   │   ├── ai_chat_screen.dart
│   │   └── order_confirmation_screen.dart
│   └── vendor/
│       ├── dashboard_screen.dart
│       └── menu_management_screen.dart
├── services/
│   ├── api_service.dart   # HTTP client
│   └── voice_service.dart # Speech-to-text
└── widgets/
    ├── menu_card.dart     # Menu item card
    ├── discount_banner.dart# Discount display
    └── chat_bubble.dart   # Chat messages
```

## Features

### Customer Features
- View today's menu with real-time availability
- Natural language ordering via AI chat
- Voice input for hands-free ordering
- Multilingual support (English, Hindi, Marathi)
- Automatic discount display

### Vendor Features
- Order management dashboard
- Real-time order status updates
- Menu availability toggle
- Quantity management

## Dependencies

| Package | Purpose |
|---------|---------|
| `provider` | State management |
| `http` | API communication |
| `speech_to_text` | Voice input |
| `shared_preferences` | Local storage |
| `intl` | Internationalization |

## iOS Siri Integration

The app includes App Intents for Siri:
- `OrderFoodIntent` - Place orders via voice
- `CheckMenuIntent` - Check menu availability

Located in `ios/Runner/AppIntents/`.

## Theming

The app uses a warm color palette inspired by Indian street food:
- Primary: Orange (#FF6B35)
- Secondary: Yellow (#FFB347)
- Accent: Green (#4CAF50)

Both light and dark themes are supported.
