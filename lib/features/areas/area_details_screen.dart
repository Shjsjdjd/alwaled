
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../hotels/hotels_screen.dart';
import '../restaurants/restaurants_screen.dart';
import '../restaurants/restaurant_details_screen.dart';
import 'places_screen.dart';

class AreaDetailsScreen extends StatelessWidget {
  const AreaDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: AppTheme.ivory,
            foregroundColor: AppTheme.textDark,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                l10n.damascus,
                style: const TextStyle(
                  fontSize: 20,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      color: Colors.black54,
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/damascus-courtyard-ai-concept.png',
                    fit: BoxFit.cover,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.65),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.discoverDamascus,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.damascusOverview,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.6,
                      color: AppTheme.labelSecondary,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // PLACES
                  _buildSectionHeader(
                    context,
                    l10n.topAttractions,
                    () => _openPlaces(context),
                  ),
                  const SizedBox(height: 14),

                  _buildPlaceCard(
                    icon: Icons.mosque_outlined,
                    name: isArabic ? 'الجامع الأموي' : 'Umayyad Mosque',
                    subtitle: l10n.umayyadMosqueSubtitle,
                    rating: '4.9',
                  ),
                  _buildPlaceCard(
                    icon: Icons.account_balance_outlined,
                    name: isArabic ? 'قصر العظم' : 'Azm Palace',
                    subtitle: l10n.azmPalaceSubtitle,
                    rating: '4.7',
                  ),
                  _buildPlaceCard(
                    icon: Icons.storefront_outlined,
                    name: isArabic ? 'سوق الحميدية' : 'Al-Hamidiyya Souq',
                    subtitle: l10n.hamidiyyaSouqSubtitle,
                    rating: '4.8',
                  ),

                  const SizedBox(height: 28),

                  // HOTELS
                  _buildSectionHeader(
                    context,
                    l10n.recommendedHotels,
                    () => _openHotels(context),
                  ),
                  const SizedBox(height: 14),

                  _buildPlaceCard(
                    icon: Icons.hotel_outlined,
                    name: isArabic ? 'فندق بيت زمان' : 'Beit Zaman Hotel',
                    subtitle: l10n.beitZamanSubtitle,
                    rating: '4.6',
                    onTap: () => _openHotels(context),
                  ),
                  _buildPlaceCard(
                    icon: Icons.hotel_outlined,
                    name: isArabic
                        ? 'فندق وردة دمشق'
                        : 'Damascus Rose Hotel',
                    subtitle: l10n.damascusRoseSubtitle,
                    rating: '4.5',
                    onTap: () => _openHotels(context),
                  ),
                  _buildPlaceCard(
                    icon: Icons.hotel_outlined,
                    name: isArabic
                        ? 'فندق المدينة القديمة'
                        : 'Old City Hotel',
                    subtitle: l10n.oldCityHotelSubtitle,
                    rating: '4.4',
                    onTap: () => _openHotels(context),
                  ),

                  const SizedBox(height: 28),

                  // RESTAURANTS
                  _buildSectionHeader(
                    context,
                    l10n.recommendedRestaurants,
                    () => _openRestaurants(context),
                  ),
                  const SizedBox(height: 14),

                  _buildPlaceCard(
                    icon: Icons.restaurant_outlined,
                    name: isArabic ? 'مطعم نارنج' : 'Naranj Restaurant',
                    subtitle: l10n.naranjDescription,
                    rating: '4.8',
                    onTap: () => _openRestaurant(
                      context,
                      name: isArabic ? 'مطعم نارنج' : 'Naranj Restaurant',
                      description: l10n.naranjDescription,
                      address: l10n.addressOldDamascus,
                      imageUrl:
                          'https://images.unsplash.com/photo-1414235077428-338989a2e8c0',
                      rating: 4.8,
                      averagePrice: 25,
                      openingHours: isArabic
                          ? '12:00 م - 11:00 م'
                          : '12:00 PM - 11:00 PM',
                      cuisine: l10n.cuisineSyrian,
                    ),
                  ),

                  _buildPlaceCard(
                    icon: Icons.restaurant_outlined,
                    name: isArabic ? 'بيت ستي' : 'Beit Sitti',
                    subtitle: l10n.beitSittiDescription,
                    rating: '4.7',
                    onTap: () => _openRestaurant(
                      context,
                      name: isArabic ? 'بيت ستي' : 'Beit Sitti',
                      description: l10n.beitSittiDescription,
                      address: l10n.addressDamascusSample,
                      imageUrl:
                          'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4',
                      rating: 4.7,
                      averagePrice: 20,
                      openingHours: isArabic
                          ? '1:00 م - 10:00 م'
                          : '1:00 PM - 10:00 PM',
                      cuisine: l10n.cuisineSyrian,
                    ),
                  ),

                  _buildPlaceCard(
                    icon: Icons.restaurant_outlined,
                    name: isArabic ? 'المائدة الشامية' : 'Levant Table',
                    subtitle: l10n.levantTableDescription,
                    rating: '4.6',
                    onTap: () => _openRestaurant(
                      context,
                      name: isArabic ? 'المائدة الشامية' : 'Levant Table',
                      description: l10n.levantTableDescription,
                      address: l10n.addressDamascusCenter,
                      imageUrl:
                          'https://images.unsplash.com/photo-1514933651103-005eec06c04b',
                      rating: 4.6,
                      averagePrice: 30,
                      openingHours: isArabic
                          ? '12:00 م - 12:00 ص'
                          : '12:00 PM - 12:00 AM',
                      cuisine: l10n.cuisineLebanese,
                    ),
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // SECTION HEADER WITH VIEW ALL BUTTON
  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    VoidCallback onViewAll,
  ) {
    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
        ),
        TextButton(
          onPressed: onViewAll,
          child: Text(
            isArabic ? 'عرض الكل' : 'View All',
            style: const TextStyle(
              color: AppTheme.primaryGreen,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  // NAVIGATION
  void _openHotels(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const HotelsScreen(),
      ),
    );
  }

  void _openRestaurants(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RestaurantsScreen(),
      ),
    );
  }

  void _openPlaces(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PlacesScreen(),
      ),
    );
  }

  void _openRestaurant(
    BuildContext context, {
    required String name,
    required String description,
    required String address,
    required String imageUrl,
    required double rating,
    required double averagePrice,
    required String openingHours,
    required String cuisine,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RestaurantDetailsScreen(
          name: name,
          description: description,
          address: address,
          imageUrl: imageUrl,
          rating: rating,
          averagePrice: averagePrice,
          openingHours: openingHours,
          cuisine: cuisine,
        ),
      ),
    );
  }

  // PLACE CARD
  Widget _buildPlaceCard({
    required IconData icon,
    required String name,
    required String subtitle,
    required String rating,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                color: AppTheme.ivory,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 28,
                color: AppTheme.primaryGreen,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.labelSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              children: [
                const Icon(
                  Icons.star,
                  size: 17,
                  color: AppTheme.gold,
                ),
                const SizedBox(width: 3),
                Text(
                  rating,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
