import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../areas/area_details_screen.dart';
import '../hotels/hotels_screen.dart';
import '../restaurants/restaurants_screen.dart';

class GlobalSearchScreen extends StatefulWidget {
  final Function(int) onNavigate;

  const GlobalSearchScreen({
    super.key,
    required this.onNavigate,
  });

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _SearchItem {
  final String name;
  final String arabicName;
  final String category;
  final String arabicCategory;
  final IconData icon;
  final VoidCallback onTap;

  const _SearchItem({
    required this.name,
    required this.arabicName,
    required this.category,
    required this.arabicCategory,
    required this.icon,
    required this.onTap,
  });
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode == 'ar';

  List<_SearchItem> _buildItems() {
    return [
      _SearchItem(
        name: 'Damascus',
        arabicName: 'دمشق',
        category: 'Destination',
        arabicCategory: 'وجهة سياحية',
        icon: Icons.location_city_outlined,
        onTap: () => _open(const AreaDetailsScreen()),
      ),
      _SearchItem(
        name: 'Umayyad Mosque',
        arabicName: 'الجامع الأموي',
        category: 'Attraction · Damascus',
        arabicCategory: 'معلم سياحي · دمشق',
        icon: Icons.mosque_outlined,
        onTap: () => _open(const AreaDetailsScreen()),
      ),
      _SearchItem(
        name: 'Azm Palace',
        arabicName: 'قصر العظم',
        category: 'Attraction · Damascus',
        arabicCategory: 'معلم سياحي · دمشق',
        icon: Icons.account_balance_outlined,
        onTap: () => _open(const AreaDetailsScreen()),
      ),
      _SearchItem(
        name: 'Al-Hamidiyya Souq',
        arabicName: 'سوق الحميدية',
        category: 'Attraction · Damascus',
        arabicCategory: 'معلم سياحي · دمشق',
        icon: Icons.storefront_outlined,
        onTap: () => _open(const AreaDetailsScreen()),
      ),
      _SearchItem(
        name: 'Beit Zaman Hotel',
        arabicName: 'فندق بيت زمان',
        category: 'Hotel',
        arabicCategory: 'فندق',
        icon: Icons.hotel_outlined,
        onTap: () => _open(const HotelsScreen()),
      ),
      _SearchItem(
        name: 'Damascus Rose Hotel',
        arabicName: 'فندق وردة دمشق',
        category: 'Hotel',
        arabicCategory: 'فندق',
        icon: Icons.hotel_outlined,
        onTap: () => _open(const HotelsScreen()),
      ),
      _SearchItem(
        name: 'Old City Hotel',
        arabicName: 'فندق المدينة القديمة',
        category: 'Hotel',
        arabicCategory: 'فندق',
        icon: Icons.hotel_outlined,
        onTap: () => _open(const HotelsScreen()),
      ),
      _SearchItem(
        name: 'Naranj Restaurant',
        arabicName: 'مطعم نارنج',
        category: 'Restaurant',
        arabicCategory: 'مطعم',
        icon: Icons.restaurant_outlined,
        onTap: () => _open(const RestaurantsScreen()),
      ),
      _SearchItem(
        name: 'Beit Sitti',
        arabicName: 'بيت ستي',
        category: 'Restaurant',
        arabicCategory: 'مطعم',
        icon: Icons.restaurant_outlined,
        onTap: () => _open(const RestaurantsScreen()),
      ),
      _SearchItem(
        name: 'Levant Table',
        arabicName: 'مائدة الشام',
        category: 'Restaurant',
        arabicCategory: 'مطعم',
        icon: Icons.restaurant_outlined,
        onTap: () => _open(const RestaurantsScreen()),
      ),
      _SearchItem(
        name: 'Olive Garden',
        arabicName: 'حديقة الزيتون',
        category: 'Restaurant',
        arabicCategory: 'مطعم',
        icon: Icons.restaurant_outlined,
        onTap: () => _open(const RestaurantsScreen()),
      ),
      _SearchItem(
        name: 'Old City Parking A',
        arabicName: 'موقف المدينة القديمة A',
        category: 'Parking',
        arabicCategory: 'موقف سيارات',
        icon: Icons.local_parking_outlined,
        onTap: () => widget.onNavigate(3),
      ),
      _SearchItem(
        name: 'Citadel Parking B',
        arabicName: 'موقف القلعة B',
        category: 'Parking',
        arabicCategory: 'موقف سيارات',
        icon: Icons.local_parking_outlined,
        onTap: () => widget.onNavigate(3),
      ),
      _SearchItem(
        name: 'Trip Planner',
        arabicName: 'مخطط الرحلات',
        category: 'Service',
        arabicCategory: 'خدمة',
        icon: Icons.map_outlined,
        onTap: () => widget.onNavigate(2),
      ),
      _SearchItem(
        name: 'AI Assistant',
        arabicName: 'المساعد الذكي',
        category: 'Service',
        arabicCategory: 'خدمة',
        icon: Icons.smart_toy_outlined,
        onTap: () => widget.onNavigate(1),
      ),
      _SearchItem(
        name: 'My Reservations',
        arabicName: 'حجوزاتي',
        category: 'Service',
        arabicCategory: 'خدمة',
        icon: Icons.bookmark_outline,
        onTap: () => widget.onNavigate(4),
      ),
      _SearchItem(
        name: 'My Profile',
        arabicName: 'حسابي',
        category: 'Service',
        arabicCategory: 'خدمة',
        icon: Icons.person_outline,
        onTap: () => widget.onNavigate(5),
      ),
    ];
  }

  List<_SearchItem> get _filteredItems {
    final query = _searchController.text.trim().toLowerCase();
    final items = _buildItems();

    if (query.isEmpty) return items;

    return items.where((item) {
      return item.name.toLowerCase().contains(query) ||
          item.arabicName.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query) ||
          item.arabicCategory.toLowerCase().contains(query);
    }).toList();
  }

  void _open(Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems;

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.primaryGreen,
        elevation: 0,
        title: Text(
          _isArabic ? 'البحث' : 'Search',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.textDark,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: _isArabic
                      ? 'ابحث عن وجهة أو فندق أو مطعم أو خدمة...'
                      : 'Search destinations, hotels, restaurants...',
                  hintStyle: const TextStyle(
                    color: AppTheme.labelHint,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppTheme.primaryGreen,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close,
                            color: AppTheme.labelSecondary,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppTheme.border,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppTheme.border,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppTheme.primaryGreen,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),

            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.search_off,
                            size: 52,
                            color: AppTheme.labelSecondary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _isArabic
                                ? 'لا توجد نتائج'
                                : 'No results found',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.labelSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];

                        return Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: item.onTap,
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppTheme.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: AppTheme.ivory,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      item.icon,
                                      color: AppTheme.primaryGreen,
                                    ),
                                  ),
                                  const SizedBox(width: 13),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _isArabic
                                              ? item.arabicName
                                              : item.name,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          _isArabic
                                              ? item.arabicCategory
                                              : item.category,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: AppTheme.labelSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right,
                                    color: AppTheme.primaryGreen,
                                  ),
                                ],
                              ),
                            ),
                          ),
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
