import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/auth_entry_screen.dart';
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
  int? selectedRoomIndex;

  final List<double> roomPrices = [45, 65, 90];

  Future<void> _continueBooking() async {
    if (selectedRoomIndex == null) return;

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

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HotelBookingReviewScreen(
          hotelName: widget.hotelName,
          roomType: roomTypes[selectedRoomIndex!],
          nightlyPrice: roomPrices[selectedRoomIndex!],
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
                              fontSize: 12,
                              height: 1.5,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  ...List.generate(roomTypes.length, (index) {
                    final isSelected = selectedRoomIndex == index;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedRoomIndex = index;
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.primaryGreen
                                : AppTheme.textMuted.withValues(alpha: 0.2),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryGreen.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                roomIcons[index],
                                color: AppTheme.primaryGreen,
                                size: 27,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    roomTypes[index],
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '\$${roomPrices[index].toStringAsFixed(2)} / night',
                                    style: const TextStyle(
                                      fontSize: 13,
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
                                  : AppTheme.textMuted,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: selectedRoomIndex == null
                      ? null
                      : _continueBooking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    disabledBackgroundColor:
                        AppTheme.primaryGreen.withValues(alpha: 0.35),
                    foregroundColor: Colors.white,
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
          size: 19,
          color: AppTheme.primaryGreen,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textMuted,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.textDark,
          ),
        ),
      ],
    );
  }
}