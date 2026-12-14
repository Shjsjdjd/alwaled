import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/main_header.dart';
import '../../l10n/app_localizations.dart';

class PlacesScreen extends StatefulWidget {
  final VoidCallback? onProfileTap;

  const PlacesScreen({
    super.key,
    this.onProfileTap,
  });

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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

    final filteredPlaces = places.where((place) {
      final name = (place['name'] as String).toLowerCase();
      final subtitle =
          (place['subtitle'] as String).toLowerCase();
      final query = _searchQuery.toLowerCase();

      return name.contains(query) || subtitle.contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      body: SafeArea(
        child: Column(
          children: [
            if (widget.onProfileTap != null)
              MainHeader(
                onProfileTap: widget.onProfileTap!,
              ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(
                          isArabic
                              ? Icons.arrow_forward_ios
                              : Icons.arrow_back_ios,
                          size: 19,
                          color: AppTheme.textDark,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: 40,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'الأماكن السياحية'
                              : 'Tourist Attractions',
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  Text(
                    isArabic
                        ? 'اكتشف معالم سوريا'
                        : 'Explore Syria',
                    style: const TextStyle(
                      fontSize: 28,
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

                  const SizedBox(height: 22),

                  TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.trim();
                      });
                    },
                    textDirection: isArabic
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    decoration: InputDecoration(
                      hintText: isArabic
                          ? 'ابحث عن مكان سياحي...'
                          : 'Search tourist attractions...',
                      hintStyle: const TextStyle(
                        color: AppTheme.labelSecondary,
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppTheme.labelSecondary,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                              icon: const Icon(Icons.close),
                            )
                          : null,
                      filled: true,
                      fillColor: AppTheme.white,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 16),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: AppTheme.border,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppTheme.primaryGreen,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    isArabic
                        ? 'أماكن تستحق الزيارة'
                        : 'Places Worth Visiting',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),

                  const SizedBox(height: 16),

                  if (filteredPlaces.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 45,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.location_off_outlined,
                            size: 42,
                            color: AppTheme.labelSecondary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            isArabic
                                ? 'لم يتم العثور على أماكن مطابقة.'
                                : 'No matching attractions found.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppTheme.labelSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...filteredPlaces.map((place) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppTheme.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppTheme.border,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 165,
                              width: double.infinity,
                              color: AppTheme.surfaceOlive,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Icon(
                                    place['icon'] as IconData,
                                    size: 66,
                                    color: AppTheme.primaryGreen,
                                  ),
                                  Positioned(
                                    top: 14,
                                    right: 14,
                                    child: Container(
                                      padding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.white,
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.star,
                                            size: 16,
                                            color: AppTheme.gold,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            place['rating'] as String,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight:
                                                  FontWeight.bold,
                                              color: AppTheme.textDark,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    place['name'] as String,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    place['subtitle'] as String,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.5,
                                      color:
                                          AppTheme.labelSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}