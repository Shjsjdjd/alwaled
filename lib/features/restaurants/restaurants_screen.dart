import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'restaurant_details_screen.dart';

class Restaurant {
  final String name;
  final String description;
  final String address;
  final String imageUrl;
  final double rating;
  final double averagePrice;
  final String openingHours;
  final String cuisine;

  const Restaurant({
    required this.name,
    required this.description,
    required this.address,
    required this.imageUrl,
    required this.rating,
    required this.averagePrice,
    required this.openingHours,
    required this.cuisine,
  });
}

class RestaurantsScreen extends StatefulWidget {
  const RestaurantsScreen({super.key});

  @override
  State<RestaurantsScreen> createState() => _RestaurantsScreenState();
}

class _RestaurantsScreenState extends State<RestaurantsScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Syrian',
    'Lebanese',
    'Italian',
    'International',
  ];

  final List<Restaurant> _restaurants = const [
    Restaurant(
      name: 'Naranj Restaurant',
      description:
          'Traditional Syrian cuisine in an elegant Damascus setting.',
      address: 'Old Damascus, Damascus',
      imageUrl:
          'https://images.unsplash.com/photo-1414235077428-338989a2e8c0',
      rating: 4.8,
      averagePrice: 25,
      openingHours: '12:00 PM - 11:00 PM',
      cuisine: 'Syrian',
    ),
    Restaurant(
      name: 'Beit Sitti',
      description:
          'Authentic Syrian home cooking and traditional dining.',
      address: 'Jabal Amman, Damascus Demo',
      imageUrl:
          'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4',
      rating: 4.7,
      averagePrice: 20,
      openingHours: '1:00 PM - 10:00 PM',
      cuisine: 'Syrian',
    ),
    Restaurant(
      name: 'Levant Table',
      description:
          'A selection of popular Levantine dishes and specialties.',
      address: 'Damascus City Center',
      imageUrl:
          'https://images.unsplash.com/photo-1514933651103-005eec06c04b',
      rating: 4.6,
      averagePrice: 30,
      openingHours: '12:00 PM - 12:00 AM',
      cuisine: 'Lebanese',
    ),
    Restaurant(
      name: 'Olive Garden',
      description:
          'Italian-inspired dishes in a comfortable atmosphere.',
      address: 'Damascus',
      imageUrl:
          'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4',
      rating: 4.5,
      averagePrice: 35,
      openingHours: '11:00 AM - 11:00 PM',
      cuisine: 'Italian',
    ),
  ];

  List<Restaurant> get _filteredRestaurants {
    final query = _searchController.text.toLowerCase();

    return _restaurants.where((restaurant) {
      final matchesSearch =
          restaurant.name.toLowerCase().contains(query) ||
          restaurant.address.toLowerCase().contains(query);

      final matchesCategory =
          _selectedCategory == 'All' ||
          restaurant.cuisine == _selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openRestaurantDetails(Restaurant restaurant) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RestaurantDetailsScreen(
          name: restaurant.name,
          description: restaurant.description,
          address: restaurant.address,
          imageUrl: restaurant.imageUrl,
          rating: restaurant.rating,
          averagePrice: restaurant.averagePrice,
          openingHours: restaurant.openingHours,
          cuisine: restaurant.cuisine,
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search restaurants...',
        prefixIcon: const Icon(
          Icons.search,
          color: AppTheme.primaryGreen,
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppTheme.border),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final selected = _selectedCategory == category;

          return ChoiceChip(
            label: Text(category),
            selected: selected,
            onSelected: (_) {
              setState(() {
                _selectedCategory = category;
              });
            },
            selectedColor: AppTheme.primaryGreen,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: selected
                  ? Colors.white
                  : AppTheme.textDark,
              fontWeight: FontWeight.w600,
            ),
            side: BorderSide(
              color: selected
                  ? AppTheme.primaryGreen
                  : AppTheme.border,
            ),
          );
        },
      ),
    );
  }

  Widget _buildRestaurantCard(Restaurant restaurant) {
    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
  onTap: () {
    debugPrint('Restaurant tapped: ${restaurant.name}');
    _openRestaurantDetails(restaurant);
  },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Image.network(
                  restaurant.imageUrl,
                  height: 185,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) {
                    return Container(
                      height: 185,
                      width: double.infinity,
                      color: const Color(0xFFE5E9E5),
                      child: const Icon(
                        Icons.restaurant,
                        size: 55,
                        color: AppTheme.primaryGreen,
                      ),
                    );
                  },
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.star,
                          color: Colors.amber,
                          size: 17,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          restaurant.rating.toString(),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    restaurant.name,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    restaurant.description,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 17,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          restaurant.address,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      const Icon(
                        Icons.restaurant_menu,
                        size: 17,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        restaurant.cuisine,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Avg. \$${restaurant.averagePrice.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: AppTheme.primaryGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 17,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        restaurant.openingHours,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final restaurants = _filteredRestaurants;

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.primaryGreen,
        elevation: 0,
        title: const Text(
          'Restaurants',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Discover Syrian Dining',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Explore restaurants and discover local flavors.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildSearchField(),
                  const SizedBox(height: 15),
                  _buildCategoryFilters(),
                ],
              ),
            ),
            Expanded(
              child: restaurants.isEmpty
                  ? const Center(
                      child: Text(
                        'No restaurants found.',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 16,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        5,
                        20,
                        20,
                      ),
                      itemCount: restaurants.length,
                      itemBuilder: (context, index) {
                        return _buildRestaurantCard(
                          restaurants[index],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}