import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'hotel_details_screen.dart';

class HotelsScreen extends StatelessWidget {
  const HotelsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final hotels = [
      {
        'name': 'Beit Zaman Hotel',
        'subtitle': l10n.beitZamanSubtitle,
        'rating': '4.6',
      },
      {
        'name': 'Damascus Rose Hotel',
        'subtitle': l10n.damascusRoseSubtitle,
        'rating': '4.5',
      },
      {
        'name': 'Old City Hotel',
        'subtitle': l10n.oldCityHotelSubtitle,
        'rating': '4.4',
      },
    ];

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        title: Text(
          l10n.recommendedHotels,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.textDark,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            l10n.damascus,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.recommendedHotels,
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.labelSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),

          ...hotels.map((hotel) {
            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppTheme.border),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HotelDetailsScreen(
                        hotelName: hotel['name']!,
                        description: hotel['subtitle']!,
                        rating: hotel['rating']!,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 65,
                        height: 65,
                        decoration: BoxDecoration(
                          color: AppTheme.ivory,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.hotel_outlined,
                          size: 32,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hotel['name']!,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              hotel['subtitle']!,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppTheme.labelSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star,
                                  size: 17,
                                  color: Color(0xFF8A641F),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  hotel['rating']!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: AppTheme.labelSecondary,
                        size: 24,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}