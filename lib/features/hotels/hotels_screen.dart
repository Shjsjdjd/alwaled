import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/main_header.dart';
import '../../core/services/hotel_api_service.dart';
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

  List<Map<String, dynamic>> _hotels = [];

  bool _isLoading = true;
  String? _errorMessage;

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode == 'ar';

  @override
  void initState() {
    super.initState();
    _loadHotels();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHotels() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final hotels = await HotelApiService.fetchHotels();

      if (!mounted) return;

      setState(() {
        _hotels = hotels;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredHotels {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return _hotels;

    return _hotels.where((hotel) {
      final name = hotel['name']?.toString().toLowerCase() ?? '';
      final description =
          hotel['description']?.toString().toLowerCase() ?? '';
      final area = hotel['Area']?.toString().toLowerCase() ?? '';

      return name.contains(query) ||
          description.contains(query) ||
          area.contains(query);
    }).toList();
  }

  String _hotelName(Map<String, dynamic> hotel) {
    return hotel['name']?.toString() ?? 'Hotel';
  }

  String _hotelDescription(Map<String, dynamic> hotel) {
    final description = hotel['description']?.toString();

    if (description == null || description.trim().isEmpty) {
      return _isArabic
          ? 'استكشف هذا الفندق وتعرّف على خيارات الإقامة المتاحة.'
          : 'Explore this hotel and discover its available accommodation options.';
    }

    return description;
  }

  String _hotelRating(Map<String, dynamic> hotel) {
    final rating = hotel['rating'];

    if (rating == null) return '—';

    if (rating is num) {
      return rating.toStringAsFixed(1);
    }

    return rating.toString();
  }

  String _hotelCity(Map<String, dynamic> hotel) {
    return hotel['City']?.toString() ?? 'Damascus';
  }

  int? _hotelId(Map<String, dynamic> hotel) {
    final id = hotel['id'];

    if (id is num) return id.toInt();

    return int.tryParse(id?.toString() ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hotels = _filteredHotels;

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
                          onPressed: () => Navigator.pop(context),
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
                        fontSize: 17,
                        color: AppTheme.labelSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (_isLoading)
                      _buildLoadingState()
                    else if (_errorMessage != null)
                      _buildErrorState()
                    else if (hotels.isEmpty)
                      _buildEmptyState()
                    else
                      ...hotels.map(
                        (hotel) => _buildHotelCard(
                          hotel: hotel,
                        ),
                      ),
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
    required Map<String, dynamic> hotel,
  }) {
    final name = _hotelName(hotel);
    final description = _hotelDescription(hotel);
    final rating = _hotelRating(hotel);
    final city = _hotelCity(hotel);
    final hotelId = _hotelId(hotel);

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
                  description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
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
                        city,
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
                    onPressed: hotelId == null
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => HotelDetailsScreen(
                                  hotelId: hotelId,
                                  hotelName: name,
                                  description: description,
                                  rating: rating,
                                ),
                              ),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppTheme.labelDisabled,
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

  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 55),
      child: Center(
        child: CircularProgressIndicator(
          color: AppTheme.primaryGreen,
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: AppTheme.labelSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              _isArabic
                  ? 'تعذّر تحميل الفنادق'
                  : 'Unable to load hotels',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.labelSecondary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadHotels,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                foregroundColor: Colors.white,
              ),
              child: Text(
                _isArabic ? 'إعادة المحاولة' : 'Try Again',
              ),
            ),
          ],
        ),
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