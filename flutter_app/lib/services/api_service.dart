/// API Service
/// 
/// Handles all HTTP communication with the backend API.

import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/menu_item.dart';
import '../models/order.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();
  
  final http.Client _client = http.Client();
  final Duration _timeout = Duration(seconds: AppConfig.apiTimeoutSeconds);
  
  /// Get headers for API requests
  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
  
  // ==================== MENU ENDPOINTS ====================
  
  /// Fetch today's menu with availability and discount info
  Future<MenuResponse> getMenu({String? language, String? mealType}) async {
    final queryParams = <String, String>{};
    if (language != null) queryParams['language'] = language;
    if (mealType != null) queryParams['meal_type'] = mealType;
    
    final uri = Uri.parse(AppConfig.menuEndpoint).replace(queryParameters: queryParams);
    
    try {
      final response = await _client.get(uri, headers: _headers).timeout(_timeout);
      
      if (response.statusCode == 200) {
        return MenuResponse.fromJson(json.decode(response.body));
      } else {
        throw ApiException('Failed to fetch menu: ${response.statusCode}');
      }
    } on TimeoutException {
      throw ApiException('Connection timeout. Please try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }
  
  /// Fetch all menu items (including unavailable ones) for vendor
  Future<List<MenuItem>> getAllMenuItems() async {
    try {
      final response = await _client.get(
        Uri.parse('${AppConfig.menuEndpoint}/all'),
        headers: _headers,
      ).timeout(_timeout);
      
      if (response.statusCode == 200) {
        return (json.decode(response.body) as List)
            .map((item) => MenuItem.fromJson(item))
            .toList();
      } else {
        throw ApiException('Failed to fetch menu items');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }

  /// Create a new menu item (vendor)
  Future<MenuItem> createMenuItem(MenuItem item) async {
    try {
      final response = await _client.post(
        Uri.parse(AppConfig.menuEndpoint),
        headers: _headers,
        body: json.encode(item.toJson()),
      ).timeout(_timeout);
      
      if (response.statusCode == 201) {
        return MenuItem.fromJson(json.decode(response.body));
      } else {
        throw ApiException('Failed to create menu item');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }

  /// Update menu item description (for vendor dashboard)
  Future<bool> updateMenuItemDescription(
    int itemId, {
    String? descriptionEn,
    String? descriptionHi,
    String? descriptionMr,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (descriptionEn != null) body['description_en'] = descriptionEn;
      if (descriptionHi != null) body['description_hi'] = descriptionHi;
      if (descriptionMr != null) body['description_mr'] = descriptionMr;
      
      final response = await _client.put(
        Uri.parse('${AppConfig.menuEndpoint}/$itemId'),
        headers: _headers,
        body: json.encode(body),
      ).timeout(_timeout);
      
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Update generic menu item fields (e.g., meal_type)
  Future<bool> updateMenuItem(int itemId, Map<String, dynamic> data) async {
    try {
      final response = await _client.put(
        Uri.parse('${AppConfig.menuEndpoint}/$itemId'),
        headers: _headers,
        body: json.encode(data),
      ).timeout(_timeout);
      
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Update Thali specific sabji (special section)
  Future<bool> updateThaliSabji({
    required String sabjiEn,
    required String sabjiHi,
    required String sabjiMr,
  }) async {
    try {
      final queryParams = {
        'sabji_en': sabjiEn,
        'sabji_hi': sabjiHi,
        'sabji_mr': sabjiMr,
      };
      
      final uri = Uri.parse('${AppConfig.menuEndpoint}/special/thali-sabji')
          .replace(queryParameters: queryParams);
      
      final response = await _client.put(
        uri,
        headers: _headers,
      ).timeout(_timeout);
      
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
  
  /// Toggle item availability
  Future<bool> toggleItemAvailability(int itemId) async {
    try {
      final response = await _client.post(
        Uri.parse('${AppConfig.menuEndpoint}/$itemId/toggle-availability'),
        headers: _headers,
      ).timeout(_timeout);
      
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
  
  // ==================== ORDER ENDPOINTS ====================
  
  /// Create a new order
  Future<Order> createOrder(Order order) async {
    try {
      final response = await _client.post(
        Uri.parse(AppConfig.ordersEndpoint),
        headers: _headers,
        body: json.encode(order.toJson()),
      ).timeout(_timeout);
      
      if (response.statusCode == 201) {
        return Order.fromJson(json.decode(response.body));
      } else {
        final error = json.decode(response.body);
        throw ApiException(error['detail'] ?? 'Failed to create order');
      }
    } on TimeoutException {
      throw ApiException('Connection timeout. Please try again.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }
  
  /// Get order by order number
  Future<Order> getOrder(String orderNumber) async {
    try {
      final response = await _client.get(
        Uri.parse('${AppConfig.ordersEndpoint}/$orderNumber'),
        headers: _headers,
      ).timeout(_timeout);
      
      if (response.statusCode == 200) {
        return Order.fromJson(json.decode(response.body));
      } else {
        throw ApiException('Order not found');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }
  
  /// Get list of orders (for vendor dashboard)
  Future<List<Order>> getOrders({String? status, String? mealType}) async {
    final queryParams = <String, String>{};
    if (status != null) queryParams['status'] = status;
    if (mealType != null) queryParams['meal_type'] = mealType;
    
    final uri = Uri.parse(AppConfig.ordersEndpoint).replace(queryParameters: queryParams);
    
    try {
      final response = await _client.get(uri, headers: _headers).timeout(_timeout);
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return (data['orders'] as List).map((o) => Order.fromJson(o)).toList();
      } else {
        throw ApiException('Failed to fetch orders');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }
  
  /// Update order status (for vendor dashboard)
  Future<Order> updateOrderStatus(int orderId, String status) async {
    try {
      final response = await _client.put(
        Uri.parse('${AppConfig.ordersEndpoint}/$orderId/status'),
        headers: _headers,
        body: json.encode({'status': status}),
      ).timeout(_timeout);
      
      if (response.statusCode == 200) {
        return Order.fromJson(json.decode(response.body));
      } else {
        throw ApiException('Failed to update order status');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }
  
  // ==================== AI CHAT ENDPOINTS ====================
  
  /// Send a chat message to Gemini AI
  Future<Map<String, dynamic>> sendChatMessage(
    String message, {
    String sessionId = 'default',
    String language = 'auto',
  }) async {
    try {
      final response = await _client.post(
        Uri.parse(AppConfig.aiChatEndpoint),
        headers: _headers,
        body: json.encode({
          'message': message,
          'session_id': sessionId,
          'language': language,
        }),
      ).timeout(_timeout);
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw ApiException('AI service error');
      }
    } on TimeoutException {
      throw ApiException('AI is thinking too long. Please try again.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }
  
  /// Send transcribed voice input to AI
  Future<Map<String, dynamic>> sendVoiceMessage(
    String transcribedText, {
    String sessionId = 'default',
  }) async {
    try {
      final response = await _client.post(
        Uri.parse(AppConfig.aiVoiceEndpoint),
        headers: _headers,
        body: json.encode({
          'transcribed_text': transcribedText,
          'session_id': sessionId,
        }),
      ).timeout(_timeout);
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw ApiException('Voice processing error');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }
  
  /// Clear AI session
  Future<void> clearAiSession(String sessionId) async {
    try {
      await _client.delete(
        Uri.parse('${AppConfig.apiBaseUrl}/ai/session/$sessionId'),
        headers: _headers,
      ).timeout(_timeout);
    } catch (e) {
      // Silently fail - clearing session is not critical
    }
  }
  
  // ==================== HEALTH CHECK ====================
  
  /// Check if backend is reachable
  Future<bool> checkHealth() async {
    try {
      final response = await _client.get(
        Uri.parse(AppConfig.healthEndpoint),
        headers: _headers,
      ).timeout(const Duration(seconds: 5));
      
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}

/// Custom exception for API errors
class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  
  @override
  String toString() => message;
}
