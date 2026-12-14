
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/main_header.dart';
import '../../l10n/app_localizations.dart';
import 'hotel_details_screen.dart';

class HotelsScreen extends StatefulWidget {
  final VoidCallback? onProfileTap;

  const HotelsScreen({
    super.key,
    this.onProfileTap,
  });

  @override
  State<HotelsScreen> createState() => _HotelsScreenState();
}

class _HotelsScreenState extends State<HotelsScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode == 'ar';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, String>> _getHotels(
    AppLocalizations l10n,
  ) {
    return [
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
  }

  List<Map<String, String>> _getFilteredHotels(
    AppLocalizations l10n,
  ) {
    final hotels = _getHotels(l10n);
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return hotels;

    return hotels.where((hotel) {
      return hotel['name']!.toLowerCase().contains(query) ||
          hotel['subtitle']!.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hotels = _getFilteredHotels(l10n);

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
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: Icon(
                            _isArabic
                                ? Icons.arrow_forward_ios
                                : Icons.arrow_back_ios,
                            size: 20,
                            color: AppTheme.primaryGreen,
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
                            l10n.recommendedHotels,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.damascus,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppTheme.labelSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _buildSearchField(),
                    const SizedBox(height: 28),
                    Text(
                      _isArabic
                          ? 'الفنادق المتاحة في دمشق'
                          : 'Hotels in Damascus',
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppTheme.labelSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (hotels.isEmpty)
                      _buildEmptyState()
                    else
                      ...hotels.map((hotel) {
                        return _buildHotelCard(
                          context: context,
                          name: hotel['name']!,
                          subtitle: hotel['subtitle']!,
                          rating: hotel['rating']!,
                        );
                      }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search,
            color: AppTheme.primaryGreen,
            size: 23,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              textDirection:
                  _isArabic ? TextDirection.rtl : TextDirection.ltr,
              decoration: InputDecoration(
                hintText: _isArabic
                    ? 'ابحث عن فندق...'
                    : 'Search hotels...',
                hintStyle: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 14,
                ),
                border: InputBorder.none,
                isCollapsed: true,
              ),
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 15,
              ),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() {});
              },
              child: const Icon(
                Icons.close,
                color: AppTheme.labelSecondary,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHotelCard({
    required BuildContext context,
    required String name,
    required String subtitle,
    required String rating,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 165,
            width: double.infinity,
            decoration: const BoxDecoration(
              color: AppTheme.surfaceOlive,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.hotel_outlined,
                  size: 76,
                  color: AppTheme.primaryGreen.withValues(alpha: 0.75),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star,
                          color: Color(0xFF8A641F),
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          rating,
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
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppTheme.labelSecondary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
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
                        AppLocalizations.of(context)!.damascus,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppTheme.labelSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => HotelDetailsScreen(
                            hotelName: name,
                            description: subtitle,
                            rating: rating,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Text(
                      _isArabic ? 'عرض التفاصيل' : 'View Details',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Icon(
              Icons.hotel_outlined,
              size: 48,
              color: AppTheme.labelSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              _isArabic
                  ? 'لم يتم العثور على فنادق'
                  : 'No hotels found',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.labelSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
