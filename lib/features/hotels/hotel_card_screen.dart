import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../../core/theme/app_theme.dart';
import '../../core/services/hotel_api_service.dart';
import 'hotel_room_selection.dart';
import 'hotel_booking_confirmation_screen.dart';

class HotelCardScreen extends StatefulWidget {
  final int hotelId;
  final String hotelName;
  final List<HotelRoomSelection> selectedRooms;
  final double totalPrice;
  final DateTime checkInDate;
  final DateTime checkOutDate;

  const HotelCardScreen({
    super.key,
    required this.hotelId,
    required this.hotelName,
    required this.selectedRooms,
    required this.totalPrice,
    required this.checkInDate,
    required this.checkOutDate,
  });

  @override
  State<HotelCardScreen> createState() => _HotelCardScreenState();
}

class _HotelCardScreenState extends State<HotelCardScreen> {
  bool _isProcessing = false;

  int get _numberOfNights =>
      widget.checkOutDate.difference(widget.checkInDate).inDays;

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Map<String, dynamic>? _extractBooking(
    Map<String, dynamic> response,
  ) {
    final booking = response['Hotel Booking'];

    if (booking is Map) {
      return Map<String, dynamic>.from(booking);
    }

    return null;
  }

  int? _extractPaymentId(Map<String, dynamic> response) {
    final payment = response['payment'];

    if (payment is Map) {
      return (payment['id'] as num?)?.toInt();
    }

    return (response['payment_id'] as num?)?.toInt();
  }

  Future<void> _processPayment() async {
    if (_isProcessing) return;

    if (widget.selectedRooms.isEmpty ||
        _numberOfNights <= 0 ||
        widget.hotelId <= 0) {
      _showMessage('Invalid hotel booking information.');
      return;
    }

    if (widget.selectedRooms.any((room) => room.roomTypeId <= 0)) {
      _showMessage(
        'Invalid room selection. Please select your rooms again.',
      );
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    String currentStage = 'Starting payment';

    debugPrint('========== KAZDURA PAYMENT START ==========');

    try {
      // STEP 1: Create hotel booking.

      currentStage = 'Creating hotel booking';

      debugPrint('[PAYMENT] $currentStage');

      final bookingResponse =
          await HotelApiService.createHotelBooking(
        hotelId: widget.hotelId,
        checkInDate: widget.checkInDate,
        checkOutDate: widget.checkOutDate,
        selectedRooms: widget.selectedRooms,
      );

      debugPrint('[PAYMENT] Booking response received.');
      debugPrint('[PAYMENT] Booking response keys: '
          '${bookingResponse.keys.toList()}');

      final booking = _extractBooking(bookingResponse);

      if (booking == null) {
        throw Exception(
          'The server did not return valid booking information.',
        );
      }

      final bookingId = (booking['id'] as num?)?.toInt();

      if (bookingId == null || bookingId <= 0) {
        throw Exception(
          'The server did not return a valid booking ID.',
        );
      }

      final serverTotal = double.tryParse(
        booking['total_price']?.toString() ?? '',
      );

      if (serverTotal == null || serverTotal <= 0) {
        throw Exception(
          'The server returned an invalid booking total.',
        );
      }

      debugPrint('[PAYMENT] Booking ID: $bookingId');
      debugPrint('[PAYMENT] Server total: $serverTotal');

      // STEP 2: Create Stripe PaymentIntent.

      currentStage = 'Creating Stripe PaymentIntent';

      debugPrint('[PAYMENT] $currentStage');

      final paymentResponse =
          await HotelApiService.createPaymentIntent(
        bookingId: bookingId,
      );

      debugPrint('[PAYMENT] PaymentIntent response received.');
      debugPrint('[PAYMENT] Payment response keys: '
          '${paymentResponse.keys.toList()}');

      final clientSecret =
          paymentResponse['client_secret']?.toString();

      final publishableKey =
          paymentResponse['publishable_key']?.toString();

      final paymentId = _extractPaymentId(paymentResponse);

      if (clientSecret == null ||
          clientSecret.isEmpty ||
          publishableKey == null ||
          publishableKey.isEmpty ||
          paymentId == null ||
          paymentId <= 0) {
        throw Exception(
          'The server returned incomplete payment information.',
        );
      }

      debugPrint('[PAYMENT] Payment ID: $paymentId');
      debugPrint('[PAYMENT] Client secret received: true');
      debugPrint('[PAYMENT] Publishable key received: true');

      // STEP 3: Configure Stripe.

      currentStage = 'Configuring Stripe';

      debugPrint('[PAYMENT] $currentStage');

      Stripe.publishableKey = publishableKey;

      await Stripe.instance.applySettings();

      debugPrint('[PAYMENT] Stripe settings applied.');

      // STEP 4: Initialize PaymentSheet.

      currentStage = 'Initializing Stripe PaymentSheet';

      debugPrint('[PAYMENT] $currentStage');

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Kazdura',
          style: ThemeMode.light,
        ),
      );

      debugPrint('[PAYMENT] PaymentSheet initialized.');

      // STEP 5: Present PaymentSheet.

      currentStage = 'Presenting Stripe PaymentSheet';

      debugPrint('[PAYMENT] $currentStage');

      await Stripe.instance.presentPaymentSheet();

      debugPrint('[PAYMENT] PaymentSheet completed.');

      // STEP 6: Verify payment through Laravel.

      currentStage = 'Verifying payment with Laravel';

      debugPrint('[PAYMENT] $currentStage');

      final verificationResponse =
          await HotelApiService.verifyPayment(
        paymentId: paymentId,
      );

      debugPrint('[PAYMENT] Verification response keys: '
          '${verificationResponse.keys.toList()}');

      final payment = verificationResponse['payment'];

      final paymentStatus = payment is Map
          ? payment['status']?.toString().toUpperCase()
          : verificationResponse['status']
              ?.toString()
              .toUpperCase();

      debugPrint('[PAYMENT] Verified payment status: $paymentStatus');

      if (paymentStatus != 'SUCCESS') {
        throw Exception(
          'Payment has not been confirmed by the server. '
          'Current status: ${paymentStatus ?? 'Unknown'}',
        );
      }

      if (!mounted) return;

      // STEP 7: Show confirmation.

      currentStage = 'Opening booking confirmation';

      debugPrint('[PAYMENT] $currentStage');

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => HotelBookingConfirmationScreen(
            hotelName: widget.hotelName,
            selectedRooms: widget.selectedRooms,
            checkInDate: widget.checkInDate,
            checkOutDate: widget.checkOutDate,
            bookingReference: bookingId.toString(),
            totalPrice: serverTotal,
          ),
        ),
        (route) => route.isFirst,
      );

      debugPrint('========== PAYMENT SUCCESS ==========');
    } on StripeException catch (error, stackTrace) {
      debugPrint('========== STRIPE EXCEPTION ==========');
      debugPrint('[PAYMENT] Failed stage: $currentStage');
      debugPrint('[STRIPE] Exception: $error');
      debugPrint('[STRIPE] Error details: ${error.error}');
      debugPrint('[STRIPE] Error code: ${error.error.code}');
      debugPrint(
        '[STRIPE] Localized message: '
        '${error.error.localizedMessage}',
      );
      debugPrint('[STRIPE] Stack trace: $stackTrace');

      if (!mounted) return;

      final message = error.error.localizedMessage ??
          'The payment was cancelled or could not be completed.';

      _showMessage(message);
    } catch (error, stackTrace) {
      debugPrint('========== PAYMENT EXCEPTION ==========');
      debugPrint('[PAYMENT] Failed stage: $currentStage');
      debugPrint('[PAYMENT] Error: $error');
      debugPrint('[PAYMENT] Stack trace: $stackTrace');

      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      debugPrint('[PAYMENT] Processing finished.');

      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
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
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.primaryGreen,
        elevation: 0,
        title: const Text(
          'Secure Payment',
          style: TextStyle(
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
              const Icon(
                Icons.lock_outline,
                color: AppTheme.primaryGreen,
                size: 38,
              ),
              const SizedBox(height: 12),
              const Text(
                'Complete Your Payment',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your payment will be processed securely through Stripe. '
                'Your card details are entered directly into Stripe’s '
                'secure payment interface.',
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
                      'Booking Summary',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _summaryRow('Hotel', widget.hotelName),
                    const Divider(height: 20),
                    ...widget.selectedRooms.asMap().entries.map((entry) {
                      final index = entry.key;
                      final room = entry.value;

                      return _summaryRow(
                        'Room ${index + 1}: ${room.roomType}',
                        '\$${room.nightlyPrice.toStringAsFixed(2)} / night',
                      );
                    }),
                    const Divider(height: 20),
                    _summaryRow(
                      'Check-in',
                      _formatDate(widget.checkInDate),
                    ),
                    _summaryRow(
                      'Check-out',
                      _formatDate(widget.checkOutDate),
                    ),
                    _summaryRow(
                      'Number of rooms',
                      '${widget.selectedRooms.length}',
                    ),
                    _summaryRow(
                      'Number of nights',
                      '$_numberOfNights',
                    ),
                    const Divider(height: 20),
                    _summaryRow(
                      'Estimated total',
                      '\$${widget.totalPrice.toStringAsFixed(2)}',
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'The final amount is calculated by the server '
                      'when your booking is created.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.labelSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      color: AppTheme.primaryGreen,
                      size: 22,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your booking is confirmed only after the payment '
                        'has been successfully verified by the server.',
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
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Proceed to Secure Payment',
                          style: TextStyle(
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