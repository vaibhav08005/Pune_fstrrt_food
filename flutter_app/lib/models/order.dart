/// Order Model
/// 
/// Represents a customer order with items and status.

class OrderItem {
  final int itemId;
  final String name;
  final int quantity;
  final double price;
  
  OrderItem({
    required this.itemId,
    required this.name,
    required this.quantity,
    required this.price,
  });
  
  double get total => price * quantity;
  
  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      itemId: json['item_id'],
      name: json['name'],
      quantity: json['quantity'],
      price: (json['price'] as num).toDouble(),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'item_id': itemId,
      'name': name,
      'quantity': quantity,
      'price': price,
    };
  }
}

class Order {
  final int? id;
  final String? orderNumber;
  final List<OrderItem> items;
  final double subtotal;
  final double discountPercentage;
  final double discountAmount;
  final double total;
  final String pickupTime;
  final String mealType;
  final String status;
  final String language;
  final DateTime? createdAt;
  
  Order({
    this.id,
    this.orderNumber,
    required this.items,
    required this.subtotal,
    required this.discountPercentage,
    required this.discountAmount,
    required this.total,
    required this.pickupTime,
    required this.mealType,
    required this.status,
    required this.language,
    this.createdAt,
  });
  
  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'],
      orderNumber: json['order_number'],
      items: (json['items'] as List)
          .map((item) => OrderItem.fromJson(item))
          .toList(),
      subtotal: (json['subtotal'] as num).toDouble(),
      discountPercentage: (json['discount_percentage'] as num).toDouble(),
      discountAmount: (json['discount_amount'] as num).toDouble(),
      total: (json['total'] as num).toDouble(),
      pickupTime: json['pickup_time'],
      mealType: json['meal_type'],
      status: json['status'],
      language: json['language'] ?? 'en',
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : null,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'items': items.map((i) => i.toJson()).toList(),
      'pickup_time': pickupTime,
      'meal_type': mealType,
      'language': language,
    };
  }
  
  /// Get status display text
  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'preparing':
        return 'Preparing';
      case 'ready':
        return 'Ready for Pickup';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }
  
  /// Check if order is active (not completed or cancelled)
  bool get isActive => !['completed', 'cancelled'].contains(status);
}
