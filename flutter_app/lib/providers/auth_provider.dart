/// Authentication Provider
/// 
/// Manages vendor authentication state and FCM token registration.

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';

class AuthProvider extends ChangeNotifier {
  static const String _vendorIdKey = 'vendor_id';
  static const String _vendorMobileKey = 'vendor_mobile';
  static const String _vendorNameKey = 'vendor_name';
  
  int? _vendorId;
  String? _vendorMobile;
  String? _vendorName;
  bool _isLoading = false;
  String? _error;
  
  // Getters
  int? get vendorId => _vendorId;
  String? get vendorMobile => _vendorMobile;
  String? get vendorName => _vendorName;
  bool get isVendorLoggedIn => _vendorId != null;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  AuthProvider() {
    _loadSavedSession();
  }
  
  /// Load saved vendor session from storage
  Future<void> _loadSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    _vendorId = prefs.getInt(_vendorIdKey);
    _vendorMobile = prefs.getString(_vendorMobileKey);
    _vendorName = prefs.getString(_vendorNameKey);
    notifyListeners();
  }
  
  /// Vendor login with mobile number and password
  Future<bool> login(String mobileNumber, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/auth/vendor/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'mobile_number': mobileNumber,
          'password': password,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['success'] == true) {
          _vendorId = data['vendor_id'];
          _vendorMobile = data['mobile_number'];
          _vendorName = data['name'];
          
          // Save to storage
          final prefs = await SharedPreferences.getInstance();
          await prefs.setInt(_vendorIdKey, _vendorId!);
          await prefs.setString(_vendorMobileKey, _vendorMobile!);
          await prefs.setString(_vendorNameKey, _vendorName!);
          
          _isLoading = false;
          notifyListeners();
          return true;
        } else {
          _error = data['message'] ?? 'Login failed';
        }
      } else if (response.statusCode == 401) {
        _error = 'Invalid password';
      } else {
        final data = json.decode(response.body);
        _error = data['detail'] ?? 'Login failed: ${response.statusCode}';
      }
    } catch (e) {
      _error = 'Network error: $e';
    }
    
    _isLoading = false;
    notifyListeners();
    return false;
  }
  
  /// Register FCM token for push notifications
  Future<bool> registerFcmToken(String fcmToken) async {
    if (_vendorId == null) return false;
    
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/auth/vendor/register-device'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'vendor_id': _vendorId,
          'fcm_token': fcmToken,
        }),
      );
      
      return response.statusCode == 200;
    } catch (e) {
      print('Failed to register FCM token: $e');
      return false;
    }
  }
  
  /// Logout vendor
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_vendorIdKey);
    await prefs.remove(_vendorMobileKey);
    await prefs.remove(_vendorNameKey);
    
    _vendorId = null;
    _vendorMobile = null;
    _vendorName = null;
    _error = null;
    
    notifyListeners();
  }
  
  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
