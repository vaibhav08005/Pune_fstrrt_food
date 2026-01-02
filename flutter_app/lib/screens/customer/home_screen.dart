/// Home Screen
/// 
/// Main customer screen showing today's menu with discount banner and AI chat button.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_config.dart';
import '../../config/app_theme.dart';
import '../../providers/menu_provider.dart';
import '../../widgets/menu_card.dart';
import '../../widgets/discount_banner.dart';
import '../../models/menu_item.dart';
import 'ai_chat_screen.dart';
import 'product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _language = 'en';

  @override
  void initState() {
    super.initState();
    // Fetch menu on load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MenuProvider>().fetchMenu(language: _language);
    });
  }

  void _changeLanguage(String language) {
    setState(() => _language = language);
    context.read<MenuProvider>().fetchMenu(language: language);
  }

  /// Opens WhatsApp to share the app
  Future<void> _shareApp() async {
    final message = Uri.encodeComponent(
      '🍽️ *${AppConfig.vendorName}*\n\n'
      'Order delicious homemade food with ease!\n\n'
      '✅ Fresh & Hygienic\n'
      '✅ Easy Online Ordering\n'
      '✅ Quick Pickup\n\n'
      '📲 Download the app now:\n'
      '${AppConfig.appDownloadLink}'
    );
    final whatsappUrl = Uri.parse('https://wa.me/?text=$message');
    
    if (await canLaunchUrl(whatsappUrl)) {
      await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
    }
  }

  /// Opens Google Maps with directions to the shop
  Future<void> _openDirections() async {
    final encodedAddress = Uri.encodeComponent(AppConfig.shopAddress);
    final googleMapsUrl = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$encodedAddress'
    );
    
    if (await canLaunchUrl(googleMapsUrl)) {
      await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final menuProvider = context.watch<MenuProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => menuProvider.refresh(language: _language),
          child: CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                floating: true,
                leading: IconButton(
                  icon: Icon(
                    Icons.location_on,
                    color: AppTheme.primaryOrange,
                  ),
                  onPressed: _openDirections,
                  tooltip: 'Get Directions',
                ),
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppConfig.vendorName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      AppConfig.vendorLocation,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                actions: [
                  // Share app button
                  IconButton(
                    icon: const Icon(Icons.share),
                    onPressed: _shareApp,
                    tooltip: 'Share App',
                  ),
                  // Language selector
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.language),
                    onSelected: _changeLanguage,
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'en',
                        child: Text('English'),
                      ),
                      const PopupMenuItem(
                        value: 'hi',
                        child: Text('हिंदी'),
                      ),
                      const PopupMenuItem(
                        value: 'mr',
                        child: Text('मराठी'),
                      ),
                    ],
                  ),
                  // Vendor dashboard (hidden for now)
                  IconButton(
                    icon: const Icon(Icons.dashboard),
                    onPressed: () => Navigator.pushNamed(context, '/vendor'),
                    tooltip: 'Vendor Dashboard',
                  ),
                ],
              ),

              // Content
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Order window info
                    _OrderWindowInfo(mealTypes: menuProvider.currentMealTypes),
                    
                    const SizedBox(height: 16),

                    // Discount banner
                    if (menuProvider.discountActive)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: DiscountBanner(
                          discountPercentage: menuProvider.discountPercentage,
                          message: menuProvider.discountMessage ?? 
                            'Order now for ${menuProvider.discountPercentage}% off!',
                        ),
                      ),

                    // Menu section header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _getMenuTitle(),
                          style: theme.textTheme.headlineSmall,
                        ),
                        if (menuProvider.isLoading)
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                    
                    const SizedBox(height: 12),
                  ]),
                ),
              ),

              // Menu grid
              if (menuProvider.hasError)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _ErrorWidget(
                    message: menuProvider.error!,
                    onRetry: () => menuProvider.fetchMenu(language: _language),
                  ),
                )
              else if (menuProvider.items.isEmpty && !menuProvider.isLoading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyMenuWidget(),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.65,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final item = menuProvider.availableItems.isNotEmpty
                            ? menuProvider.availableItems[index]
                            : menuProvider.items[index];
                        return MenuCard(
                          item: item,
                          language: _language,
                          onTap: () => _openProductDetail(item),
                        );
                      },
                      childCount: menuProvider.availableItems.isNotEmpty
                          ? menuProvider.availableItems.length
                          : menuProvider.items.length,
                    ),
                  ),
                ),

              // Bottom padding for FAB
              const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
            ],
          ),
        ),
      ),

      // AI Chat FAB
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAiChat(null),
        icon: const Icon(Icons.chat),
        label: const Text('Order with AI'),
        backgroundColor: AppTheme.primaryOrange,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  String _getMenuTitle() {
    switch (_language) {
      case 'hi':
        return 'आज का मेनू';
      case 'mr':
        return 'आजचा मेनू';
      default:
        return "Today's Menu";
    }
  }

  void _openAiChat(String? prefilledItem) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AiChatScreen(prefilledItem: prefilledItem),
      ),
    );
  }

  void _openProductDetail(MenuItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(
          item: item,
          language: _language,
        ),
      ),
    );
  }
}

class _OrderWindowInfo extends StatelessWidget {
  final List<String> mealTypes;

  const _OrderWindowInfo({this.mealTypes = const []});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOpen = mealTypes.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isOpen ? Colors.green[50] : Colors.orange[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOpen ? Colors.green[200]! : Colors.orange[200]!,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isOpen ? Icons.check_circle : Icons.schedule,
            color: isOpen ? Colors.green : Colors.orange,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOpen
                      ? 'Now accepting ${mealTypes.join(" & ")} orders'
                      : 'Orders currently closed',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: isOpen ? Colors.green[800] : Colors.orange[800],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Breakfast: ${AppConfig.breakfastHours} • Lunch: ${AppConfig.lunchHours} • Dinner: ${AppConfig.dinnerHours}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isOpen ? Colors.green[600] : Colors.orange[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorWidget({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyMenuWidget extends StatelessWidget {
  const _EmptyMenuWidget();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('🍽️', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text(
              'No items available right now',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Please check back during order hours',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}
