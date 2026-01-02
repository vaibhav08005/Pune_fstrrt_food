/// Menu Provider
/// 
/// State management for menu data.

import 'package:flutter/foundation.dart';
import '../models/menu_item.dart';
import '../services/api_service.dart';

class MenuProvider extends ChangeNotifier {
  final ApiService _api = ApiService();
  
  List<MenuItem> _items = [];
  List<MenuItem> _vendorItems = [];
  List<String> _currentMealTypes = [];
  bool _discountActive = false;
  double _discountPercentage = 0;
  String? _discountMessage;
  bool _isLoading = false;
  String? _error;
  
  // Getters
  List<MenuItem> get items => _items;
  List<MenuItem> get vendorItems => _vendorItems;
  List<String> get currentMealTypes => _currentMealTypes;
  bool get discountActive => _discountActive;
  double get discountPercentage => _discountPercentage;
  String? get discountMessage => _discountMessage;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasError => _error != null;
  
  /// Get items by category
  List<MenuItem> getItemsByCategory(String category) {
    return _items.where((item) => item.category == category).toList();
  }
  
  /// Get items for current meal type (Legacy - now filtered by UI)
  List<MenuItem> get availableItems {
    if (_currentMealTypes.isEmpty) return _items.where((i) => i.isAvailable).toList();
    return _items.where((item) {
      return item.isAvailable && 
             (_currentMealTypes.contains(item.mealType) || item.mealType == 'both');
    }).toList();
  }

  /// Update item meal type
  Future<bool> updateItemMealType(int itemId, String newMealType) async {
    final success = await _api.updateMenuItem(itemId, {'meal_type': newMealType});
    if (success) {
      final index = _items.indexWhere((item) => item.id == itemId);
      if (index != -1) {
        // Create new list to notify listeners properly
        final newItems = List<MenuItem>.from(_items);
        // Create updated item - using copyWith would be better but MenuItem doesn't have it
        // We'll just fetch menu again to be safe and simple, or update locally if critical
        await fetchMenu(); 
      }
    }
    return success;
  }

  /// Toggle item availability
  Future<bool> toggleItemAvailability(int itemId) async {
    final success = await _api.toggleItemAvailability(itemId);
    if (success) {
      final index = _vendorItems.indexWhere((item) => item.id == itemId);
      if (index != -1) {
        // Toggle locally
        final item = _vendorItems[index];
        _vendorItems[index] = MenuItem(
          id: item.id,
          nameEn: item.nameEn,
          nameHi: item.nameHi,
          nameMr: item.nameMr,
          price: item.price,
          halfPrice: item.halfPrice,
          availableQuantity: item.availableQuantity,
          mealType: item.mealType,
          category: item.category,
          isDynamic: item.isDynamic,
          imageUrl: item.imageUrl,
          isAvailable: !item.isAvailable, // Toggle
          descriptionEn: item.descriptionEn,
          descriptionHi: item.descriptionHi,
          descriptionMr: item.descriptionMr,
          specialSubjiEn: item.specialSubjiEn,
          specialSubjiHi: item.specialSubjiHi,
          specialSubjiMr: item.specialSubjiMr,
        );
        notifyListeners();
      }
    }
    return success;
  }
  
  /// Fetch menu from backend
  Future<void> fetchMenu({String? language}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final response = await _api.getMenu(language: language);
      _items = response.items;
      _currentMealTypes = response.currentMealTypes;
      _discountActive = response.discountActive;
      _discountPercentage = response.discountPercentage;
      _discountMessage = response.message;
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Refresh menu data
  Future<void> refresh({String? language}) async {
    await fetchMenu(language: language);
  }

  /// Add a new menu item
  Future<bool> addMenuItem(MenuItem item) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final newItem = await _api.createMenuItem(item);
      _vendorItems.add(newItem);
      _error = null;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetch full menu for vendor dashboard
  Future<void> fetchVendorMenu() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      _vendorItems = await _api.getAllMenuItems();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Find item by name (case-insensitive, checks all languages)
  MenuItem? findItemByName(String name) {
    final lowerName = name.toLowerCase();
    return _items.cast<MenuItem?>().firstWhere(
      (item) => 
        item!.nameEn.toLowerCase() == lowerName ||
        item.nameHi.toLowerCase() == lowerName ||
        item.nameMr.toLowerCase() == lowerName,
      orElse: () => null,
    );
  }
  
  /// Clear error state
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
