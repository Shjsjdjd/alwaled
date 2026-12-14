import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/auth_entry_screen.dart';

import '../../features/parking/parking_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/assistant/assistant_screen.dart';
import '../../features/planner/planner_screen.dart';
import '../../features/reservations/reservations_screen.dart';
import '../../features/profile/profile_screen.dart';

import '../../features/hotels/hotels_screen.dart';
import '../../features/restaurants/restaurants_screen.dart';
import '../../features/areas/places_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  int _reservationsRefreshToken = 0;

  Future<void> _selectTab(int index) async {
    // Reservations require authentication.
    if (index == 3 && !AuthService.isLoggedIn.value) {
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => const AuthEntryScreen(),
        ),
      );

      if (!mounted) return;

      if (result != true || !AuthService.isLoggedIn.value) {
        return;
      }
    }

    setState(() {
      if (index == 3) {
        _reservationsRefreshToken++;
      }

      _selectedIndex = index;
    });
  }

  // Open Parking.
  void _openParking() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ParkingScreen(
          onProfileTap: _openProfile,
        ),
      ),
    );
  }

  // Open Restaurants.
  void _openRestaurants() {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const RestaurantsScreen(),
    ),
  );
}

  // Open Hotels.
  void _openHotels() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HotelsScreen(
          onProfileTap: _openProfile,
        ),
      ),
    );
  }

  // Open Places.
  void _openPlaces() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlacesScreen(
          onProfileTap: _openProfile,
        ),
      ),
    );
  }

  // Open Profile.
  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          onLogout: () {
            Navigator.pop(context);

            setState(() {
              _selectedIndex = 0;
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final screens = [
      HomeScreen(
        onNavigate: _selectTab,
        onProfileTap: _openProfile,
        onParkingTap: _openParking,
        onRestaurantsTap: _openRestaurants,
        onHotelsTap: _openHotels,
        onPlacesTap: _openPlaces,
      ),
      AssistantScreen(
        onProfileTap: _openProfile,
      ),
      PlannerScreen(
        onProfileTap: _openProfile,
      ),
      ReservationsScreen(
        key: ValueKey(_reservationsRefreshToken),
        onProfileTap: _openProfile,
        refreshTrigger: _reservationsRefreshToken,
      ),
    ];

    final destinations = [
      NavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: const Icon(Icons.home),
        label: l10n.home,
      ),
      NavigationDestination(
        icon: const Icon(Icons.auto_awesome_outlined),
        selectedIcon: const Icon(Icons.auto_awesome),
        label: l10n.assistant,
      ),
      NavigationDestination(
        icon: const Icon(Icons.map_outlined),
        selectedIcon: const Icon(Icons.map),
        label: l10n.planner,
      ),
      NavigationDestination(
        icon: const Icon(Icons.confirmation_number_outlined),
        selectedIcon: const Icon(Icons.confirmation_number),
        label: l10n.reservations,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(
              fontSize: isArabic ? 13 : 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.labelSecondary,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _selectTab,
          destinations: destinations,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE5EFE9),
          labelBehavior:
              NavigationDestinationLabelBehavior.alwaysShow,
        ),
      ),
    );
  }
}