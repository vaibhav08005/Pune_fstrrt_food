/// Menu Card Widget
/// 
/// Displays a menu item with price and availability.

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../models/menu_item.dart';
import '../config/app_theme.dart';
import '../config/app_config.dart';

class MenuCard extends StatelessWidget {
  final MenuItem item;
  final String language;
  final VoidCallback? onTap;
  
  const MenuCard({
    super.key,
    required this.item,
    this.language = 'en',
    this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Construct properly formatted image URL
    String? fullImageUrl;
    if (item.imageUrl != null) {
      final baseUrl = AppConfig.imageBaseUrl;
      final imagePath = item.imageUrl!;
      
      // Ensure there's exactly one slash between baseUrl and imagePath
      if (baseUrl.endsWith('/') && imagePath.startsWith('/')) {
        fullImageUrl = baseUrl + imagePath.substring(1);
      } else if (!baseUrl.endsWith('/') && !imagePath.startsWith('/')) {
        fullImageUrl = '$baseUrl/$imagePath';
      } else {
        fullImageUrl = baseUrl + imagePath;
      }
    }
    
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Item Image - Now using CachedNetworkImage for better performance
            if (fullImageUrl != null)
              SizedBox(
                width: double.infinity,
                height: 110,
                child: CachedNetworkImage(
                  imageUrl: fullImageUrl,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Shimmer.fromColors(
                    baseColor: Colors.grey[300]!,
                    highlightColor: Colors.grey[100]!,
                    child: Container(color: Colors.white),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Colors.grey[200],
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: Colors.grey[400],
                      size: 30,
                    ),
                  ),
                ),
              ),

            // Content below image with padding
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Item name
                    Text(
                      item.getName(language),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    
                    const SizedBox(height: 4),
                    
                    // Description if available
                    if (item.getDescription(language)?.isNotEmpty == true)
                      Expanded(
                        child: Text(
                          item.getDescription(language)!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                            fontSize: 10,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    else
                      const Spacer(),
                    
                    const SizedBox(height: 8),
                    
                    // Price and availability
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Price
                        Text(
                          '₹${item.price.toStringAsFixed(0)}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppTheme.primaryOrange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        
                        // Availability indicator
                        if (!item.isAvailable || item.availableQuantity <= 0)
                           _StatusBadge(label: 'Sold Out', color: Colors.red)
                        else if (item.availableQuantity <= 5)
                           _StatusBadge(label: '${item.availableQuantity} left', color: Colors.orange),
                      ],
                    ),
                    
                    // Meal type badge
                    const SizedBox(height: 8),
                    _MealTypeBadge(mealType: item.mealType),
                  ],
                ),
              ),
            ),
          ],
        ),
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
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color.withOpacity(0.8),
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
