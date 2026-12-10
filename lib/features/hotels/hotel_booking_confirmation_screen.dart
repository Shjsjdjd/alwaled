import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'hotel_room_selection.dart';

class HotelBookingConfirmationScreen extends StatelessWidget {
  final String hotelName;
  final List<HotelRoomSelection> selectedRooms;
  final DateTime checkInDate;
  final DateTime checkOutDate;
  final int guestCount;
  final String bookingReference;
  final double totalPrice;

  const HotelBookingConfirmationScreen({
    super.key,
    required this.hotelName,
    required this.selectedRooms,
    required this.checkInDate,
    required this.checkOutDate,
    required this.guestCount,
    required this.bookingReference,
    required this.totalPrice,
  });

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.labelSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final numberOfNights =
        checkOutDate.difference(checkInDate).inDays;

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.textDark,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Booking Confirmed',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 25),

            Center(
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  size: 52,
                  color: AppTheme.primaryGreen,
                ),
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'Payment Successful!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Your hotel booking has been confirmed and saved successfully.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.labelSecondary,
              ),
            ),

            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.verified_rounded,
                    color: AppTheme.primaryGreen,
                    size: 28,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Booking Confirmed',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Your payment has been recorded successfully. '
                    'You can view your booking in My Reservations.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textDark,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _detailRow('Booking Reference', bookingReference),
                  const Divider(height: 1),
                  _detailRow('Payment Status', 'Paid'),
                  const Divider(height: 1),
                  _detailRow(
                    'Total Paid',
                    '\$${totalPrice.toStringAsFixed(2)}',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Text(
              hotelName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),

            const SizedBox(height: 18),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Selected Rooms',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),

                  const SizedBox(height: 10),

                  ...selectedRooms.asMap().entries.map((entry) {
                    final index = entry.key;
                    final room = entry.value;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Room ${index + 1}: ${room.roomType}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '\$${room.nightlyPrice.toStringAsFixed(2)} per night',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.labelSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                  const Divider(height: 20),

                  _detailRow(
                    l10n.checkInDate,
                    _formatDate(checkInDate),
                  ),
                  const Divider(height: 1),
                  _detailRow(
                    l10n.checkOutDate,
                    _formatDate(checkOutDate),
                  ),
                  const Divider(height: 1),
                  _detailRow('Number of nights', '$numberOfNights'),
                  const Divider(height: 1),
                  _detailRow(l10n.guestCount, '$guestCount'),
                  const Divider(height: 1),
                  _detailRow(
                    l10n.roomCount,
                    '${selectedRooms.length}',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).popUntil(
                    (route) => route.isFirst,
                  );
                },
                icon: const Icon(Icons.check),
                label: const Text(
                  'Done',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}