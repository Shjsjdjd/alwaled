import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'hotel_room_selection.dart';
import 'hotel_card_screen.dart';

class HotelPaymentScreen extends StatelessWidget {
  final String hotelName;
  final List<HotelRoomSelection> selectedRooms;
  final double totalPrice;
  final DateTime checkInDate;
  final DateTime checkOutDate;
  final int guestCount;
  final int roomCount;

  const HotelPaymentScreen({
    super.key,
    required this.hotelName,
    required this.selectedRooms,
    required this.totalPrice,
    required this.checkInDate,
    required this.checkOutDate,
    required this.guestCount,
    required this.roomCount,
  });

  int get numberOfNights =>
      checkOutDate.difference(checkInDate).inDays;

  double get totalNightlyPrice => selectedRooms.fold(
        0,
        (total, room) => total + room.nightlyPrice,
      );

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _summaryRow(
    String label,
    String value, {
    bool isTotal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: isTotal
                    ? AppTheme.textDark
                    : AppTheme.labelSecondary,
                fontWeight:
                    isTotal ? FontWeight.bold : FontWeight.w500,
                fontSize: isTotal ? 16 : 14,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: AppTheme.textDark,
                fontWeight:
                    isTotal ? FontWeight.bold : FontWeight.w600,
                fontSize: isTotal ? 19 : 14,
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

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.primaryGreen,
        elevation: 0,
        title: Text(
          l10n.paymentTitle,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.paymentMethod,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.choosePaymentMethod,
                style: const TextStyle(
                  color: AppTheme.labelSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 25),

              // Card payment method.
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppTheme.primaryGreen,
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.credit_card,
                      color: AppTheme.primaryGreen,
                      size: 32,
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.creditDebitCard,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDark,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            l10n.supportedCards,
                            style: const TextStyle(
                              color: AppTheme.labelSecondary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.check_circle,
                      color: AppTheme.primaryGreen,
                      size: 24,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              Text(
                l10n.bookingSummary,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 14),

              // Booking summary.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  children: [
                    _summaryRow('Hotel', hotelName),

                    const Divider(height: 20),

                    ...List.generate(selectedRooms.length, (index) {
                      final room = selectedRooms[index];

                      return _summaryRow(
                        'Room ${index + 1} - ${room.roomType}',
                        '\$${room.nightlyPrice.toStringAsFixed(2)} / night',
                      );
                    }),

                    const Divider(height: 20),

                    _summaryRow(
                      l10n.checkInDate,
                      _formatDate(checkInDate),
                    ),
                    _summaryRow(
                      l10n.checkOutDate,
                      _formatDate(checkOutDate),
                    ),
                    _summaryRow(
                      l10n.guestCount,
                      '$guestCount',
                    ),
                    _summaryRow(
                      l10n.roomCount,
                      '${selectedRooms.length}',
                    ),
                    _summaryRow(
                      'Combined price per night',
                      '\$${totalNightlyPrice.toStringAsFixed(2)}',
                    ),
                    _summaryRow(
                      'Number of nights',
                      '$numberOfNights',
                    ),

                    const Divider(height: 28),

                    _summaryRow(
                      l10n.totalLabel,
                      '\$${totalPrice.toStringAsFixed(2)}',
                      isTotal: true,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // Demo payment notice.
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAE3D2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: AppTheme.primaryGreen,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.demoPaymentNotice,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: selectedRooms.length != roomCount ||
                          numberOfNights <= 0
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => HotelCardScreen(
                                hotelName: hotelName,
                                selectedRooms: selectedRooms,
                                totalPrice: totalPrice,
                                checkInDate: checkInDate,
                                checkOutDate: checkOutDate,
                                guestCount: guestCount,
                              ),
                            ),
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppTheme.labelDisabled,
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: Text(
                    l10n.continueToCardDetails,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}