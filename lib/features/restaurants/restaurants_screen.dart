import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../core/theme/app_theme.dart';
import '../../core/services/hotel_api_service.dart';
import '../../l10n/app_localizations.dart';
import 'restaurant_details_screen.dart';

class Restaurant {
  final int id;
  final String name;
  final String description;
  final String address;
  final String imageUrl;
  final double rating;
  final double averagePrice;
  final String openingHours;
  final String cuisine;

  const Restaurant({
    required this.id,
    required this.name,
    required this.description,
    required this.address,
    required this.imageUrl,
    required this.rating,
    required this.averagePrice,
    required this.openingHours,
    required this.cuisine,
  });

  factory Restaurant.fromJson(
    Map<String, dynamic> json,
    bool isArabic,
  ) {
    String localizedValue(dynamic value) {
      if (value == null) return '';

      if (value is Map) {
        final languageValue = value[isArabic ? 'ar' : 'en'];
        final fallbackValue = value['en'] ?? value['ar'];

        return (languageValue ?? fallbackValue ?? '').toString();
      }

      return value.toString();
    }

    double numberValue(dynamic value) {
      if (value is num) return value.toDouble();

      return double.tryParse(value?.toString() ?? '') ?? 0;
    }

    final images = json['images'];

    String imageUrl = '';

    if (images is List && images.isNotEmpty) {
      imageUrl = images.first.toString();
    } else if (images is String) {
      imageUrl = images;
    }

    final cuisineValue = json['cuisine'] ??
        json['category'] ??
        json['cuisine_type'] ??
        '';

    return Restaurant(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: localizedValue(json['name']),
      description: localizedValue(json['description']),
      address: localizedValue(json['address']),
      imageUrl: imageUrl,
      rating: numberValue(json['rating']),
      averagePrice: numberValue(json['average_price']),
      openingHours: localizedValue(json['opening_hours']),
      cuisine: localizedValue(cuisineValue),
    );
  }
}

class RestaurantsScreen extends StatefulWidget {
  const RestaurantsScreen({super.key});

  @override
  State<RestaurantsScreen> createState() =>
      _RestaurantsScreenState();
}

class _RestaurantsScreenState extends State<RestaurantsScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  late Future<List<Restaurant>> _restaurantsFuture;

  String _selectedCategory = 'All';
  String? _loadedLanguageCode;

  bool get isArabic =>
      Localizations.localeOf(context).languageCode == 'ar';

  @override
  void initState() {
    super.initState();
    _restaurantsFuture = Future.value([]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final languageCode =
        Localizations.localeOf(context).languageCode;

    if (_loadedLanguageCode != languageCode) {
      _loadedLanguageCode = languageCode;
      _restaurantsFuture = _loadRestaurants();
    }
  }

  Future<List<Restaurant>> _loadRestaurants() async {
    final response = await HotelApiService.fetchRestaurants();

    return response
        .map((json) => Restaurant.fromJson(json, isArabic))
        .where(
          (restaurant) =>
              restaurant.id > 0 && restaurant.name.isNotEmpty,
        )
        .toList();
  }

  Future<void> _refreshRestaurants() async {
    final future = _loadRestaurants();

    setState(() {
      _restaurantsFuture = future;
    });

    await future;
  }

  List<String> _categoriesFor(List<Restaurant> restaurants) {
    final categories = restaurants
        .map((restaurant) => restaurant.cuisine.trim())
        .where((cuisine) => cuisine.isNotEmpty)
        .toSet()
        .toList();

    categories.sort();

    return ['All', ...categories];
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
      case 'International':
        return l10n.cuisineInternational;
      default:
        return category;
    }
  }

  List<Restaurant> _filteredRestaurants(
    List<Restaurant> restaurants,
  ) {
    final query = _searchController.text.trim().toLowerCase();

    return restaurants.where((restaurant) {
      final matchesSearch =
          restaurant.name.toLowerCase().contains(query) ||
          restaurant.address.toLowerCase().contains(query) ||
          restaurant.description.toLowerCase().contains(query);

      final matchesCategory =
          _selectedCategory == 'All' ||
          restaurant.cuisine == _selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  void _openRestaurantDetails(Restaurant restaurant) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RestaurantDetailsScreen(
          restaurantId: restaurant.id,
          name: restaurant.name,
          description: restaurant.description,
          address: restaurant.address,
          imageUrl: restaurant.imageUrl,
          rating: restaurant.rating,
          averagePrice: restaurant.averagePrice,
          openingHours: restaurant.openingHours,
          cuisine: restaurant.cuisine.isEmpty
              ? (isArabic ? 'غير محدد' : 'Not specified')
              : restaurant.cuisine,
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

  Widget _buildCategoryFilters(
    List<String> categories,
    AppLocalizations l10n,
  ) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = categories[index];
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
        onTap: () => _openRestaurantDetails(restaurant),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                restaurant.imageUrl.isEmpty
                    ? _imagePlaceholder()
                    : CachedNetworkImage(
                        imageUrl: restaurant.imageUrl,
                        cacheKey: restaurant.imageUrl,
                        height: 185,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => _imagePlaceholder(),
                        errorWidget: (_, _, _) =>
                            _imagePlaceholder(),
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
                          restaurant.rating.toStringAsFixed(1),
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
                  if (restaurant.description.isNotEmpty) ...[
                    const SizedBox(height: 7),
                    Text(
                      restaurant.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.labelSecondary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (restaurant.address.isNotEmpty) ...[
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
                            restaurant.address,
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppTheme.labelSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      const Icon(
                        Icons.restaurant_menu,
                        size: 19,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          restaurant.cuisine.isEmpty
                              ? (isArabic ? 'مطعم' : 'Restaurant')
                              : restaurant.cuisine,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppTheme.labelSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '\$${restaurant.averagePrice.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: AppTheme.primaryGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  if (restaurant.openingHours.isNotEmpty) ...[
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 19,
                          color: AppTheme.primaryGreen,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            restaurant.openingHours,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppTheme.labelSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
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
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 55,
              color: AppTheme.labelSecondary,
            ),
            const SizedBox(height: 15),
            Text(
              isArabic
                  ? 'تعذر تحميل المطاعم.'
                  : 'Unable to load restaurants.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _restaurantsFuture = _loadRestaurants();
                });
              },
              child: Text(
                isArabic ? 'إعادة المحاولة' : 'Retry',
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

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
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Restaurant>>(
                future: _restaurantsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryGreen,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return _buildErrorState();
                  }

                  final allRestaurants = snapshot.data ?? [];
                  final categories =
                      _categoriesFor(allRestaurants);

                  if (!categories.contains(_selectedCategory)) {
                    _selectedCategory = 'All';
                  }

                  final restaurants =
                      _filteredRestaurants(allRestaurants);

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                        ),
                        child: _buildCategoryFilters(
                          categories,
                          l10n,
                        ),
                      ),
                      const SizedBox(height: 12),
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
                            : RefreshIndicator(
                                color: AppTheme.primaryGreen,
                                onRefresh: _refreshRestaurants,
                                child: ListView.builder(
                                  padding:
                                      const EdgeInsets.fromLTRB(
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
                      ),
                    ],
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