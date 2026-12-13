import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

class PlacesScreen extends StatelessWidget {
  const PlacesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final places = [
      {
        'name': l10n.umayyadMosque,
        'subtitle': l10n.umayyadMosqueSubtitle,
        'rating': '4.9',
        'icon': Icons.mosque_outlined,
      },
      {
        'name': l10n.azmPalace,
        'subtitle': l10n.azmPalaceSubtitle,
        'rating': '4.7',
        'icon': Icons.account_balance_outlined,
      },
      {
        'name': l10n.hamidiyyaSouq,
        'subtitle': l10n.hamidiyyaSouqSubtitle,
        'rating': '4.8',
        'icon': Icons.storefront_outlined,
      },
      {
        'name': l10n.palmyraSite,
        'subtitle': l10n.palmyraSiteSubtitle,
        'rating': '4.9',
        'icon': Icons.account_balance_outlined,
      },
      {
        'name': l10n.aleppoCitadel,
        'subtitle': l10n.aleppoCitadelSubtitle,
        'rating': '4.8',
        'icon': Icons.castle_outlined,
      },
      {
        'name': l10n.krakDesChevaliers,
        'subtitle': l10n.krakDesChevaliersSubtitle,
        'rating': '4.9',
        'icon': Icons.castle_outlined,
      },
      {
        'name': l10n.bosraAncientCity,
        'subtitle': l10n.bosraAncientCitySubtitle,
        'rating': '4.7',
        'icon': Icons.account_balance_outlined,
      },
    ];

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.textDark,
        elevation: 0,
        title: Text(
          isArabic ? 'الأماكن السياحية' : 'Tourist Attractions',
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            isArabic ? 'اكتشف معالم سوريا' : 'Explore Syria',
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isArabic
                ? 'اكتشف أبرز المواقع الأثرية والمعالم التاريخية والثقافية في مختلف أنحاء سوريا.'
                : 'Discover Syria’s remarkable archaeological sites, historic landmarks, and cultural attractions.',
            style: const TextStyle(
              fontSize: 15,
              height: 1.5,
              color: AppTheme.labelSecondary,
            ),
          ),
          const SizedBox(height: 24),
          ...places.map((place) {
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceOlive,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      place['icon'] as IconData,
                      size: 29,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place['name'] as String,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          place['subtitle'] as String,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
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
                        place['rating'] as String,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}