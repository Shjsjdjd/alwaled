import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'restaurant_reservation_screen.dart';

class RestaurantDetailsScreen extends StatelessWidget {
  final String name;
  final String description;
  final String address;
  final String imageUrl;
  final double rating;
  final double averagePrice;
  final String openingHours;
  final String cuisine;

  const RestaurantDetailsScreen({
    super.key,
    required this.name,
    required this.description,
    required this.address,
    required this.imageUrl,
    required this.rating,
    required this.averagePrice,
    required this.openingHours,
    required this.cuisine,
  });

  String _localizedName(bool isArabic) {
    if (!isArabic) return name;

    switch (name) {
      case 'Naranj Restaurant':
      case 'مطعم نارنج':
        return 'مطعم نارنج';
      case 'Beit Sitti':
      case 'بيت ستي':
        return 'بيت ستي';
      case 'Levant Table':
      case 'المائدة الشامية':
        return 'المائدة الشامية';
      case 'Olive Garden':
        return 'حديقة الزيتون';
      default:
        return name;
    }
  }

  String _localizedOpeningHours(bool isArabic) {
    if (!isArabic) return openingHours;

    switch (openingHours) {
      case '12:00 PM - 11:00 PM':
        return '12:00 م - 11:00 م';
      case '1:00 PM - 10:00 PM':
        return '1:00 م - 10:00 م';
      case '12:00 PM - 12:00 AM':
        return '12:00 م - 12:00 ص';
      case '11:00 AM - 11:00 PM':
        return '11:00 ص - 11:00 م';
      default:
        return openingHours
            .replaceAll('PM', 'م')
            .replaceAll('AM', 'ص');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final restaurantName = _localizedName(isArabic);

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.primaryGreen,
        elevation: 0,
        title: Text(
          isArabic ? 'تفاصيل المطعم' : 'Restaurant Details',
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.network(
              imageUrl,
              height: 250,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) {
                return Container(
                  height: 250,
                  width: double.infinity,
                  color: const Color(0xFFE5E9E5),
                  child: const Icon(
                    Icons.restaurant,
                    size: 70,
                    color: AppTheme.primaryGreen,
                  ),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          restaurantName,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.star,
                        color: Colors.amber,
                        size: 22,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    cuisine,
                    style: const TextStyle(
                      color: AppTheme.labelSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    description,
                    textAlign: TextAlign.start,
                    style: const TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 25),

                  _buildInfoRow(
                    Icons.location_on_outlined,
                    isArabic ? 'العنوان' : 'Address',
                    address,
                  ),
                  const SizedBox(height: 18),

                  _buildInfoRow(
                    Icons.access_time,
                    isArabic ? 'ساعات العمل' : 'Opening Hours',
                    _localizedOpeningHours(isArabic),
                  ),
                  const SizedBox(height: 18),

                  _buildInfoRow(
                    Icons.restaurant_menu,
                    isArabic ? 'نوع المطبخ' : 'Cuisine',
                    cuisine,
                  ),
                  const SizedBox(height: 18),

                  _buildInfoRow(
                    Icons.payments_outlined,
                    isArabic ? 'متوسط السعر' : 'Average Price',
                    isArabic
                        ? '${averagePrice.toStringAsFixed(0)} دولار للشخص'
                        : '\$${averagePrice.toStringAsFixed(0)} per person',
                  ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                RestaurantReservationScreen(
                              restaurantName: restaurantName,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        isArabic ? 'احجز طاولة' : 'Reserve a Table',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String title,
    String value,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: AppTheme.primaryGreen,
          size: 23,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                textAlign: TextAlign.start,
                style: const TextStyle(
                  color: AppTheme.labelSecondary,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}