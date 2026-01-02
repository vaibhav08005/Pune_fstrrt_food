/// App Configuration
/// 
/// Central place for all app-wide configuration values.

class AppConfig {
  // App Info
  static const String appName = 'Street Food Pune';
  static const String appVersion = '1.0.0';
  
  // Backend API
  // Change this to your actual server URL in production
  // Change this to your actual server URL in production
  // static const String apiBaseUrl = 'http://localhost:8000/api';
  // Use http://10.0.2.2:8000 for Android Emulator
  // static const String imageBaseUrl = 'http://localhost:8000';

  static const String apiBaseUrl = 'http://localhost:8000/api';
  static const String imageBaseUrl = 'http://localhost:8000';
  
  // For Android emulator, use: http://10.0.2.2:8000/api
  // For iOS simulator, use: http://localhost:8000/api
  // For physical device, use your computer's local IP
  
  // API Endpoints
  static const String menuEndpoint = '$apiBaseUrl/menu';
  static const String ordersEndpoint = '$apiBaseUrl/orders';
  static const String aiChatEndpoint = '$apiBaseUrl/ai/chat';
  static const String aiVoiceEndpoint = '$apiBaseUrl/ai/voice';
  static const String healthEndpoint = '$apiBaseUrl/health';
  
  // Timeouts
  static const int apiTimeoutSeconds = 30;
  static const int voiceListenTimeoutSeconds = 10;
  
  // Order Windows (for display only, validation happens on backend)
  static const String breakfastHours = '7:00 AM - 12:00 PM';
  static const String lunchHours = '8:00 AM - 4:00 PM';
  static const String dinnerHours = '4:00 PM - 10:00 PM';
  static const String lunchDiscountHours = '8:00 AM - 10:00 AM';
  static const String dinnerDiscountHours = '4:00 PM - 6:00 PM';
  static const double discountPercentage = 5.0;
  
  // UI Settings
  static const double defaultPadding = 16.0;
  static const double borderRadius = 12.0;
  
  // Chat Settings
  static const int maxMessageLength = 500;
  static const int maxChatHistoryLength = 50;
  
  // Vendor Info (for display)
  static const String vendorName = 'Street Food Pune';
  static const String vendorLocation = 'Hinjewadi Phase 2, Pune';
  static const String vendorPhone = '+91 98765 43210';
  // App download link for sharing (update with Play Store/App Store link)
  static const String appDownloadLink = 'https://drive.google.com/file/d/1iC2FnHFeCRbXUganQj7N6vIofdo3DSZV/view?usp=drive_link';
  // Shop address for Google Maps directions (Plus Code)
  static const String shopAddress = 'HPW2+VP Pimpri-Chinchwad, Maharashtra';
  
  // Private constructor to prevent instantiation
  AppConfig._();
}
