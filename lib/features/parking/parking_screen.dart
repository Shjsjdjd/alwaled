import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/services/parking_api_service.dart';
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
  bool _isLoading = true;

  String? _errorMessage;
  int? _selectedParkingId;

  List<Map<String, dynamic>> _parkingLocations = [];

  @override
  void initState() {
    super.initState();
    _loadParkingLocations();
  }

  // Fetch actual parking records from Laravel.
  Future<void> _loadParkingLocations() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final response = await ParkingApiService.fetchParkings();

      final locations = response.map((parking) {
        final id = int.tryParse(
          parking['id']?.toString() ?? '',
        );

        final latitude = double.tryParse(
          parking['latitude']?.toString() ?? '',
        );

        // The current Laravel resource uses "langitude".
        // Support "longitude" as well in case the backend
        // spelling is corrected later.
        final longitude = double.tryParse(
          (parking['longitude'] ?? parking['langitude'])
                  ?.toString() ??
              '',
        );

        final price = double.tryParse(
          parking['price_per_hour']?.toString() ?? '',
        );

        final totalSpots = int.tryParse(
          parking['total_spots']?.toString() ?? '',
        );

        if (id == null ||
            id <= 0 ||
            latitude == null ||
            longitude == null ||
            price == null ||
            totalSpots == null) {
          throw FormatException(
            'Invalid parking record received from backend: $parking',
          );
        }

        return <String, dynamic>{
          // Keep the original backend ID.
          // ParkingResource returns id = parking_lots.venue_id.
          'id': id,

          'name': parking['name']?.toString() ?? 'Parking',

          'city': parking['city']?.toString() ?? '',

          'area': parking['area']?.toString() ?? '',

          'latitude': latitude,

          'longitude': longitude,

          'price_per_hour': price,

          'total_spots': totalSpots,

          'images': parking['images'] is List
              ? parking['images']
              : [],

          'phones': parking['Phone'] is List
              ? parking['Phone']
              : [],

          // The backend currently returns active parking
          // locations but does not provide live occupancy.
          'available': true,

          'status': 'Active',

          // Compatibility fields used by the existing
          // ParkingDetailsScreen and reservation screens.
          'distance': parking['city']?.toString() ?? '',

          'price': '\$${price.toStringAsFixed(2)} / hour',
        };
      }).toList();

      if (!mounted) return;

      setState(() {
        _parkingLocations = locations;
        _isLoading = false;
      });

      debugPrint(
        'PARKING LOCATIONS RECEIVED: ${locations.length}',
      );

      for (final location in locations) {
        debugPrint(
          'PARKING RECORD: '
          'ID=${location['id']}, '
          'NAME=${location['name']}, '
          'CITY=${location['city']}, '
          'PRICE=${location['price_per_hour']}',
        );
      }
    } catch (error, stackTrace) {
      debugPrint('PARKING FETCH FAILED: $error');
      debugPrint('STACK TRACE: $stackTrace');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString().replaceFirst(
              'Exception: ',
              '',
            );
      });
    }
  }

  List<Map<String, dynamic>> _filteredLocations() {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) {
      return _parkingLocations;
    }

    return _parkingLocations.where((location) {
      final name = location['name']
          .toString()
          .toLowerCase();

      final city = location['city']
          .toString()
          .toLowerCase();

      final area = location['area']
          .toString()
          .toLowerCase();

      return name.contains(query) ||
          city.contains(query) ||
          area.contains(query);
    }).toList();
  }

  void _selectLocation(Map<String, dynamic> location) {
    setState(() {
      _selectedParkingId =
          int.parse(location['id'].toString());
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
                    _buildContent(l10n),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(AppLocalizations l10n) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Center(
          child: CircularProgressIndicator(
            color: AppTheme.primaryGreen,
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorState(l10n);
    }

    if (_parkingLocations.isEmpty) {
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

    return _showMap
        ? _buildOpenStreetMap(l10n)
        : _buildParkingList(l10n);
  }

  Widget _buildErrorState(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.border,
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: AppTheme.primaryGreen,
          ),
          const SizedBox(height: 16),
          const Text(
            'Unable to load parking locations.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _errorMessage ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.labelSecondary,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _loadParkingLocations,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
            ),
          ),
        ],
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
          _selectedParkingId = null;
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
            _selectedParkingId = null;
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
    final locations = _filteredLocations();

    if (locations.isEmpty) {
      return _buildEmptySearch(l10n);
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

  Widget _buildEmptySearch(AppLocalizations l10n) {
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

  Widget _buildParkingCard(Map<String, dynamic> location) {
    final int parkingId =
        int.parse(location['id'].toString());

    final bool selected =
        _selectedParkingId == parkingId;

    final String name = location['name'].toString();

    final String city = location['city'].toString();

    final double price =
        (location['price_per_hour'] as num).toDouble();

    final int totalSpots =
        location['total_spots'] as int;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected
              ? AppTheme.gold
              : AppTheme.border,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                Positioned(
                  top: 14,
                  right: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDE6E2),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: const Text(
                      'Active',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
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
                        city,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.labelSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.local_parking_outlined,
                      size: 19,
                      color: AppTheme.labelSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$totalSpots total spots',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.labelSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '\$${price.toStringAsFixed(2)} / hour',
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
                          builder: (context) =>
                              ParkingDetailsScreen(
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
    final locations = _filteredLocations();

    if (locations.isEmpty) {
      return _buildEmptySearch(l10n);
    }

    Map<String, dynamic>? selectedLocation;

    for (final location in locations) {
      if (location['id'] == _selectedParkingId) {
        selectedLocation = location;
        break;
      }
    }

    final firstLocation = locations.first;

    final initialCenter = LatLng(
      (firstLocation['latitude'] as num).toDouble(),
      (firstLocation['longitude'] as num).toDouble(),
    );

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
                initialCenter: initialCenter,
                initialZoom: 6,
                minZoom: 4,
                maxZoom: 19,
                onTap: (tapPosition, point) {
                  Map<String, dynamic>? nearestLocation;
                  double nearestDistance = double.infinity;

                  for (final location in locations) {
                    final markerPoint = LatLng(
                      (location['latitude'] as num).toDouble(),
                      (location['longitude'] as num).toDouble(),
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
                    final bool isSelected =
                        location['id'] == _selectedParkingId;

                    return Marker(
                      point: LatLng(
                        (location['latitude'] as num).toDouble(),
                        (location['longitude'] as num).toDouble(),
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
                              child: const Icon(
                                Icons.location_on,
                                size: 38,
                                color: AppTheme.primaryGreen,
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