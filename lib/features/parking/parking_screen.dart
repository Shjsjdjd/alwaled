
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/main_header.dart';
import '../../l10n/app_localizations.dart';
import 'parking_details_screen.dart';

class ParkingScreen extends StatefulWidget {
  final VoidCallback onProfileTap;

  const ParkingScreen({
    super.key,
    required this.onProfileTap,
  });

  @override
  State<ParkingScreen> createState() => _ParkingScreenState();
}

class _ParkingScreenState extends State<ParkingScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  bool _showMap = false;

  String? _selectedLocationName;

  List<Map<String, dynamic>> _getParkingLocations(
    AppLocalizations l10n,
  ) {
    return [
      {
        'name': l10n.oldCityParking,
        'distance': l10n.distanceUmayyad,
        'price': l10n.parkingPriceOldCity,
        'status': l10n.available,
        'available': true,
        'latitude': 33.5116,
        'longitude': 36.3060,
      },
      {
        'name': l10n.citadelParking,
        'distance': l10n.distanceCitadel,
        'price': l10n.parkingPriceCitadel,
        'status': l10n.limitedAvailability,
        'available': false,
        'latitude': 33.5108,
        'longitude': 36.2985,
      },
    ];
  }

  List<Map<String, dynamic>> _filteredLocations(
    AppLocalizations l10n,
  ) {
    final locations = _getParkingLocations(l10n);
    final query = _searchController.text.toLowerCase();

    if (query.isEmpty) {
      return locations;
    }

    return locations.where((location) {
      return location['name']
              .toString()
              .toLowerCase()
              .contains(query) ||
          location['distance']
              .toString()
              .toLowerCase()
              .contains(query);
    }).toList();
  }

  void _selectLocation(Map<String, dynamic> location) {
    setState(() {
      _selectedLocationName = location['name'].toString();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      body: SafeArea(
        child: Column(
          children: [
            MainHeader(
              onProfileTap: widget.onProfileTap,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(l10n),
                    const SizedBox(height: 28),
                    _buildSearchField(l10n),
                    const SizedBox(height: 24),
                    _buildViewSelector(l10n),
                    const SizedBox(height: 28),
                    Text(
                      l10n.parkingNearDamascus,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppTheme.labelSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_showMap)
                      _buildOpenStreetMap(l10n)
                    else
                      _buildParkingList(l10n),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: AppTheme.primaryGreen,
            size: 22,
          ),
          tooltip:
              MaterialLocalizations.of(context).backButtonTooltip,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(
            minWidth: 40,
            minHeight: 40,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.findParking,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 32,
                height: 3,
                decoration: BoxDecoration(
                  color: AppTheme.gold,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField(AppLocalizations l10n) {
    return TextField(
      controller: _searchController,
      onChanged: (_) {
        setState(() {
          _selectedLocationName = null;
        });
      },
      decoration: InputDecoration(
        hintText: l10n.searchParking,
        hintStyle: const TextStyle(
          color: AppTheme.labelHint,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        prefixIcon: const Icon(
          Icons.search,
          color: AppTheme.labelSecondary,
          size: 27,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 20,
          horizontal: 18,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(
            color: Color(0xFFE8E6DE),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(
            color: AppTheme.primaryGreen,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildViewSelector(AppLocalizations l10n) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEAE3D2),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: [
          _buildSelectorButton(l10n.listView, false),
          _buildSelectorButton(l10n.mapView, true),
        ],
      ),
    );
  }

  Widget _buildSelectorButton(String label, bool isMap) {
    final selected = _showMap == isMap;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _showMap = isMap;
            _selectedLocationName = null;
          });
        },
        child: Container(
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.primaryGreen
                : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: selected
                  ? Colors.white
                  : AppTheme.labelSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildParkingList(AppLocalizations l10n) {
    final locations = _filteredLocations(l10n);

    if (locations.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(30),
        child: Center(
          child: Text(
            l10n.noParkingFound,
            style: const TextStyle(
              color: AppTheme.labelSecondary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    return Column(
      children: locations.map((location) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildParkingCard(location),
        );
      }).toList(),
    );
  }

  Widget _buildParkingCard(Map<String, dynamic> location) {
    final bool available = location['available'];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Visual header
          SizedBox(
            height: 165,
            width: double.infinity,
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  height: double.infinity,
                  color: AppTheme.surfaceOlive,
                  child: Center(
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.75),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.local_parking_rounded,
                        size: 48,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                ),

                // Availability badge
                Positioned(
                  top: 14,
                  right: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: available
                          ? const Color(0xFFDDE6E2)
                          : const Color(0xFFF7F2E9),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Text(
                      location['status'],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: available
                            ? AppTheme.primaryGreen
                            : const Color(0xFF6B4B16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Parking information
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  location['name'],
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 19,
                      color: AppTheme.labelSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        location['distance'],
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.labelSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  location['price'],
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppTheme.primaryGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ParkingDetailsScreen(
                            location: location,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Text(
                      AppLocalizations.of(context)!.viewDetails,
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

  Widget _buildOpenStreetMap(AppLocalizations l10n) {
    final locations = _filteredLocations(l10n);

    if (locations.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(30),
        child: Center(
          child: Text(
            l10n.noParkingFound,
            style: const TextStyle(
              color: AppTheme.labelSecondary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    Map<String, dynamic>? selectedLocation;

    for (final location in locations) {
      if (location['name'] == _selectedLocationName) {
        selectedLocation = location;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 360,
            width: double.infinity,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: const LatLng(
                  33.5112,
                  36.3025,
                ),
                initialZoom: 15,
                minZoom: 11,
                maxZoom: 19,
                onTap: (tapPosition, point) {
                  Map<String, dynamic>? nearestLocation;
                  double nearestDistance = double.infinity;

                  for (final location in locations) {
                    final markerPoint = LatLng(
                      location['latitude'] as double,
                      location['longitude'] as double,
                    );

                    final distance = const Distance().as(
                      LengthUnit.Meter,
                      point,
                      markerPoint,
                    );

                    if (distance < nearestDistance) {
                      nearestDistance = distance;
                      nearestLocation = location;
                    }
                  }

                  if (nearestLocation != null &&
                      nearestDistance <= 150) {
                    _selectLocation(nearestLocation);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName:
                      'com.example.smart_tourism_app',
                  maxZoom: 19,
                ),
                MarkerLayer(
                  markers: locations.map((location) {
                    final bool available =
                        location['available'];

                    final bool isSelected =
                        location['name'] ==
                            _selectedLocationName;

                    return Marker(
                      point: LatLng(
                        location['latitude'] as double,
                        location['longitude'] as double,
                      ),
                      width: 64,
                      height: 64,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(32),
                          onTap: () {
                            _selectLocation(location);
                          },
                          child: Center(
                            child: AnimatedContainer(
                              duration:
                                  const Duration(milliseconds: 200),
                              width: isSelected ? 58 : 50,
                              height: isSelected ? 58 : 50,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.gold
                                      : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                              child: Icon(
                                Icons.location_on,
                                size: isSelected ? 43 : 38,
                                color: available
                                    ? AppTheme.primaryGreen
                                    : const Color(0xFF8A641F),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                ExpandableAttributionLayer(
                  alignment: Alignment.bottomRight,
                  expandedBuilder: (context) {
                    return const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text(
                        '© OpenStreetMap contributors',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.black87,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (selectedLocation != null)
          _buildParkingCard(selectedLocation)
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppTheme.border,
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.touch_app,
                  color: AppTheme.primaryGreen,
                  size: 25,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Tap a parking marker to view its details.',
                    style: TextStyle(
                      color: AppTheme.labelSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
