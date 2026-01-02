/// Menu Item Model
/// 
/// Represents a food item with multilingual support.

class MenuItem {
  final int id;
  final String nameEn;
  final String nameHi;
  final String nameMr;
  final String? descriptionEn;
  final String? descriptionHi;
  final String? descriptionMr;
  final double price;
  final double? halfPrice;  // Half portion price
  final int availableQuantity;
  final bool isAvailable;
  final String mealType;
  final String? category;
  final bool isDynamic;
  final String? imageUrl;
  final String? specialSubjiEn;
  final String? specialSubjiHi;
  final String? specialSubjiMr;
  
  MenuItem({
    required this.id,
    required this.nameEn,
    required this.nameHi,
    required this.nameMr,
    this.descriptionEn,
    this.descriptionHi,
    this.descriptionMr,
    required this.price,
    this.halfPrice,
    required this.availableQuantity,
    required this.isAvailable,
    required this.mealType,
    this.category,
    this.isDynamic = false,
    this.imageUrl,
    this.specialSubjiEn,
    this.specialSubjiHi,
    this.specialSubjiMr,
  });
  
  /// Check if item has half portion option
  bool get hasHalfPortion => halfPrice != null && halfPrice! > 0;
  
  /// Get name in user's preferred language
  String getName(String language) {
    switch (language) {
      case 'hi':
        return nameHi;
      case 'mr':
        return nameMr;
      default:
        return nameEn;
    }
  }

  /// Get special sabji in user's preferred language
  String? getSpecialSubji(String language) {
    switch (language) {
      case 'hi':
        return specialSubjiHi;
      case 'mr':
        return specialSubjiMr;
      default:
        return specialSubjiEn;
    }
  }
  
  /// Get description in user's preferred language
  String? getDescription(String language) {
    switch (language) {
      case 'hi':
        return descriptionHi;
      case 'mr':
        return descriptionMr;
      default:
        return descriptionEn;
    }
  }
  
  /// Create from JSON response
  factory MenuItem.fromJson(Map<String, dynamic> json) {
    return MenuItem(
      id: json['id'],
      nameEn: json['name_en'],
      nameHi: json['name_hi'],
      nameMr: json['name_mr'],
      descriptionEn: json['description_en'],
      descriptionHi: json['description_hi'],
      descriptionMr: json['description_mr'],
      price: (json['price'] as num).toDouble(),
      halfPrice: json['half_price'] != null ? (json['half_price'] as num).toDouble() : null,
      availableQuantity: json['available_quantity'],
      isAvailable: json['is_available'],
      mealType: json['meal_type'],
      category: json['category'],
      isDynamic: json['is_dynamic'] ?? false,
      imageUrl: json['image_url'],
      specialSubjiEn: json['special_subji_en'],
      specialSubjiHi: json['special_subji_hi'],
      specialSubjiMr: json['special_subji_mr'],
    );
  }
  
  /// Convert to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name_en': nameEn,
      'name_hi': nameHi,
      'name_mr': nameMr,
      'description_en': descriptionEn,
      'description_hi': descriptionHi,
      'description_mr': descriptionMr,
      'price': price,
      'half_price': halfPrice,
      'available_quantity': availableQuantity,
      'is_available': isAvailable,
      'meal_type': mealType,
      'category': category,
      'is_dynamic': isDynamic,
      'image_url': imageUrl,
      'special_subji_en': specialSubjiEn,
      'special_subji_hi': specialSubjiHi,
      'special_subji_mr': specialSubjiMr,
    };
  }
}

/// Menu Response from API
class MenuResponse {
  final List<MenuItem> items;
  final List<String> currentMealTypes;
  final bool discountActive;
  final double discountPercentage;
  final String? message;
  
  MenuResponse({
    required this.items,
    this.currentMealTypes = const [],
    required this.discountActive,
    required this.discountPercentage,
    this.message,
  });
  
  factory MenuResponse.fromJson(Map<String, dynamic> json) {
    return MenuResponse(
      items: (json['items'] as List)
          .map((item) => MenuItem.fromJson(item))
          .toList(),
      currentMealTypes: (json['current_meal_types'] as List?)?.cast<String>() ?? [],
      discountActive: json['discount_active'] ?? false,
      discountPercentage: (json['discount_percentage'] as num?)?.toDouble() ?? 0,
      message: json['message'],
    );
  }
}
