
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'restaurant_details_screen.dart';

class Restaurant {
  final String name;
  final String imageUrl;
  final double rating;
  final double averagePrice;
  final String openingHours;
  final String cuisine;

  const Restaurant({
    required this.name,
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
      imageUrl:
          'https://images.unsplash.com/photo-1414235077428-338989a2e8c0',
      rating: 4.8,
      averagePrice: 25,
      openingHours: '12:00 PM - 11:00 PM',
      cuisine: 'Syrian',
    ),
    Restaurant(
      name: 'Beit Sitti',
      imageUrl:
          'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4',
      rating: 4.7,
      averagePrice: 20,
      openingHours: '1:00 PM - 10:00 PM',
      cuisine: 'Syrian',
    ),
    Restaurant(
      name: 'Levant Table',
      imageUrl:
          'https://images.unsplash.com/photo-1514933651103-005eec06c04b',
      rating: 4.6,
      averagePrice: 30,
      openingHours: '12:00 PM - 12:00 AM',
      cuisine: 'Lebanese',
    ),
    Restaurant(
      name: 'Olive Garden',
      imageUrl:
          'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4',
      rating: 4.5,
      averagePrice: 35,
      openingHours: '11:00 AM - 11:00 PM',
      cuisine: 'Italian',
    ),
  ];

  String _localizedDescription(
    AppLocalizations l10n,
    String restaurantName,
  ) {
    switch (restaurantName) {
      case 'Naranj Restaurant':
        return l10n.naranjDescription;
      case 'Beit Sitti':
        return l10n.beitSittiDescription;
      case 'Levant Table':
        return l10n.levantTableDescription;
      default:
        return l10n.oliveGardenDescription;
    }
  }

  String _localizedAddress(
    AppLocalizations l10n,
    String restaurantName,
  ) {
    switch (restaurantName) {
      case 'Naranj Restaurant':
        return l10n.addressOldDamascus;
      case 'Beit Sitti':
        return l10n.addressDamascusSample;
      case 'Levant Table':
        return l10n.addressDamascusCenter;
      default:
        return l10n.addressDamascus;
    }
  }

  String _localizedCuisine(
    AppLocalizations l10n,
    String cuisine,
  ) {
    switch (cuisine) {
      case 'Syrian':
        return l10n.cuisineSyrian;
      case 'Lebanese':
        return l10n.cuisineLebanese;
      case 'Italian':
        return l10n.cuisineItalian;
      default:
        return l10n.cuisineInternational;
    }
  }

  String _localizedCategory(
    AppLocalizations l10n,
    String category,
  ) {
    switch (category) {
      case 'All':
        return l10n.categoryAll;
      case 'Syrian':
        return l10n.cuisineSyrian;
      case 'Lebanese':
        return l10n.cuisineLebanese;
      case 'Italian':
        return l10n.cuisineItalian;
      default:
        return l10n.cuisineInternational;
    }
  }

  List<Restaurant> _filteredRestaurants(AppLocalizations l10n) {
    final query = _searchController.text.toLowerCase();

    return _restaurants.where((restaurant) {
      final matchesSearch =
          restaurant.name.toLowerCase().contains(query) ||
          _localizedAddress(
            l10n,
            restaurant.name,
          ).toLowerCase().contains(query);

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

  void _openRestaurantDetails(
    Restaurant restaurant,
    AppLocalizations l10n,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RestaurantDetailsScreen(
          name: restaurant.name,
          description: _localizedDescription(
            l10n,
            restaurant.name,
          ),
          address: _localizedAddress(
            l10n,
            restaurant.name,
          ),
          imageUrl: restaurant.imageUrl,
          rating: restaurant.rating,
          averagePrice: restaurant.averagePrice,
          openingHours: restaurant.openingHours,
          cuisine: _localizedCuisine(
            l10n,
            restaurant.cuisine,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField(AppLocalizations l10n) {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(
        color: AppTheme.textDark,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: l10n.searchRestaurants,
        hintStyle: const TextStyle(
          color: AppTheme.labelSecondary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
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

  Widget _buildCategoryFilters(AppLocalizations l10n) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final selected = _selectedCategory == category;

          return ChoiceChip(
            label: Text(
              _localizedCategory(l10n, category),
            ),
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
                  ? AppTheme.labelSelected
                  : AppTheme.labelSecondary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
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

  Widget _buildRestaurantCard(
    Restaurant restaurant,
    AppLocalizations l10n,
  ) {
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
          _openRestaurantDetails(restaurant, l10n);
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
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          restaurant.rating.toString(),
                          style: const TextStyle(
                            color: AppTheme.textDark,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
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
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _localizedDescription(
                      l10n,
                      restaurant.name,
                    ),
                    style: const TextStyle(
                      color: AppTheme.labelSecondary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 19,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          _localizedAddress(
                            l10n,
                            restaurant.name,
                          ),
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppTheme.labelSecondary,
                            fontWeight: FontWeight.w600,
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
                        size: 19,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _localizedCuisine(
                          l10n,
                          restaurant.cuisine,
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppTheme.labelSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        l10n.averagePrice(
                          restaurant.averagePrice.toStringAsFixed(0),
                        ),
                        style: const TextStyle(
                          color: AppTheme.primaryGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 19,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        restaurant.openingHours,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.labelSecondary,
                          fontWeight: FontWeight.w600,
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
    final l10n = AppLocalizations.of(context)!;
    final restaurants = _filteredRestaurants(l10n);

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.primaryGreen,
        elevation: 0,
        title: Text(
          l10n.restaurantsTitle,
          style: const TextStyle(
            fontSize: 21,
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
                  Text(
                    l10n.discoverSyrianDining,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    l10n.exploreRestaurantsDescription,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppTheme.labelSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildSearchField(l10n),
                  const SizedBox(height: 15),
                  _buildCategoryFilters(l10n),
                ],
              ),
            ),
            Expanded(
              child: restaurants.isEmpty
                  ? Center(
                      child: Text(
                        l10n.noRestaurantsFound,
                        style: const TextStyle(
                          color: AppTheme.labelSecondary,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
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
                          l10n,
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
