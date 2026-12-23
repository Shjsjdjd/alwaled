import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/services/place_api_service.dart';
import 'place_details_screen.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/main_header.dart';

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
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _places = [];

  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  String? _loadedLanguageCode;
  int _requestId = 0;

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode == 'ar';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final languageCode =
        Localizations.localeOf(context).languageCode;

    if (_loadedLanguageCode != languageCode) {
      _loadedLanguageCode = languageCode;
      _loadPlaces();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPlaces() async {
    final requestId = ++_requestId;

    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final places = await PlaceApiService.fetchPlaces();

      if (!mounted || requestId != _requestId) return;

      setState(() {
        _places = places;
        _isLoading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _preloadImages(places);
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;

      setState(() {
        _errorMessage =
            error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _preloadImages(
    List<Map<String, dynamic>> places,
  ) async {
    for (final place in places) {
      if (!mounted) return;

      final url = _imageUrl(place);
      if (url == null) continue;

      try {
        await precacheImage(
          CachedNetworkImageProvider(url, cacheKey: url),
          context,
        );
      } catch (error) {
        debugPrint('Place image preload failed: $url | $error');
      }
    }
  }

  List<Map<String, dynamic>> get _filteredPlaces {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) return _places;

    return _places.where((place) {
      final searchableFields = [
        place['name'],
        place['description'],
        place['City'],
        place['Area'],
        place['type'],
      ];

      return searchableFields.any(
        (value) =>
            value?.toString().toLowerCase().contains(query) ?? false,
      );
    }).toList();
  }

  String _name(Map<String, dynamic> place) {
    return place['name']?.toString() ??
        (_isArabic ? 'مكان سياحي' : 'Tourist attraction');
  }

  String _description(Map<String, dynamic> place) {
    final value = place['description']?.toString().trim();

    if (value == null || value.isEmpty) {
      return _isArabic
          ? 'اكتشف هذا المعلم السياحي في سوريا.'
          : 'Discover this attraction in Syria.';
    }

    return value;
  }

  String _rating(Map<String, dynamic> place) {
    final value = place['rating'];

    if (value == null) return '—';

    if (value is num) return value.toStringAsFixed(1);

    final parsed = double.tryParse(value.toString());
    return parsed?.toStringAsFixed(1) ?? value.toString();
  }

  String _city(Map<String, dynamic> place) {
    return place['City']?.toString() ??
        (_isArabic ? 'سوريا' : 'Syria');
  }

  String? _imageUrl(Map<String, dynamic> place) {
    final images = place['images'];

    if (images is! List || images.isEmpty) return null;

    for (final image in images) {
      final rawUrl = image?.toString().trim();

      if (rawUrl == null || rawUrl.isEmpty) continue;

      final uri = Uri.tryParse(rawUrl);

      if (uri == null ||
          (uri.scheme != 'https' && uri.scheme != 'http')) {
        continue;
      }

      if (uri.host == 'images.unsplash.com') {
        final parameters =
            Map<String, String>.from(uri.queryParameters)
              ..addAll({
                'auto': 'format',
                'fit': 'crop',
                'w': '900',
                'q': '75',
              });

        return uri.replace(queryParameters: parameters).toString();
      }

      return uri.toString();
    }

    return null;
  }

  IconData _placeIcon(Map<String, dynamic> place) {
    final type = place['type']?.toString().toLowerCase() ?? '';

    if (type.contains('relig')) return Icons.mosque_outlined;
    if (type.contains('castle')) return Icons.castle_outlined;
    if (type.contains('museum')) return Icons.museum_outlined;
    if (type.contains('market')) return Icons.storefront_outlined;
    if (type.contains('histor')) {
      return Icons.account_balance_outlined;
    }

    return Icons.location_city_outlined;
  }

  Widget _imagePlaceholder(Map<String, dynamic> place) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: AppTheme.surfaceOlive,
      child: Center(
        child: Icon(
          _placeIcon(place),
          size: 76,
          color: AppTheme.primaryGreen.withValues(alpha: 0.75),
        ),
      ),
    );
  }

  Widget _buildImage(Map<String, dynamic> place) {
    final url = _imageUrl(place);

    if (url == null) return _imagePlaceholder(place);

    return CachedNetworkImage(
      imageUrl: url,
      cacheKey: url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      memCacheWidth: 1000,
      maxWidthDiskCache: 1000,
      fadeInDuration: const Duration(milliseconds: 150),
      placeholder: (context, url) => Container(
        color: AppTheme.surfaceOlive,
        child: const Center(
          child: CircularProgressIndicator(
            color: AppTheme.primaryGreen,
            strokeWidth: 2,
          ),
        ),
      ),
      errorWidget: (context, url, error) {
        debugPrint('Place image failed: $url | $error');
        return _imagePlaceholder(place);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final places = _filteredPlaces;

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      body: SafeArea(
        child: Column(
          children: [
            if (widget.onProfileTap != null)
              MainHeader(onProfileTap: widget.onProfileTap!),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(
                          _isArabic
                              ? Icons.arrow_forward_ios
                              : Icons.arrow_back_ios,
                          size: 19,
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
                          _isArabic ? 'الأماكن السياحية' : 'Tourist Attractions',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _isLoading ? null : _loadPlaces,
                        icon: const Icon(
                          Icons.refresh,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isArabic ? 'اكتشف سوريا' : 'Explore Syria',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isArabic
                        ? 'اكتشف المواقع الأثرية والمعالم التاريخية والثقافية في مختلف أنحاء سوريا.'
                        : 'Discover Syria’s archaeological sites, historic landmarks, and cultural attractions.',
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
                      setState(() => _searchQuery = value.trim());
                    },
                    textDirection:
                        _isArabic ? TextDirection.rtl : TextDirection.ltr,
                    decoration: InputDecoration(
                      hintText: _isArabic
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
                                setState(() => _searchQuery = '');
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
                        borderSide: BorderSide(color: AppTheme.border),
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
                    _isArabic ? 'أماكن تستحق الزيارة' : 'Places Worth Visiting',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 65),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    )
                  else if (_errorMessage != null)
                    _buildErrorState()
                  else if (places.isEmpty)
                    _buildEmptyState()
                  else
                    ...places.map(_buildPlaceCard),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceCard(Map<String, dynamic> place) {
    final placeId = int.tryParse(place['id']?.toString() ?? '');

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: placeId == null
          ? null
          : () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlaceDetailsScreen(placeId: placeId),
                ),
              );
            },
      child: Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 180,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildImage(place),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star,
                          size: 17,
                          color: AppTheme.gold,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _rating(place),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _name(place),
                  textAlign: _isArabic ? TextAlign.right : TextAlign.left,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _description(place),
                  textAlign: _isArabic ? TextAlign.right : TextAlign.left,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppTheme.labelSecondary,
                  ),
                ),
                const SizedBox(height: 13),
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
                        _city(place),
                        textAlign:
                            _isArabic ? TextAlign.right : TextAlign.left,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.labelSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (place['entry_fee'] != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.confirmation_number_outlined,
                        size: 18,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_isArabic ? 'رسوم الدخول' : 'Entry fee'}: ${place['entry_fee']}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.labelSecondary,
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

  Widget _buildErrorState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 45),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: AppTheme.labelSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            _isArabic ? 'تعذر تحميل الأماكن' : 'Unable to load attractions',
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
            onPressed: _loadPlaces,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
            ),
            child: Text(_isArabic ? 'إعادة المحاولة' : 'Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 45),
      child: Column(
        children: [
          const Icon(
            Icons.location_off_outlined,
            size: 44,
            color: AppTheme.labelSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            _isArabic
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
    );
  }
}

