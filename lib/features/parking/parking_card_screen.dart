
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../../core/services/parking_api_service.dart';
import '../../l10n/app_localizations.dart';
import 'parking_confirmation_screen.dart';

class ParkingCardScreen extends StatefulWidget {
  final Map<String, dynamic> location;
  final DateTime selectedDate;
  final String selectedTime;
  final String vehiclePlate;

  const ParkingCardScreen({
    super.key,
    required this.location,
    required this.selectedDate,
    required this.selectedTime,
    required this.vehiclePlate,
  });

  @override
  State<ParkingCardScreen> createState() => _ParkingCardScreenState();
}

class _ParkingCardScreenState extends State<ParkingCardScreen> {
  bool _isProcessing = false;

  static const Color _primaryColor = Color(0xFF245548);

  // ParkingResource returns:
  // 'id' => $this->venue_id
  //
  // Therefore, this is the exact ID expected by the
  // parking booking endpoint's parking_lot_id field.
  int _resolveParkingId(Map<String, dynamic> location) {
    final id = int.tryParse(location['id']?.toString() ?? '');

    if (id == null || id <= 0) {
      debugPrint('INVALID BACKEND PARKING RECORD: $location');

      throw Exception(
        'The selected parking record has an invalid backend ID.',
      );
    }

    debugPrint('BACKEND PARKING VENUE ID: $id');

    return id;
  }

  int _extractId(dynamic value, String fieldName) {
    final id = int.tryParse(value?.toString() ?? '');

    if (id == null || id <= 0) {
      throw Exception('Invalid $fieldName returned by the server.');
    }

    return id;
  }

  Map<String, dynamic> _extractObject(
    dynamic response,
    String key,
  ) {
    if (response is Map && response[key] is Map) {
      return Map<String, dynamic>.from(response[key] as Map);
    }

    throw Exception(
      'Invalid server response: missing "$key". Received: $response',
    );
  }

  DateTime _parseTime(String value, DateTime date) {
    final match = RegExp(
      r'(\d{1,2}):(\d{2})\s*(AM|PM)',
      caseSensitive: false,
    ).firstMatch(value);

    if (match == null) {
      throw FormatException('Invalid parking time: $value');
    }

    int hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();

    if (hour < 1 || hour > 12 || minute > 59) {
      throw FormatException('Invalid parking time: $value');
    }

    if (period == 'PM' && hour != 12) {
      hour += 12;
    }

    if (period == 'AM' && hour == 12) {
      hour = 0;
    }

    return DateTime(
      date.year,
      date.month,
      date.day,
      hour,
      minute,
    );
  }

  Future<void> _processPayment() async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    String currentStage = 'Initial validation';

    try {
      FocusScope.of(context).unfocus();

      // 1. Validate selected parking record.
      currentStage = 'Validating parking information';

      debugPrint('SELECTED PARKING LOCATION: ${widget.location}');

      final parkingId = _resolveParkingId(widget.location);

      // 2. Parse selected reservation time.
      currentStage = 'Preparing parking reservation';

      final timeParts = widget.selectedTime.split('-');

      if (timeParts.length != 2) {
        throw Exception('Invalid selected parking time.');
      }

      final startDateTime = _parseTime(
        timeParts[0].trim(),
        widget.selectedDate,
      );

      var endDateTime = _parseTime(
        timeParts[1].trim(),
        widget.selectedDate,
      );

      if (!endDateTime.isAfter(startDateTime)) {
        endDateTime = endDateTime.add(
          const Duration(days: 1),
        );
      }

      if (startDateTime.isBefore(DateTime.now())) {
        throw Exception('The selected parking time has passed.');
      }

      if (!endDateTime.isAfter(startDateTime)) {
        throw Exception('Invalid parking reservation duration.');
      }

      // 3. Create parking booking in Laravel.
      currentStage = 'Creating parking booking';

      final bookingResponse =
          await ParkingApiService.createParkingBooking(
        parkingId: parkingId,
        vehiclePlate: widget.vehiclePlate,
        startDateTime: startDateTime,
        endDateTime: endDateTime,
        currency: 'USD',
      );

      debugPrint('PARKING BOOKING RESPONSE: $bookingResponse');

      final booking = _extractObject(
        bookingResponse,
        'Parking Booking',
      );

      final bookingId = _extractId(
        booking['id'],
        'booking ID',
      );

      // 4. Create Stripe PaymentIntent.
      currentStage = 'Creating Stripe payment';

      final paymentResponse =
          await ParkingApiService.createPaymentIntent(
        bookingId: bookingId,
      );

      debugPrint('PARKING PAYMENT RESPONSE: $paymentResponse');

      final payment = _extractObject(
        paymentResponse,
        'payment',
      );

      final paymentId = _extractId(
        payment['id'],
        'payment ID',
      );

      final clientSecret =
          paymentResponse['client_secret']?.toString();

      final publishableKey =
          paymentResponse['publishable_key']?.toString();

      if (clientSecret == null ||
          clientSecret.isEmpty ||
          publishableKey == null ||
          publishableKey.isEmpty) {
        throw Exception(
          'Stripe credentials were missing from the server response.',
        );
      }

      // 5. Initialise Stripe.
      currentStage = 'Initialising Stripe';

      Stripe.publishableKey = publishableKey;

      await Stripe.instance.applySettings();

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Kazdura',
          style: ThemeMode.light,
        ),
      );

      // 6. Present Stripe PaymentSheet.
      currentStage = 'Processing card payment';

      await Stripe.instance.presentPaymentSheet();

      if (!mounted) return;

      // 7. Verify payment through Laravel.
      currentStage = 'Verifying payment';

      final verificationResponse =
          await ParkingApiService.verifyPayment(
        paymentId: paymentId,
      );

      debugPrint(
        'PARKING PAYMENT VERIFICATION: $verificationResponse',
      );

      final verifiedPayment = _extractObject(
        verificationResponse,
        'payment',
      );

      final paymentStatus =
          verifiedPayment['status']?.toString().toUpperCase();

      if (paymentStatus != 'SUCCESS') {
        throw Exception(
          'Payment verification failed. '
          'Server status: ${paymentStatus ?? 'Unknown'}',
        );
      }

      if (!mounted) return;

      // 8. Validate booking information returned by Laravel.
      currentStage = 'Preparing booking confirmation';

      final confirmedStart = DateTime.tryParse(
        booking['start_datetime']?.toString() ?? '',
      );

      final confirmedEnd = DateTime.tryParse(
        booking['end_datetime']?.toString() ?? '',
      );

      final totalPrice = double.tryParse(
        booking['total_price']?.toString() ?? '',
      );

      final currency = booking['currency']?.toString();

      final confirmedPlate =
          booking['vehicle_plate']?.toString();

      if (confirmedStart == null ||
          confirmedEnd == null ||
          totalPrice == null ||
          currency == null ||
          currency.isEmpty ||
          confirmedPlate == null ||
          confirmedPlate.isEmpty) {
        throw Exception(
          'The booking details returned by the server are incomplete.',
        );
      }

      // 9. Show confirmation only after successful verification.
      currentStage = 'Opening booking confirmation';

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ParkingConfirmationScreen(
            location: widget.location,
            bookingReference: bookingId.toString(),
            vehiclePlate: confirmedPlate,
            startDateTime: confirmedStart,
            endDateTime: confirmedEnd,
            totalPrice: totalPrice,
            currency: currency,
          ),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('========================================');
      debugPrint('PARKING PAYMENT FAILED');
      debugPrint('FAILED STAGE: $currentStage');
      debugPrint('ERROR: $error');
      debugPrint('STACK TRACE: $stackTrace');
      debugPrint('========================================');

      if (!mounted) return;

      setState(() => _isProcessing = false);

      final errorMessage = error
          .toString()
          .replaceFirst('Exception: ', '');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$currentStage: $errorMessage'),
          backgroundColor: Colors.red.shade800,
          duration: const Duration(seconds: 8),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lock_outline,
                size: 48,
                color: _primaryColor,
              ),
              const SizedBox(height: 20),
              Text(
                l10n.securePaymentNotice,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              _detailRow(
                'Parking',
                widget.location['name']?.toString() ?? '-',
              ),
              _detailRow(
                'Vehicle plate',
                widget.vehiclePlate,
              ),
              _detailRow(
                'Date',
                '${widget.selectedDate.day}/'
                    '${widget.selectedDate.month}/'
                    '${widget.selectedDate.year}',
              ),
              _detailRow(
                'Time',
                widget.selectedTime,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _processPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          l10n.payNow,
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

  Widget _detailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
