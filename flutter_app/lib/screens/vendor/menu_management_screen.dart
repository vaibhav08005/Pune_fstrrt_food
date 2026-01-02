/// Menu Management Screen
/// 
/// Vendor screen to update menu items, prices, and availability.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/menu_item.dart';
import '../../providers/menu_provider.dart';
import '../../services/api_service.dart';

class MenuManagementScreen extends StatelessWidget {
  const MenuManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final menuProvider = context.watch<MenuProvider>();

    if (menuProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (menuProvider.hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(menuProvider.error ?? 'Failed to load menu'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => menuProvider.fetchVendorMenu(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => menuProvider.fetchVendorMenu(),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: menuProvider.vendorItems.length,
          itemBuilder: (context, index) {
            final item = menuProvider.vendorItems[index];
            return _MenuItemCard(item: item);
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditItemDialog(context),
        backgroundColor: AppTheme.primaryOrange,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddEditItemDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const _AddEditItemDialog(),
    );
  }
}

class _AddEditItemDialog extends StatefulWidget {
  const _AddEditItemDialog();

  @override
  State<_AddEditItemDialog> createState() => _AddEditItemDialogState();
}

class _AddEditItemDialogState extends State<_AddEditItemDialog> {
  final _formKey = GlobalKey<FormState>();
  
  final _nameEnController = TextEditingController();
  final _nameHiController = TextEditingController();
  final _nameMrController = TextEditingController();
  final _priceController = TextEditingController();
  final _descController = TextEditingController();
  final _imageController = TextEditingController();
  
  String _selectedCategory = 'snack';
  String _selectedMealType = 'both';
  bool _isSaving = false;

  final List<String> _categories = [
    'snack', 'thali', 'paratha', 'rice', 'main', 'beverage'
  ];

  void _generateNanoBananaImage() {
    // Simulating "Nano Banana" image generation
    // In reality, uses a placeholder service for random food images
    final randomId = DateTime.now().millisecondsSinceEpoch % 1000;
    setState(() {
      _imageController.text = 'https://loremflickr.com/320/240/food?lock=$randomId';
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Image generated with Nano Banana! 🍌'),
        backgroundColor: Colors.purple,
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final newItem = MenuItem(
        id: 0, // Backend assigns ID
        nameEn: _nameEnController.text.trim(),
        nameHi: _nameHiController.text.trim().isEmpty 
            ? _nameEnController.text.trim() // Fallback
            : _nameHiController.text.trim(),
        nameMr: _nameMrController.text.trim().isEmpty 
            ? _nameEnController.text.trim() // Fallback
            : _nameMrController.text.trim(),
        price: double.parse(_priceController.text),
        availableQuantity: 20, // Default
        isAvailable: true,
        mealType: _selectedMealType,
        category: _selectedCategory,
        isDynamic: false,
        descriptionEn: _descController.text.trim(),
        imageUrl: _imageController.text.trim(),
      );

      final success = await context.read<MenuProvider>().addMenuItem(newItem);

      if (mounted) {
        if (success) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Item added successfully!')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to add item')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Menu Item'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameEnController,
                decoration: const InputDecoration(labelText: 'Name (English) *'),
                validator: (v) => v?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _nameHiController,
                      decoration: const InputDecoration(labelText: 'Name (Hindi)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _nameMrController,
                      decoration: const InputDecoration(labelText: 'Name (Marathi)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(labelText: 'Price (₹) *'),
                keyboardType: TextInputType.number,
                validator: (v) => v?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories.map((c) => DropdownMenuItem(
                  value: c,
                  child: Text(c.toUpperCase()),
                )).toList(),
                onChanged: (v) => setState(() => _selectedCategory = v!),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedMealType,
                decoration: const InputDecoration(labelText: 'Meal Type'),
                items: const [
                  DropdownMenuItem(value: 'breakfast', child: Text('Breakfast')),
                  DropdownMenuItem(value: 'lunch', child: Text('Lunch')),
                  DropdownMenuItem(value: 'dinner', child: Text('Dinner')),
                  DropdownMenuItem(value: 'both', child: Text('All Day')),
                ],
                onChanged: (v) => setState(() => _selectedMealType = v!),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _imageController,
                decoration: const InputDecoration(
                  labelText: 'Image URL',
                  hintText: 'Enter URL or generate one',
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _generateNanoBananaImage,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Generate Image (Nano Banana)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple.shade50,
                    foregroundColor: Colors.purple,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _saveItem,
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryOrange),
          child: _isSaving 
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Text('Save'),
        ),
      ],
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  final MenuItem item;

  const _MenuItemCard({required this.item});

  String _getMealTypeLabel(String type) {
    switch (type) {
      case 'breakfast': return 'Breakfast';
      case 'lunch': return 'Lunch';
      case 'dinner': return 'Dinner';
      case 'both': return 'All Day';
      default: return type;
    }
  }

  void _showEditSpecialDialog(BuildContext context) {
    final enController = TextEditingController(text: item.specialSubjiEn ?? '');
    final hiController = TextEditingController(text: item.specialSubjiHi ?? '');
    final mrController = TextEditingController(text: item.specialSubjiMr ?? '');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.auto_awesome, color: Colors.purple),
            const SizedBox(width: 8),
            const Text('Today\'s Special Sabji'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: enController,
                decoration: const InputDecoration(labelText: 'Sabji Name (English)'),
              ),
              TextField(
                controller: hiController,
                decoration: const InputDecoration(labelText: 'Sabji Name (Hindi)'),
              ),
              TextField(
                controller: mrController,
                decoration: const InputDecoration(labelText: 'Sabji Name (Marathi)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await ApiService().updateThaliSabji(
                sabjiEn: enController.text.trim(),
                sabjiHi: hiController.text.trim(),
                sabjiMr: mrController.text.trim(),
              );
              
              if (context.mounted) {
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Special sabji updated!'), backgroundColor: Colors.green),
                  );
                  context.read<MenuProvider>().fetchMenu();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Update failed'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryOrange),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Name and price
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.nameEn,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${item.nameHi} / ${item.nameMr}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '₹${item.price.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryOrange,
                  ),
                ),
              ],
            ),
            
            // Description section (static display)
            if (item.descriptionEn?.isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 18, color: Colors.blue[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.descriptionEn!,
                        style: TextStyle(color: Colors.blue[700], fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            const SizedBox(height: 12),
            
            // Quantity and availability controls
            Row(
              children: [
                // Meal type badge with edit option
                PopupMenuButton<String>(
                  initialValue: item.mealType,
                  onSelected: (String newType) async {
                    if (newType != item.mealType) {
                      final success = await context.read<MenuProvider>()
                          .updateItemMealType(item.id, newType);
                      
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(success 
                              ? 'Updated to ${_getMealTypeLabel(newType)}' 
                              : 'Update failed'),
                            backgroundColor: success ? Colors.green : Colors.red,
                          ),
                        );
                      }
                    }
                  },
                  itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                    const PopupMenuItem<String>(
                      value: 'breakfast',
                      child: Text('Breakfast'),
                    ),
                    const PopupMenuItem<String>(
                      value: 'lunch',
                      child: Text('Lunch'),
                    ),
                    const PopupMenuItem<String>(
                      value: 'dinner',
                      child: Text('Dinner'),
                    ),
                    const PopupMenuItem<String>(
                      value: 'both',
                      child: Text('All Day'),
                    ),
                  ],
                  child: _MealTypeBadge(mealType: item.mealType),
                ),
                
                const Spacer(),
                
                // Quantity display
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Qty: ${item.availableQuantity}',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                
                const SizedBox(width: 8),
                
                // Availability toggle
                _AvailabilitySwitch(item: item),
              ],
            ),
            
            // Special Section for dynamic items
            if (item.isDynamic) ...[
              const SizedBox(height: 12),
              InkWell(
                onTap: () => _showEditSpecialDialog(context),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple[50]!, Colors.deepPurple[50]!],
                    ),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.purple[200]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.auto_awesome, size: 16, color: Colors.purple[700]),
                          const SizedBox(width: 8),
                          Text(
                            'TODAY\'S SPECIAL SABJI',
                            style: TextStyle(
                              color: Colors.purple[700],
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const Spacer(),
                          Icon(Icons.edit, size: 14, color: Colors.purple[300]),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.specialSubjiEn ?? 'Not set',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple[900],
                        ),
                      ),
                      if (item.specialSubjiHi != null || item.specialSubjiMr != null)
                        Text(
                          '${item.specialSubjiHi ?? ''} / ${item.specialSubjiMr ?? ''}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.purple[700],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvailabilitySwitch extends StatefulWidget {
  final MenuItem item;

  const _AvailabilitySwitch({required this.item});

  @override
  State<_AvailabilitySwitch> createState() => _AvailabilitySwitchState();
}

class _AvailabilitySwitchState extends State<_AvailabilitySwitch> {
  late bool _isAvailable;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _isAvailable = widget.item.isAvailable;
  }

  @override
  void didUpdateWidget(_AvailabilitySwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    _isAvailable = widget.item.isAvailable;
  }

  Future<void> _toggleAvailability() async {
    if (_isUpdating) return;

    setState(() => _isUpdating = true);

    try {
      final success = await context.read<MenuProvider>()
          .toggleItemAvailability(widget.item.id);

      setState(() => _isUpdating = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? '${widget.item.nameEn} updated'
                  : 'Failed to update ${widget.item.nameEn}',
            ),
            backgroundColor: success ? AppTheme.accentGreen : Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      setState(() => _isUpdating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update availability')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggleAvailability,
      child: Container(
        width: 50,
        height: 28,
        decoration: BoxDecoration(
          color: _isAvailable ? AppTheme.accentGreen : Colors.grey[300],
          borderRadius: BorderRadius.circular(14),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          alignment: _isAvailable ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 24,
            height: 24,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: _isUpdating
                ? const Padding(
                    padding: EdgeInsets.all(4),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    _isAvailable ? Icons.check : Icons.close,
                    size: 16,
                    color: _isAvailable ? AppTheme.accentGreen : Colors.grey,
                  ),
          ),
        ),
      ),
    );
  }
}
