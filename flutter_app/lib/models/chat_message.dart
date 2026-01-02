/// Chat Message Model
/// 
/// Represents a message in the AI chat interface.

enum MessageType { user, ai, system }

class ChatMessage {
  final String id;
  final String text;
  final MessageType type;
  final DateTime timestamp;
  final bool isLoading;
  final Map<String, dynamic>? orderData;
  
  ChatMessage({
    required this.id,
    required this.text,
    required this.type,
    required this.timestamp,
    this.isLoading = false,
    this.orderData,
  });
  
  /// Check if this message contains a confirmed order
  bool get hasOrder => orderData != null && orderData!['order_ready'] == true;
  
  /// Create a user message
  factory ChatMessage.user(String text) {
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      type: MessageType.user,
      timestamp: DateTime.now(),
    );
  }
  
  /// Create an AI response message
  factory ChatMessage.ai(String text, {Map<String, dynamic>? orderData}) {
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      type: MessageType.ai,
      timestamp: DateTime.now(),
      orderData: orderData,
    );
  }
  
  /// Create a loading placeholder message
  factory ChatMessage.loading() {
    return ChatMessage(
      id: 'loading',
      text: '',
      type: MessageType.ai,
      timestamp: DateTime.now(),
      isLoading: true,
    );
  }
  
  /// Create a system message (for errors, info, etc.)
  factory ChatMessage.system(String text) {
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      type: MessageType.system,
      timestamp: DateTime.now(),
    );
  }
}
