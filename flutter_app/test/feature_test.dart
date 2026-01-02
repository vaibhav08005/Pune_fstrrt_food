
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:street_food_app/models/menu_item.dart';
import 'package:street_food_app/models/order.dart';
import 'package:street_food_app/providers/menu_provider.dart';
import 'package:street_food_app/providers/order_provider.dart';
import 'package:street_food_app/screens/customer/home_screen.dart';
import 'package:street_food_app/screens/customer/product_detail_screen.dart';
import 'package:street_food_app/widgets/menu_card.dart';

// Correct mock for MenuProvider
class MockMenuProvider extends ChangeNotifier implements MenuProvider {
  @override
  List<MenuItem> _items = [
    MenuItem(
      id: 1,
      nameEn: 'Test Item',
      nameHi: 'टेस्ट आइटम',
      nameMr: 'टेस्ट आयटम',
      price: 100.0,
      availableQuantity: 10,
      isAvailable: true,
      mealType: 'lunch',
      descriptionEn: 'Tasty test item',
    ),
  ];
  
  @override
  List<MenuItem> get items => _items;
  
  @override
  List<MenuItem> get availableItems => _items;
  
  @override
  bool isLoading = false;
  
  @override
  String? error;
  
  @override
  bool get hasError => error != null;
  
  @override
  String? currentMealType = 'lunch';
  
  @override
  bool discountActive = false;
  
  @override
  double discountPercentage = 0.0;
  
  @override
  String? discountMessage;

  @override
  Future<void> fetchMenu({String? language}) async {}

  @override
  Future<void> refresh({String? language}) async {}

  @override
  void clearError() {}

  @override
  MenuItem? findItemByName(String name) => null;

  @override
  List<MenuItem> getItemsByCategory(String category) => [];
}

// Correct mock for OrderProvider
class MockOrderProvider extends ChangeNotifier implements OrderProvider {
  @override
  bool isLoading = false;
  @override
  String? error;
  @override
  bool get hasError => error != null;
  
  @override
  List<Order> orders = [];
  @override
  Order? currentOrder;
  @override
  List<Order> activeOrders = [];

  @override
  Future<Order?> createOrder(Order order) async {
    return order; // Successful order
  }

  @override
  Future<void> fetchOrders({String? status, String? mealType}) async {}
  @override
  Future<Order?> getOrder(String orderNumber) async => null;
  @override
  Future<bool> updateOrderStatus(int orderId, String status) async => true;
  @override
  void setCurrentOrder(Order order) {}
  @override
  void clearCurrentOrder() {}
  @override
  void clearError() {}
  @override
  List<Order> getOrdersByStatus(String status) => [];
}

void main() {
  testWidgets('Clicking menu item navigates to ProductDetailScreen', (WidgetTester tester) async {
    final mockMenu = MockMenuProvider();
    final mockOrder = MockOrderProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<MenuProvider>.value(value: mockMenu),
          ChangeNotifierProvider<OrderProvider>.value(value: mockOrder),
        ],
        child: const MaterialApp(
          home: HomeScreen(),
        ),
      ),
    );

    // Find the MenuCard
    expect(find.byType(MenuCard), findsOneWidget);
    expect(find.text('Test Item'), findsOneWidget);

    // Tap on the MenuCard
    await tester.tap(find.byType(MenuCard));
    await tester.pumpAndSettle();

    // Verify we are now on the ProductDetailScreen
    expect(find.byType(ProductDetailScreen), findsOneWidget);
    expect(find.text('Tasty test item'), findsOneWidget);
    expect(find.text('Quantity'), findsOneWidget);
  });

  testWidgets('ProductDetailScreen shows correct price and quantity controls', (WidgetTester tester) async {
    final mockMenu = MockMenuProvider();
    final mockOrder = MockOrderProvider();
    final testItem = mockMenu.items.first;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<MenuProvider>.value(value: mockMenu),
          ChangeNotifierProvider<OrderProvider>.value(value: mockOrder),
        ],
        child: MaterialApp(
          home: ProductDetailScreen(item: testItem),
        ),
      ),
    );

    // Verify initial state
    expect(find.text('1'), findsOneWidget); // Initial quantity
    expect(find.text('Place Order • ₹100'), findsOneWidget);

    // Increment quantity
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    
    // Verify total in Place Order button (100 * 2 = 200)
    expect(find.text('Place Order • ₹200'), findsOneWidget);

    // Decrement quantity
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Place Order • ₹100'), findsOneWidget);
  });
}
