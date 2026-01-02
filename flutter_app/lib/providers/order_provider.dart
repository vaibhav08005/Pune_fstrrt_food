/// Order Provider
/// 
/// State management for orders.

import 'package:flutter/foundation.dart';
import '../models/order.dart';
import '../services/api_service.dart';

class OrderProvider extends ChangeNotifier {
  final ApiService _api = ApiService();
  
  List<Order> _orders = [];
  Order? _currentOrder;
  bool _isLoading = false;
  String? _error;
  
  // Getters
  List<Order> get orders => _orders;
  Order? get currentOrder => _currentOrder;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasError => _error != null;
  
  /// Get active orders
  List<Order> get activeOrders => 
      _orders.where((o) => o.isActive).toList();
  
  /// Get orders by status
  List<Order> getOrdersByStatus(String status) =>
      _orders.where((o) => o.status == status).toList();
  
  /// Create a new order
  Future<Order?> createOrder(Order order) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final createdOrder = await _api.createOrder(order);
      _currentOrder = createdOrder;
      _orders.insert(0, createdOrder);
      _error = null;
      notifyListeners();
      return createdOrder;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Fetch orders (for vendor dashboard)
  Future<void> fetchOrders({String? status, String? mealType}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      _orders = await _api.getOrders(status: status, mealType: mealType);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Get order by order number
  Future<Order?> getOrder(String orderNumber) async {
    try {
      final order = await _api.getOrder(orderNumber);
      _currentOrder = order;
      notifyListeners();
      return order;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }
  
  /// Update order status (vendor dashboard)
  Future<bool> updateOrderStatus(int orderId, String status) async {
    try {
      final updatedOrder = await _api.updateOrderStatus(orderId, status);
      
      // Update in local list
      final index = _orders.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        _orders[index] = updatedOrder;
      }
      
      if (_currentOrder?.id == orderId) {
        _currentOrder = updatedOrder;
      }
      
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
  
  /// Set current order (after AI confirmation)
  void setCurrentOrder(Order order) {
    _currentOrder = order;
    notifyListeners();
  }
  
  /// Clear current order
  void clearCurrentOrder() {
    _currentOrder = null;
    notifyListeners();
  }
  
  /// Clear error state
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
