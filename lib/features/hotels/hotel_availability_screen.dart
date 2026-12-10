import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/auth_entry_screen.dart';
import 'hotel_room_selection.dart';
import 'hotel_booking_review_screen.dart';

class HotelAvailabilityScreen extends StatefulWidget {
  final String hotelName;
  final DateTime checkInDate;
  final DateTime checkOutDate;
  final int guestCount;
  final int roomCount;

  const HotelAvailabilityScreen({
    super.key,
    required this.hotelName,
    required this.checkInDate,
    required this.checkOutDate,
    required this.guestCount,
    required this.roomCount,
  });

  @override
  State<HotelAvailabilityScreen> createState() =>
      _HotelAvailabilityScreenState();
}

class _HotelAvailabilityScreenState
    extends State<HotelAvailabilityScreen> {
  final List<double> roomPrices = [45, 65, 90];

  late List<int?> selectedRoomIndices;

  @override
  void initState() {
    super.initState();

    selectedRoomIndices = List<int?>.filled(
      widget.roomCount,
      null,
    );
  }

  bool get _allRoomsSelected =>
      selectedRoomIndices.isNotEmpty &&
      selectedRoomIndices.every((index) => index != null);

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

    final l10n = AppLocalizations.of(context)!;

    final roomTypes = [
      l10n.standardRoom,
      l10n.deluxeRoom,
      l10n.familyRoom,
    ];

    final selectedRooms = List.generate(
      selectedRoomIndices.length,
      (index) {
        final selectedIndex = selectedRoomIndices[index]!;

        return HotelRoomSelection(
          roomType: roomTypes[selectedIndex],
          nightlyPrice: roomPrices[selectedIndex],
        );
      },
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HotelBookingReviewScreen(
          hotelName: widget.hotelName,
          selectedRooms: selectedRooms,
          checkInDate: widget.checkInDate,
          checkOutDate: widget.checkOutDate,
          guestCount: widget.guestCount,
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

    final roomTypes = [
      l10n.standardRoom,
      l10n.deluxeRoom,
      l10n.familyRoom,
    ];

    final roomIcons = [
      Icons.bed_outlined,
      Icons.king_bed_outlined,
      Icons.meeting_room_outlined,
    ];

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
              child: ListView(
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
                          Icons.people_outline,
                          l10n.guestCount,
                          '${widget.guestCount}',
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
                  Text(
                    l10n.availableRooms,
                    style: const TextStyle(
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
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: AppTheme.primaryGreen,
                          size: 20,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            l10n.demoAvailability,
                            style: const TextStyle(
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
                    return Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.border,
                        ),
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
                              if (selectedRoomIndices[roomIndex] != null)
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
                          ...List.generate(roomTypes.length, (typeIndex) {
                            final isSelected =
                                selectedRoomIndices[roomIndex] == typeIndex;

                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  selectedRoomIndices[roomIndex] =
                                      typeIndex;
                                });
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(13),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppTheme.primaryGreen.withValues(
                                          alpha: 0.07,
                                        )
                                      : Colors.white,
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
                                    Icon(
                                      roomIcons[typeIndex],
                                      color: AppTheme.primaryGreen,
                                      size: 25,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            roomTypes[typeIndex],
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.textDark,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '\$${roomPrices[typeIndex].toStringAsFixed(2)} / night',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.primaryGreen,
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
                  }),
                  const SizedBox(height: 5),
                  if (_allRoomsSelected)
                    Container(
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
                            final selectedIndex =
                                selectedRoomIndices[index]!;

                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 5,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Room ${index + 1}: '
                                      '${roomTypes[selectedIndex]}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: AppTheme.labelSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '\$${roomPrices[selectedIndex].toStringAsFixed(2)}',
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
                    ),
                ],
              ),
            ),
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