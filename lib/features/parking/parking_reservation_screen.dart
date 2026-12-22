import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'parking_payment_screen.dart';

class ParkingReservationScreen extends StatefulWidget {
  final Map<String, dynamic> location;
  final DateTime selectedDate;
  final String selectedTime;

  const ParkingReservationScreen({
    super.key,
    required this.location,
    required this.selectedDate,
    required this.selectedTime,
  });

  @override
  State<ParkingReservationScreen> createState() =>
      _ParkingReservationScreenState();
}

class _ParkingReservationScreenState
    extends State<ParkingReservationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _plateController = TextEditingController();

  String get formattedDate {
    final date = widget.selectedDate;
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  void dispose() {
    _plateController.dispose();
    super.dispose();
  }

  void _continueToPayment() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ParkingPaymentScreen(
          location: widget.location,
          selectedDate: widget.selectedDate,
          selectedTime: widget.selectedTime,
          vehiclePlate: _plateController.text
              .trim()
              .replaceAll(RegExp(r'\s+'), '')
              .toUpperCase(),
        ),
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
          l10n.reservationDetailsTitle,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.reviewYourBooking,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.reviewBookingDescription,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.labelSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 25),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.local_parking,
                        size: 40,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.location['name']?.toString() ?? '',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.location['distance']?.toString() ?? '',
                        style: const TextStyle(
                          color: AppTheme.labelSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Divider(),
                      const SizedBox(height: 15),
                      _detailRow(
                        Icons.calendar_month_outlined,
                        l10n.dateLabel,
                        formattedDate,
                      ),
                      const SizedBox(height: 18),
                      _detailRow(
                        Icons.access_time,
                        l10n.timeLabel,
                        widget.selectedTime,
                      ),
                      const SizedBox(height: 18),
                      _detailRow(
                        Icons.location_on_outlined,
                        l10n.locationLabel,
                        widget.location['name']?.toString() ?? '',
                      ),
                      const SizedBox(height: 18),
                      _detailRow(
                        Icons.payments_outlined,
                        l10n.priceLabel,
                        widget.location['price']?.toString() ?? '',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
                Text(
                  l10n.vehiclePlate,
                  style: const TextStyle(
                    color: AppTheme.textDark,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _plateController,
                  textCapitalization: TextCapitalization.characters,
                  textDirection: TextDirection.ltr,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[a-zA-Z0-9\s-]'),
                    ),
                    LengthLimitingTextInputFormatter(20),
                    UpperCaseTextFormatter(),
                  ],
                  decoration: InputDecoration(
                    hintText: l10n.vehiclePlateHint,
                    hintStyle: const TextStyle(
                      color: AppTheme.labelHint,
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.directions_car_outlined,
                      color: AppTheme.primaryGreen,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(
                        color: AppTheme.border,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(
                        color: AppTheme.border,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(
                        color: AppTheme.primaryGreen,
                        width: 1.5,
                      ),
                    ),
                  ),
                  validator: (value) {
                    final plate = value?.trim() ?? '';

                    if (plate.length < 3 ||
                        !RegExp(r'^[A-Z0-9-]+$').hasMatch(
                          plate.replaceAll(RegExp(r'\s+'), ''),
                        )) {
                      return l10n.invalidVehiclePlate;
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 25),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAE3D2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.bookingNotConfirmedMessage,
                          style: const TextStyle(
                            color: AppTheme.textDark,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _continueToPayment,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Text(
                      l10n.continueToPayment,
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
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: AppTheme.primaryGreen,
          size: 21,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppTheme.labelSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            softWrap: true,
            style: const TextStyle(
              color: AppTheme.textDark,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}