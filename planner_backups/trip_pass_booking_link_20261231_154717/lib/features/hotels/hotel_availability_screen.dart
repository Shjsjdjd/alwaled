import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/auth_entry_screen.dart';
import '../../core/services/hotel_api_service.dart';
import '../../l10n/app_localizations.dart';
import 'hotel_room_selection.dart';
import 'hotel_booking_review_screen.dart';

class HotelAvailabilityScreen extends StatefulWidget {
  final int hotelId;
  final String hotelName;
  final DateTime checkInDate;
  final DateTime checkOutDate;
  final int roomCount;

  const HotelAvailabilityScreen({
    super.key,
    required this.hotelId,
    required this.hotelName,
    required this.checkInDate,
    required this.checkOutDate,
    required this.roomCount,
  });

  @override
  State<HotelAvailabilityScreen> createState() =>
      _HotelAvailabilityScreenState();
}

class _HotelAvailabilityScreenState
    extends State<HotelAvailabilityScreen> {
  List<Map<String, dynamic>> _roomTypes = [];
  late List<int?> _selectedRoomIndices;

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _selectedRoomIndices = List<int?>.filled(
      widget.roomCount,
      null,
    );

    _loadRoomTypes();
  }

  Future<void> _loadRoomTypes() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final rooms = await HotelApiService.fetchRoomTypes(
        widget.hotelId,
      );

      if (!mounted) return;

      setState(() {
        _roomTypes = rooms;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // Handles API values returned as either numbers or numeric strings.
  int _parseInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  bool get _allRoomsSelected =>
      _selectedRoomIndices.isNotEmpty &&
      _selectedRoomIndices.every((index) => index != null);

  int _getAvailableRooms(Map<String, dynamic> room) {
    final total = _parseInt(room['total_rooms']);
    final booked = _parseInt(room['total_booked_rooms']);

    return (total - booked).clamp(0, total).toInt();
  }

  double _getRoomPrice(Map<String, dynamic> room) {
    return _parseDouble(room['price_per_night']);
  }

  int _getRoomId(Map<String, dynamic> room) {
    return _parseInt(room['id']);
  }

  String _getRoomName(Map<String, dynamic> room) {
    return room['name']?.toString() ?? 'Room';
  }

  int _getSelectedQuantity(int roomTypeIndex) {
    return _selectedRoomIndices
        .where((index) => index == roomTypeIndex)
        .length;
  }

  bool _canSelectRoomType(int roomTypeIndex) {
    if (roomTypeIndex < 0 || roomTypeIndex >= _roomTypes.length) {
      return false;
    }

    final available = _getAvailableRooms(_roomTypes[roomTypeIndex]);
    final selected = _getSelectedQuantity(roomTypeIndex);

    return selected < available;
  }

  void _selectRoomType(int roomIndex, int roomTypeIndex) {
    if (!_canSelectRoomType(roomTypeIndex)) return;

    setState(() {
      _selectedRoomIndices[roomIndex] = roomTypeIndex;
    });
  }

  Future<void> _continueBooking() async {
    if (!_allRoomsSelected) return;

    if (!AuthService.isLoggedIn.value) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const AuthEntryScreen(),
        ),
      );

      if (!mounted) return;

      if (result != true && !AuthService.isLoggedIn.value) {
        return;
      }
    }

    if (!mounted) return;

    final selectedRooms = List.generate(
      _selectedRoomIndices.length,
      (index) {
        final selectedIndex = _selectedRoomIndices[index]!;
        final room = _roomTypes[selectedIndex];

        return HotelRoomSelection(
          roomTypeId: _getRoomId(room),
          roomType: _getRoomName(room),
          nightlyPrice: _getRoomPrice(room),
        );
      },
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HotelBookingReviewScreen(
          hotelId: widget.hotelId,
          hotelName: widget.hotelName,
          selectedRooms: selectedRooms,
          checkInDate: widget.checkInDate,
          checkOutDate: widget.checkOutDate,
          roomCount: widget.roomCount,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.textDark,
        elevation: 0,
        title: Text(
          l10n.availableRooms,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _buildBody(l10n),
            ),
            if (!_isLoading && _errorMessage == null && _roomTypes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed:
                        _allRoomsSelected ? _continueBooking : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      disabledBackgroundColor:
                          AppTheme.labelDisabled,
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      l10n.continueBooking,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppTheme.primaryGreen,
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 42,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 14),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _loadRoomTypes,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_roomTypes.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No room types are currently listed for this hotel.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: AppTheme.labelSecondary,
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          widget.hotelName,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              _summaryRow(
                Icons.login,
                l10n.checkInDate,
                _formatDate(widget.checkInDate),
              ),
              const SizedBox(height: 14),
              _summaryRow(
                Icons.logout,
                l10n.checkOutDate,
                _formatDate(widget.checkOutDate),
              ),
              const SizedBox(height: 14),
              _summaryRow(
                Icons.bed_outlined,
                l10n.roomCount,
                '${widget.roomCount}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Select Your Rooms',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.gold.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                color: AppTheme.primaryGreen,
                size: 20,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Room availability reflects the hotel inventory currently '
                  'reported by the server. Final availability is checked '
                  'when the booking is submitted.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppTheme.labelSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        ...List.generate(widget.roomCount, (roomIndex) {
          return _buildRoomCard(roomIndex);
        }),
        const SizedBox(height: 5),
        if (_allRoomsSelected) _buildSelectedRoomsSummary(),
      ],
    );
  }

  Widget _buildRoomCard(int roomIndex) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bed_outlined,
                color: AppTheme.primaryGreen,
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                'Room ${roomIndex + 1}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const Spacer(),
              if (_selectedRoomIndices[roomIndex] != null)
                const Icon(
                  Icons.check_circle,
                  color: AppTheme.primaryGreen,
                  size: 21,
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Select room type',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.labelSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(_roomTypes.length, (typeIndex) {
            final room = _roomTypes[typeIndex];
            final isSelected =
                _selectedRoomIndices[roomIndex] == typeIndex;
            final available = _getAvailableRooms(room);
            final canSelect =
                _canSelectRoomType(typeIndex) || isSelected;
            final price = _getRoomPrice(room);

            return GestureDetector(
              onTap: canSelect
                  ? () => _selectRoomType(roomIndex, typeIndex)
                  : null,
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primaryGreen.withValues(alpha: 0.07)
                      : canSelect
                          ? Colors.white
                          : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.primaryGreen
                        : AppTheme.border,
                    width: isSelected ? 1.8 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.king_bed_outlined,
                      color: AppTheme.primaryGreen,
                      size: 25,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _getRoomName(room),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '\$${price.toStringAsFixed(2)} / night',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            available > 0
                                ? '$available rooms available'
                                : 'Currently unavailable',
                            style: TextStyle(
                              fontSize: 12,
                              color: available > 0
                                  ? AppTheme.labelSecondary
                                  : Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: isSelected
                          ? AppTheme.primaryGreen
                          : AppTheme.labelSecondary,
                      size: 22,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSelectedRoomsSummary() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primaryGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Selected Rooms Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryGreen,
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(widget.roomCount, (index) {
            final selectedIndex = _selectedRoomIndices[index]!;
            final room = _roomTypes[selectedIndex];

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Room ${index + 1}: ${_getRoomName(room)}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.labelSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    '\$${_getRoomPrice(room).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _summaryRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: AppTheme.primaryGreen,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.labelSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppTheme.textDark,
          ),
        ),
      ],
    );
  }
}