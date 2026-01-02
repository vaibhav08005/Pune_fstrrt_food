/// Chat Provider
/// 
/// State management for AI chat conversations.

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/chat_message.dart';
import '../models/order.dart';
import '../services/api_service.dart';

class ChatProvider extends ChangeNotifier {
  final ApiService _api = ApiService();
  final Uuid _uuid = const Uuid();
  
  List<ChatMessage> _messages = [];
  String _sessionId = '';
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _pendingOrder;
  
  // Getters
  List<ChatMessage> get messages => _messages;
  String get sessionId => _sessionId;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic>? get pendingOrder => _pendingOrder;
  bool get hasPendingOrder => _pendingOrder != null && _pendingOrder!['order_ready'] == true;
  
  ChatProvider() {
    _startNewSession();
  }
  
  /// Start a new chat session
  void _startNewSession() {
    _sessionId = _uuid.v4();
    _messages = [];
    _pendingOrder = null;
    
    // Add welcome message
    _messages.add(ChatMessage.system(
      'नमस्कार! 🙏 Welcome to Street Food Pune!\n\n'
      'You can order in English, हिंदी, or मराठी.\n\n'
      'Just tell me what you\'d like to order!'
    ));
    
    notifyListeners();
  }
  
  /// Send a message to the AI
  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;
    
    // Add user message
    _messages.add(ChatMessage.user(text));
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    // Add loading indicator
    _messages.add(ChatMessage.loading());
    notifyListeners();
    
    try {
      final response = await _api.sendChatMessage(
        text,
        sessionId: _sessionId,
      );
      
      // Remove loading indicator
      _messages.removeWhere((m) => m.isLoading);
      
      // Add AI response
      final aiMessage = ChatMessage.ai(
        response['message_to_user'] ?? 'Sorry, I couldn\'t understand that.',
        orderData: response,
      );
      _messages.add(aiMessage);
      
      // Check if order is ready
      if (response['order_ready'] == true) {
        _pendingOrder = response;
      } else {
        _pendingOrder = null;
      }
      
      _error = null;
    } catch (e) {
      // Remove loading indicator
      _messages.removeWhere((m) => m.isLoading);
      
      // Add error message
      _messages.add(ChatMessage.system(
        'Sorry, I\'m having trouble connecting. Please try again.'
      ));
      
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Send voice input
  Future<void> sendVoiceInput(String transcribedText) async {
    await sendMessage(transcribedText);
  }
  
  /// Clear chat and start new session
  void clearChat() {
    _api.clearAiSession(_sessionId);
    _startNewSession();
  }
  
  /// Convert pending order to Order object
  Order? getPendingOrderAsOrder() {
    if (_pendingOrder == null) return null;
    
    try {
      final items = <OrderItem>[];
      final itemNames = _pendingOrder!['items'] as List;
      final quantities = _pendingOrder!['quantities'] as List;
      
      for (int i = 0; i < itemNames.length; i++) {
        items.add(OrderItem(
          itemId: i, // Will be resolved on backend
          name: itemNames[i],
          quantity: quantities[i],
          price: 0, // Will be calculated on backend
        ));
      }
      
      return Order(
        items: items,
        subtotal: (_pendingOrder!['subtotal'] as num).toDouble(),
        discountPercentage: _pendingOrder!['discount_applied'] == true ? 5.0 : 0,
        discountAmount: (_pendingOrder!['discount_amount'] as num).toDouble(),
        total: (_pendingOrder!['total'] as num).toDouble(),
        pickupTime: _pendingOrder!['pickup_time'] ?? '',
        mealType: _pendingOrder!['meal_type'] ?? 'lunch',
        status: 'pending',
        language: _pendingOrder!['language_detected'] ?? 'en',
      );
    } catch (e) {
      return null;
    }
  }
  
  /// Clear pending order after successful order creation
  void clearPendingOrder() {
    _pendingOrder = null;
    notifyListeners();
  }
  
  /// Clear error state
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
