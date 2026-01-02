/// AI Chat Screen
/// 
/// WhatsApp-style chat interface for natural language ordering.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../providers/chat_provider.dart';
import '../../providers/order_provider.dart';
import '../../services/voice_service.dart';
import '../../widgets/chat_bubble.dart';
import 'order_confirmation_screen.dart';

class AiChatScreen extends StatefulWidget {
  final String? prefilledItem;

  const AiChatScreen({super.key, this.prefilledItem});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final VoiceService _voiceService = VoiceService();
  final FocusNode _focusNode = FocusNode();
  
  bool _isListening = false;
  String _currentLanguage = 'en';

  @override
  void initState() {
    super.initState();
    _voiceService.initialize();
    
    // If item was pre-selected from menu, add it to the input
    if (widget.prefilledItem != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _textController.text = 'I want to order ${widget.prefilledItem}';
      });
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _voiceService.stopListening();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    _textController.clear();
    context.read<ChatProvider>().sendMessage(text);
    _scrollToBottom();
  }

  void _toggleVoiceInput() async {
    if (_isListening) {
      await _voiceService.stopListening();
      setState(() => _isListening = false);
    } else {
      setState(() => _isListening = true);
      await _voiceService.startListening(
        language: VoiceService.getLocaleForLanguage(_currentLanguage),
        onResult: (text) {
          setState(() => _isListening = false);
          if (text.isNotEmpty) {
            context.read<ChatProvider>().sendVoiceInput(text);
            _scrollToBottom();
          }
        },
        onError: (error) {
          setState(() => _isListening = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error)),
          );
        },
      );
    }
  }

  void _confirmOrder() async {
    final chatProvider = context.read<ChatProvider>();
    final orderProvider = context.read<OrderProvider>();
    
    final order = chatProvider.getPendingOrderAsOrder();
    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not parse order. Please try again.')),
      );
      return;
    }

    final createdOrder = await orderProvider.createOrder(order);
    if (createdOrder != null) {
      chatProvider.clearPendingOrder();
      
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => OrderConfirmationScreen(order: createdOrder),
        ),
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(orderProvider.error ?? 'Failed to create order')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = context.watch<ChatProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primaryOrange.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('🍲', style: TextStyle(fontSize: 20)),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Food Assistant',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Text(
                  chatProvider.isLoading ? 'Typing...' : 'Online',
                  style: TextStyle(
                    fontSize: 12,
                    color: chatProvider.isLoading 
                        ? AppTheme.primaryOrange 
                        : Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Language selector
          PopupMenuButton<String>(
            icon: const Icon(Icons.translate),
            tooltip: 'Change language',
            onSelected: (lang) => setState(() => _currentLanguage = lang),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'en', child: Text('English')),
              const PopupMenuItem(value: 'hi', child: Text('हिंदी')),
              const PopupMenuItem(value: 'mr', child: Text('मराठी')),
            ],
          ),
          // Clear chat
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: chatProvider.clearChat,
            tooltip: 'New conversation',
          ),
        ],
      ),
      body: Column(
        children: [
          // Chat messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(vertical: 16),
              itemCount: chatProvider.messages.length,
              itemBuilder: (context, index) {
                final message = chatProvider.messages[index];
                return ChatBubble(
                  message: message,
                  onConfirmOrder: message.hasOrder ? _confirmOrder : null,
                );
              },
            ),
          ),

          // Input area
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  // Voice input button
                  Container(
                    decoration: BoxDecoration(
                      color: _isListening 
                          ? AppTheme.warmRed.withOpacity(0.1)
                          : AppTheme.primaryOrange.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(
                        _isListening ? Icons.stop : Icons.mic,
                        color: _isListening 
                            ? AppTheme.warmRed 
                            : AppTheme.primaryOrange,
                      ),
                      onPressed: _toggleVoiceInput,
                      tooltip: _isListening ? 'Stop listening' : 'Voice input',
                    ),
                  ),
                  
                  const SizedBox(width: 8),
                  
                  // Text input
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      focusNode: _focusNode,
                      decoration: InputDecoration(
                        hintText: _getHintText(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: theme.scaffoldBackgroundColor,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                    ),
                  ),
                  
                  const SizedBox(width: 8),
                  
                  // Send button
                  Container(
                    decoration: const BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _sendMessage,
                      tooltip: 'Send message',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getHintText() {
    switch (_currentLanguage) {
      case 'hi':
        return 'अपना ऑर्डर लिखें...';
      case 'mr':
        return 'तुमचा ऑर्डर लिहा...';
      default:
        return 'Type your order...';
    }
  }
}
