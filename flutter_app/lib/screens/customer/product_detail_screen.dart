/// Product Detail Screen
/// 
/// Shows product details with ordering options.

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../../config/app_config.dart';
import '../../config/app_theme.dart';
import '../../models/menu_item.dart';
import '../../models/order.dart';
import '../../providers/menu_provider.dart';
import '../../providers/order_provider.dart';
import 'order_confirmation_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final MenuItem item;
  final String language;

  const ProductDetailScreen({
    super.key,
    required this.item,
    this.language = 'en',
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;
  bool _isOrdering = false;
  bool _isHalfPortion = false;  // Portion selection
  
  // Time picker state
  late int _selectedHour;
  late int _selectedMinute;
  late bool _isAM;

  @override
  void initState() {
    super.initState();
    _initDefaultPickupTime();
  }

  void _initDefaultPickupTime() {
    final now = DateTime.now();
    final pickupTime = now.add(const Duration(minutes: 30));
    
    // Convert to 12-hour format
    int hour = pickupTime.hour;
    _isAM = hour < 12;
    if (hour == 0) {
      hour = 12;
    } else if (hour > 12) {
      hour -= 12;
    }
    
    _selectedHour = hour;
    _selectedMinute = pickupTime.minute;
  }

  String get _pickupTime {
    // Convert back to 24-hour format for backend
    int hour24 = _selectedHour;
    if (_isAM && hour24 == 12) {
      hour24 = 0;
    } else if (!_isAM && hour24 != 12) {
      hour24 += 12;
    }
    return '${hour24.toString().padLeft(2, '0')}:${_selectedMinute.toString().padLeft(2, '0')}';
  }
  
  /// Get the current active price based on portion selection
  double get _activePrice {
    if (_isHalfPortion && widget.item.hasHalfPortion) {
      return widget.item.halfPrice!;
    }
    return widget.item.price;
  }

  bool get _canOrder => 
      widget.item.isAvailable && 
      widget.item.availableQuantity > 0 &&
      _quantity <= widget.item.availableQuantity;

  void _incrementQuantity() {
    if (_quantity < widget.item.availableQuantity) {
      setState(() => _quantity++);
    }
  }

  void _decrementQuantity() {
    if (_quantity > 1) {
      setState(() => _quantity--);
    }
  }

  Future<void> _placeOrder() async {
    if (!_canOrder || _isOrdering) return;

    setState(() => _isOrdering = true);

    final menuProvider = context.read<MenuProvider>();
    final orderProvider = context.read<OrderProvider>();

    // Build item name with portion info
    String itemName = widget.item.getName(widget.language);
    if (_isHalfPortion && widget.item.hasHalfPortion) {
      itemName = '$itemName (Half)';
    }

    // Create order item with correct price based on portion
    final orderItem = OrderItem(
      itemId: widget.item.id,
      name: itemName,
      quantity: _quantity,
      price: _activePrice,
    );

    // Calculate totals
    final subtotal = orderItem.total;
    final discountPercentage = menuProvider.discountActive ? menuProvider.discountPercentage : 0.0;
    final discountAmount = subtotal * (discountPercentage / 100);
    final total = subtotal - discountAmount;

    // Determine the correct meal type for submission
    // Backend only accepts 'lunch' or 'dinner', not 'both'
    String orderMealType = widget.item.mealType;
    if (orderMealType == 'both') {
      // Determine based on current time
      final currentHour = DateTime.now().hour;
      orderMealType = (currentHour >= 17) ? 'dinner' : 'lunch';
    }

    // Create order
    final order = Order(
      items: [orderItem],
      subtotal: subtotal,
      discountPercentage: discountPercentage,
      discountAmount: discountAmount,
      total: total,
      pickupTime: _pickupTime,
      mealType: orderMealType,
      status: 'pending',
      language: widget.language,
    );

    final createdOrder = await orderProvider.createOrder(order);

    setState(() => _isOrdering = false);

    if (createdOrder != null) {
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
        SnackBar(
          content: Text(orderProvider.error ?? 'Failed to create order'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final menuProvider = context.watch<MenuProvider>();
    
    // Build image URL
    String? fullImageUrl;
    if (widget.item.imageUrl != null) {
      final baseUrl = AppConfig.imageBaseUrl;
      final imagePath = widget.item.imageUrl!;
      
      if (baseUrl.endsWith('/') && imagePath.startsWith('/')) {
        fullImageUrl = baseUrl + imagePath.substring(1);
      } else if (!baseUrl.endsWith('/') && !imagePath.startsWith('/')) {
        fullImageUrl = '$baseUrl/$imagePath';
      } else {
        fullImageUrl = baseUrl + imagePath;
      }
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Hero image with back button
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppTheme.primaryOrange,
            leading: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(230),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black87),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: fullImageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: fullImageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Shimmer.fromColors(
                        baseColor: Colors.grey[300]!,
                        highlightColor: Colors.grey[100]!,
                        child: Container(color: Colors.white),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: AppTheme.primaryOrange.withAlpha(50),
                        child: const Center(
                          child: Icon(Icons.restaurant, size: 80, color: Colors.white54),
                        ),
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppTheme.primaryOrange,
                            AppTheme.primaryOrange.withAlpha(200),
                          ],
                        ),
                      ),
                      child: const Center(
                        child: Icon(Icons.restaurant, size: 80, color: Colors.white54),
                      ),
                    ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              transform: Matrix4.translationValues(0, -24, 0),
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name and availability
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          widget.item.getName(widget.language),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _buildAvailabilityBadge(),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Meal type
                  _MealTypeBadge(mealType: widget.item.mealType),

                  const SizedBox(height: 16),

                  // Price with discount
                  Row(
                    children: [
                      Text(
                        '₹${widget.item.price.toStringAsFixed(0)}',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: AppTheme.primaryOrange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (menuProvider.discountActive) ...[
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            gradient: AppTheme.discountGradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${menuProvider.discountPercentage.toStringAsFixed(0)}% OFF',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  
                  // Portion selector (for items with half portion)
                  if (widget.item.hasHalfPortion) ...[
                    const SizedBox(height: 16),
                    _buildPortionSelector(),
                  ],

                  const SizedBox(height: 24),

                  // Description
                  if (widget.item.getDescription(widget.language)?.isNotEmpty == true) ...[
                    Text(
                      'Description',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.item.getDescription(widget.language)!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[700],
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  const Divider(),
                  const SizedBox(height: 16),

                  // Quantity selector
                  Text(
                    'Quantity',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildQuantitySelector(),

                  const SizedBox(height: 24),

                  // Pickup time selector
                  Text(
                    'Pickup Time',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildPickupTimeSelector(),

                  const SizedBox(height: 32),

                  // Order summary
                  _buildOrderSummary(menuProvider),

                  const SizedBox(height: 24),

                  // Add to order button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _canOrder && !_isOrdering ? _placeOrder : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryOrange,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.grey[300],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _isOrdering
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              _canOrder 
                                  ? 'Place Order • ₹${_calculateTotal(menuProvider).toStringAsFixed(0)}'
                                  : 'Sold Out',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailabilityBadge() {
    if (!widget.item.isAvailable || widget.item.availableQuantity <= 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.red[50],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red[200]!),
        ),
        child: Text(
          'Sold Out',
          style: TextStyle(
            color: Colors.red[700],
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      );
    } else if (widget.item.availableQuantity <= 5) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.orange[50],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.orange[200]!),
        ),
        child: Text(
          '${widget.item.availableQuantity} left',
          style: TextStyle(
            color: Colors.orange[700],
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.green[50],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.green[200]!),
        ),
        child: Text(
          'Available',
          style: TextStyle(
            color: Colors.green[700],
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      );
    }
  }

  Widget _buildQuantitySelector() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: _quantity > 1 ? _decrementQuantity : null,
            icon: Icon(
              Icons.remove,
              color: _quantity > 1 ? AppTheme.primaryOrange : Colors.grey,
            ),
          ),
          Container(
            constraints: const BoxConstraints(minWidth: 50),
            alignment: Alignment.center,
            child: Text(
              '$_quantity',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: _quantity < widget.item.availableQuantity ? _incrementQuantity : null,
            icon: Icon(
              Icons.add,
              color: _quantity < widget.item.availableQuantity 
                  ? AppTheme.primaryOrange 
                  : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildPortionSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // Full portion option
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _isHalfPortion = false),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: !_isHalfPortion ? AppTheme.primaryOrange : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Text(
                      'Full',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: !_isHalfPortion ? Colors.white : Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${widget.item.price.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: !_isHalfPortion ? Colors.white70 : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Half portion option
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _isHalfPortion = true),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _isHalfPortion ? AppTheme.primaryOrange : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Text(
                      'Half',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: _isHalfPortion ? Colors.white : Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${widget.item.halfPrice!.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: _isHalfPortion ? Colors.white70 : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPickupTimeSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Hour selector
          Expanded(
            flex: 2,
            child: _buildTimeSpinner(
              value: _selectedHour,
              minValue: 1,
              maxValue: 12,
              onChanged: (val) => setState(() => _selectedHour = val),
              label: 'HR',
            ),
          ),
          
          // Separator
          Text(
            ':',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryOrange,
            ),
          ),
          
          // Minute selector
          Expanded(
            flex: 2,
            child: _buildTimeSpinner(
              value: _selectedMinute,
              minValue: 0,
              maxValue: 59,
              onChanged: (val) => setState(() => _selectedMinute = val),
              label: 'MIN',
              padZero: true,
            ),
          ),
          
          const SizedBox(width: 8),
          
          // AM/PM toggle
          Expanded(
            flex: 2,
            child: _buildAmPmToggle(),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeSpinner({
    required int value,
    required int minValue,
    required int maxValue,
    required Function(int) onChanged,
    required String label,
    bool padZero = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Decrement button
            GestureDetector(
              onTap: () {
                int newVal = value - 1;
                if (newVal < minValue) newVal = maxValue;
                onChanged(newVal);
              },
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(Icons.keyboard_arrow_down, size: 18, color: Colors.grey[600]),
              ),
            ),
            
            // Value display
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                padZero ? value.toString().padLeft(2, '0') : value.toString(),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            
            // Increment button
            GestureDetector(
              onTap: () {
                int newVal = value + 1;
                if (newVal > maxValue) newVal = minValue;
                onChanged(newVal);
              },
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(Icons.keyboard_arrow_up, size: 18, color: Colors.grey[600]),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAmPmToggle() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '',
          style: TextStyle(
            fontSize: 9,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () => setState(() => _isAM = true),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: _isAM ? AppTheme.primaryOrange : Colors.transparent,
                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(5)),
                  ),
                  child: Text(
                    'AM',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _isAM ? Colors.white : Colors.grey[600],
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _isAM = false),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: !_isAM ? AppTheme.primaryOrange : Colors.transparent,
                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(5)),
                  ),
                  child: Text(
                    'PM',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: !_isAM ? Colors.white : Colors.grey[600],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  double _calculateSubtotal() {
    return _activePrice * _quantity;
  }

  double _calculateDiscount(MenuProvider menuProvider) {
    if (!menuProvider.discountActive) return 0;
    return _calculateSubtotal() * (menuProvider.discountPercentage / 100);
  }

  double _calculateTotal(MenuProvider menuProvider) {
    return _calculateSubtotal() - _calculateDiscount(menuProvider);
  }

  Widget _buildOrderSummary(MenuProvider menuProvider) {
    final subtotal = _calculateSubtotal();
    final discount = _calculateDiscount(menuProvider);
    final total = _calculateTotal(menuProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Subtotal'),
              Text('₹${subtotal.toStringAsFixed(0)}'),
            ],
          ),
          if (discount > 0) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Discount (${menuProvider.discountPercentage.toStringAsFixed(0)}%)',
                  style: TextStyle(color: AppTheme.accentGreen),
                ),
                Text(
                  '-₹${discount.toStringAsFixed(0)}',
                  style: TextStyle(color: AppTheme.accentGreen),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              Text(
                '₹${total.toStringAsFixed(0)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppTheme.primaryOrange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MealTypeBadge extends StatelessWidget {
  final String mealType;
  
  const _MealTypeBadge({required this.mealType});
  
  @override
  Widget build(BuildContext context) {
    IconData icon;
    String label;
    Color color;
    
    switch (mealType) {
      case 'lunch':
        icon = Icons.wb_sunny;
        label = 'Lunch';
        color = Colors.orange;
        break;
      case 'dinner':
        icon = Icons.nights_stay;
        label = 'Dinner';
        color = Colors.indigo;
        break;
      default:
        icon = Icons.schedule;
        label = 'All Day';
        color = Colors.green;
    }
    
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
