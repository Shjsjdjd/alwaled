import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../reservations/booking_storage.dart';
import 'hotel_room_selection.dart';
import 'hotel_booking_confirmation_screen.dart';

class HotelCardScreen extends StatefulWidget {
  final String hotelName;
  final List<HotelRoomSelection> selectedRooms;
  final double totalPrice;
  final DateTime checkInDate;
  final DateTime checkOutDate;
  final int guestCount;

  const HotelCardScreen({
    super.key,
    required this.hotelName,
    required this.selectedRooms,
    required this.totalPrice,
    required this.checkInDate,
    required this.checkOutDate,
    required this.guestCount,
  });

  @override
  State<HotelCardScreen> createState() => _HotelCardScreenState();
}

class _HotelCardScreenState extends State<HotelCardScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _cardController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();

  bool _isProcessing = false;

  int get _numberOfNights =>
      widget.checkOutDate.difference(widget.checkInDate).inDays;

  @override
  void dispose() {
    _nameController.dispose();
    _cardController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String? _validateCardholder(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter the cardholder name';
    }

    if (value.trim().length < 3) {
      return 'Enter a valid cardholder name';
    }

    return null;
  }

  String? _validateCardNumber(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');

    if (digits.length != 16) {
      return 'Card number must contain 16 digits';
    }

    return null;
  }

  String? _validateExpiry(String? value) {
    if (value == null ||
        !RegExp(r'^\d{2}/\d{2}$').hasMatch(value)) {
      return 'Enter expiry date as MM/YY';
    }

    final parts = value.split('/');
    final month = int.tryParse(parts[0]);
    final year = int.tryParse(parts[1]);

    if (month == null || year == null || month < 1 || month > 12) {
      return 'Enter a valid expiry date';
    }

    final now = DateTime.now();
    final fullYear = 2000 + year;

    if (fullYear < now.year ||
        (fullYear == now.year && month < now.month)) {
      return 'This card has expired';
    }

    return null;
  }

  String? _validateCvv(String? value) {
    if (value == null || !RegExp(r'^\d{3,4}$').hasMatch(value)) {
      return 'Enter a valid CVV';
    }

    return null;
  }

  Future<void> _processPayment() async {
    if (_isProcessing) return;

    if (widget.selectedRooms.isEmpty || _numberOfNights <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid room selection or booking dates.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // Simulated payment. No real transaction is processed.
      await Future.delayed(const Duration(seconds: 2));

      final bookingReference = await BookingStorage.saveHotelBooking(
        hotelName: widget.hotelName,
        selectedRooms: widget.selectedRooms,
        checkInDate: widget.checkInDate,
        checkOutDate: widget.checkOutDate,
        guestCount: widget.guestCount,
        totalPrice: widget.totalPrice,
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => HotelBookingConfirmationScreen(
            hotelName: widget.hotelName,
            selectedRooms: widget.selectedRooms,
            checkInDate: widget.checkInDate,
            checkOutDate: widget.checkOutDate,
            guestCount: widget.guestCount,
            bookingReference: bookingReference,
            totalPrice: widget.totalPrice,
          ),
        ),
        (route) => route.isFirst,
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Payment could not be completed. Please try again.',
          ),
          backgroundColor: Colors.red,
        ),
      );

      setState(() {
        _isProcessing = false;
      });
    }
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
    int? maxLength,
    String? hint,
    bool obscureText = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLength: maxLength,
        obscureText: obscureText,
        validator: validator,
        style: const TextStyle(
          fontSize: 15,
          color: AppTheme.textDark,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          counterText: '',
          labelStyle: const TextStyle(
            color: AppTheme.labelSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          floatingLabelStyle: const TextStyle(
            color: AppTheme.primaryGreen,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          hintStyle: const TextStyle(
            color: AppTheme.labelHint,
            fontSize: 14,
          ),
          errorStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppTheme.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppTheme.primaryGreen,
              width: 1.5,
            ),
          ),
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
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lock_outline,
                  color: AppTheme.primaryGreen,
                  size: 35,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Card Details',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter your card information to complete your hotel booking.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.labelSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 25),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Booking Total',
                        style: TextStyle(
                          color: AppTheme.labelSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '\$${widget.totalPrice.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: AppTheme.primaryGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 25,
                        ),
                      ),
                      const Divider(height: 25),
                      Text(
                        widget.hotelName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 12),

                      ...widget.selectedRooms.asMap().entries.map((entry) {
                        final index = entry.key;
                        final room = entry.value;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Room ${index + 1}: ${room.roomType}',
                                  style: const TextStyle(
                                    color: AppTheme.labelSecondary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Text(
                                '\$${room.nightlyPrice.toStringAsFixed(2)}/night',
                                style: const TextStyle(
                                  color: AppTheme.textDark,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),

                      const Divider(height: 20),
                      Text(
                        '${widget.selectedRooms.length} room(s) • $_numberOfNights night(s)',
                        style: const TextStyle(
                          color: AppTheme.labelSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${_formatDate(widget.checkInDate)} - ${_formatDate(widget.checkOutDate)}',
                        style: const TextStyle(
                          color: AppTheme.labelSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${widget.guestCount} guest(s)',
                        style: const TextStyle(
                          color: AppTheme.labelSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                _buildTextField(
                  label: 'Cardholder Name',
                  controller: _nameController,
                  validator: _validateCardholder,
                  hint: 'Name on card',
                ),

                _buildTextField(
                  label: 'Card Number',
                  controller: _cardController,
                  validator: _validateCardNumber,
                  keyboardType: TextInputType.number,
                  maxLength: 16,
                  hint: '16-digit card number',
                ),

                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        label: 'Expiry Date',
                        controller: _expiryController,
                        validator: _validateExpiry,
                        keyboardType: TextInputType.datetime,
                        maxLength: 5,
                        hint: 'MM/YY',
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildTextField(
                        label: 'CVV',
                        controller: _cvvController,
                        validator: _validateCvv,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        hint: '123',
                        obscureText: true,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.all(14),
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
                        size: 22,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Demo payment only. No real card transaction will be processed.',
                          style: TextStyle(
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

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : _processPayment,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppTheme.labelDisabled,
                      disabledForegroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                            width: 23,
                            height: 23,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Pay \$${widget.totalPrice.toStringAsFixed(2)}',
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
}