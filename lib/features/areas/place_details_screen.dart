import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../../core/currency/app_currency.dart';
import '../../core/services/place_api_service.dart';
import '../../core/theme/app_theme.dart';

class PlaceDetailsScreen extends StatefulWidget {
  final int placeId;

  const PlaceDetailsScreen({
    super.key,
    required this.placeId,
  });

  @override
  State<PlaceDetailsScreen> createState() => _PlaceDetailsScreenState();
}

class _PlaceDetailsScreenState extends State<PlaceDetailsScreen> {
  Map<String, dynamic>? _place;
  bool _loading = true;
  bool _isProcessing = false;
  String? _error;

  DateTime _visitDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _visitTime = const TimeOfDay(hour: 10, minute: 0);
  int _numberOfPeople = 1;

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode == 'ar';

  @override
  void initState() {
    super.initState();
    _loadPlace();
  }

  Future<void> _loadPlace() async {
    try {
      final result = await PlaceApiService.fetchPlace(widget.placeId);

      if (!mounted) return;

      setState(() {
        _place = result;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _value(dynamic value, {String fallback = ''}) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? fallback : text;
  }

  double get _entryFee =>
      double.tryParse(_place?['entry_fee']?.toString() ?? '') ?? 0;

  DateTime get _startDateTime => DateTime(
        _visitDate.year,
        _visitDate.month,
        _visitDate.day,
        _visitTime.hour,
        _visitTime.minute,
      );

  DateTime get _endDateTime =>
      _startDateTime.add(const Duration(hours: 2));

  void _showMessage(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? Colors.red.shade700 : AppTheme.primaryGreen,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();

    final selected = await showDatePicker(
      context: context,
      initialDate: _visitDate.isBefore(now)
          ? now.add(const Duration(days: 1))
          : _visitDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );

    if (selected != null && mounted) {
      setState(() {
        _visitDate = selected;
      });
    }
  }

  Future<void> _selectTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _visitTime,
    );

    if (selected != null && mounted) {
      setState(() {
        _visitTime = selected;
      });
    }
  }

  Future<void> _bookPlace() async {
    if (_isProcessing || _place == null) return;

    if (_entryFee <= 0) {
      _showMessage(
        _isArabic
            ? 'هذا المكان مجاني ولا يحتاج إلى حجز مدفوع.'
            : 'This attraction is free and does not require a paid booking.',
        isError: false,
      );
      return;
    }

    if (!_startDateTime.isAfter(DateTime.now())) {
      _showMessage(
        _isArabic
            ? 'اختر وقتاً مستقبلياً للزيارة.'
            : 'Select a future visit time.',
      );
      return;
    }

    setState(() => _isProcessing = true);

    String currentStage = 'Creating place booking';

    debugPrint('========== PLACE BOOKING START ==========');

    try {
      // STEP 1: Create the booking through Laravel.

      debugPrint('[PLACE] $currentStage');

      final bookingResponse =
          await PlaceApiService.createPlaceBooking(
        placeId: widget.placeId,
        startDateTime: _startDateTime,
        endDateTime: _endDateTime,
        numberOfPeople: _numberOfPeople,
      );

      debugPrint(
        '[PLACE] Booking response keys: ${bookingResponse.keys.toList()}',
      );

      final bookingData = bookingResponse['Place Booking'];

      if (bookingData is! Map) {
        throw Exception(
          'The server did not return valid place booking information.',
        );
      }

      final booking = Map<String, dynamic>.from(bookingData);
      final bookingId = (booking['id'] as num?)?.toInt();

      if (bookingId == null || bookingId <= 0) {
        throw Exception('The server returned an invalid booking ID.');
      }

      final serverTotal = double.tryParse(
        booking['total_price']?.toString() ?? '',
      );

      if (serverTotal == null || serverTotal <= 0) {
        throw Exception('The server returned an invalid booking total.');
      }

      final currency = _value(
        booking['currency'],
        fallback: AppCurrency.currency.value,
      );

      debugPrint('[PLACE] Booking ID: $bookingId');
      debugPrint('[PLACE] Server total: $serverTotal $currency');

      // STEP 2: Create Stripe PaymentIntent.

      currentStage = 'Creating Stripe PaymentIntent';
      debugPrint('[PLACE] $currentStage');

      final paymentResponse =
          await PlaceApiService.createPaymentIntent(
        bookingId: bookingId,
      );

      final clientSecret =
          paymentResponse['client_secret']?.toString();

      final publishableKey =
          paymentResponse['publishable_key']?.toString();

      final paymentData = paymentResponse['payment'];

      int? paymentId;

      if (paymentData is Map) {
        paymentId = (paymentData['id'] as num?)?.toInt();
      }

      paymentId ??=
          (paymentResponse['payment_id'] as num?)?.toInt();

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

      // STEP 3: Configure Stripe.

      currentStage = 'Configuring Stripe';
      debugPrint('[PLACE] $currentStage');

      Stripe.publishableKey = publishableKey;
      await Stripe.instance.applySettings();

      // STEP 4: Initialize PaymentSheet.

      currentStage = 'Initializing Stripe PaymentSheet';
      debugPrint('[PLACE] $currentStage');

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Kazdura',
          style: ThemeMode.light,
        ),
      );

      // STEP 5: Present PaymentSheet.

      currentStage = 'Presenting Stripe PaymentSheet';
      debugPrint('[PLACE] $currentStage');

      await Stripe.instance.presentPaymentSheet();

      // STEP 6: Verify payment with Laravel.

      currentStage = 'Verifying payment with Laravel';
      debugPrint('[PLACE] $currentStage');

      final verificationResponse =
          await PlaceApiService.verifyPayment(
        paymentId: paymentId,
      );

      final verifiedPayment = verificationResponse['payment'];

      final paymentStatus = verifiedPayment is Map
          ? verifiedPayment['status']?.toString().toUpperCase()
          : verificationResponse['status']
              ?.toString()
              .toUpperCase();

      debugPrint('[PLACE] Verified payment status: $paymentStatus');

      if (paymentStatus != 'SUCCESS') {
        throw Exception(
          'Payment has not been confirmed by the server. '
          'Current status: ${paymentStatus ?? 'Unknown'}',
        );
      }

      if (!mounted) return;

      // STEP 7: Show confirmation only after verified payment.

      debugPrint('[PLACE] Payment verified successfully.');

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppTheme.ivory,
          icon: const Icon(
            Icons.check_circle,
            color: AppTheme.primaryGreen,
            size: 55,
          ),
          title: Text(
            _isArabic ? 'تم تأكيد الحجز' : 'Booking Confirmed',
            style: const TextStyle(
              color: AppTheme.textDark,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isArabic
                    ? 'تم التحقق من الدفع بنجاح.'
                    : 'Your payment has been successfully verified.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                '${_isArabic ? 'رقم الحجز' : 'Booking reference'}: $bookingId',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                '${_isArabic ? 'المبلغ المدفوع' : 'Amount paid'}: '
                '${serverTotal.toStringAsFixed(2)} $currency',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
              ),
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(_isArabic ? 'تم' : 'Done'),
            ),
          ],
        ),
      );

      if (mounted) {
        Navigator.pop(context);
      }

      debugPrint('========== PLACE PAYMENT SUCCESS ==========');
    } on StripeException catch (error, stackTrace) {
      debugPrint('========== PLACE STRIPE EXCEPTION ==========');
      debugPrint('[PLACE] Failed stage: $currentStage');
      debugPrint('[STRIPE] Exception: $error');
      debugPrint('[STRIPE] Error details: ${error.error}');
      debugPrint('[STRIPE] Error code: ${error.error.code}');
      debugPrint('[STRIPE] Stack trace: $stackTrace');

      if (!mounted) return;

      _showMessage(
        error.error.localizedMessage ??
            'The payment was cancelled or could not be completed.',
      );
    } catch (error, stackTrace) {
      debugPrint('========== PLACE BOOKING EXCEPTION ==========');
      debugPrint('[PLACE] Failed stage: $currentStage');
      debugPrint('[PLACE] Error: $error');
      debugPrint('[PLACE] Stack trace: $stackTrace');

      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Widget _info(IconData icon, String title, String value) {
    if (value.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.primaryGreen, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.labelSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppTheme.textDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingSection() {
    final dateText =
        '${_visitDate.day}/${_visitDate.month}/${_visitDate.year}';

    final timeText = _visitTime.format(context);

    final currency = AppCurrency.currency.value;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isArabic ? 'احجز زيارتك' : 'Book Your Visit',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_isArabic ? 'رسوم الدخول للفرد' : 'Entry fee per person'}: '
            '${_entryFee.toStringAsFixed(2)} $currency',
            style: const TextStyle(
              color: AppTheme.labelSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _isProcessing ? null : _selectDate,
            icon: const Icon(Icons.calendar_month),
            label: Text(
              '${_isArabic ? 'تاريخ الزيارة' : 'Visit date'}: $dateText',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryGreen,
              minimumSize: const Size(double.infinity, 48),
              alignment: Alignment.centerLeft,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _isProcessing ? null : _selectTime,
            icon: const Icon(Icons.access_time),
            label: Text(
              '${_isArabic ? 'وقت الزيارة' : 'Visit time'}: $timeText',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryGreen,
              minimumSize: const Size(double.infinity, 48),
              alignment: Alignment.centerLeft,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  _isArabic ? 'عدد الأشخاص' : 'Number of people',
                  style: const TextStyle(
                    color: AppTheme.textDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: _isProcessing || _numberOfPeople <= 1
                    ? null
                    : () => setState(() => _numberOfPeople--),
                icon: const Icon(Icons.remove_circle_outline),
                color: AppTheme.primaryGreen,
              ),
              Text(
                '$_numberOfPeople',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              IconButton(
                onPressed: _isProcessing || _numberOfPeople >= 100
                    ? null
                    : () => setState(() => _numberOfPeople++),
                icon: const Icon(Icons.add_circle_outline),
                color: AppTheme.primaryGreen,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isProcessing ? null : _bookPlace,
              icon: _isProcessing
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.lock_outline),
              label: Text(
                _isProcessing
                    ? (_isArabic ? 'جارٍ المعالجة...' : 'Processing...')
                    : (_isArabic ? 'احجز وادفع' : 'Book and Pay'),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 52),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _isArabic
                ? 'مدة الزيارة المحجوزة ساعتان. يتم تأكيد الحجز بعد التحقق من الدفع.'
                : 'The booking covers a two-hour visit. Confirmation occurs only after payment verification.',
            style: const TextStyle(
              color: AppTheme.labelSecondary,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final place = _place!;
    final images = place['images'];
    String? imageUrl;

    if (images is List) {
      for (final item in images) {
        final candidate = item?.toString().trim() ?? '';
        final uri = Uri.tryParse(candidate);

        if (uri != null &&
            (uri.scheme == 'https' || uri.scheme == 'http')) {
          imageUrl = candidate;
          break;
        }
      }
    }

    final phones = place['Phone_number'];
    final phoneText = phones is List
        ? phones.map((e) => e.toString()).join(', ')
        : _value(phones);

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 260,
          pinned: true,
          backgroundColor: AppTheme.ivory,
          foregroundColor: AppTheme.textDark,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(
              _value(
                place['name'],
                fallback: _isArabic ? 'مكان سياحي' : 'Attraction',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
              ),
            ),
            background: imageUrl == null
                ? Container(
                    color: AppTheme.surfaceOlive,
                    child: const Icon(
                      Icons.location_city,
                      size: 75,
                      color: AppTheme.primaryGreen,
                    ),
                  )
                : CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    errorWidget: (_, error, stack) => Container(
                      color: AppTheme.surfaceOlive,
                      child: const Icon(
                        Icons.location_city,
                        size: 75,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _value(place['name']),
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                if (place['rating'] != null)
                  Row(
                    children: [
                      const Icon(Icons.star, color: AppTheme.gold),
                      const SizedBox(width: 5),
                      Text(
                        _value(place['rating']),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 24),
                Text(
                  _isArabic ? 'عن المكان' : 'About this place',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _value(
                    place['description'],
                    fallback: _isArabic
                        ? 'لا يوجد وصف متاح.'
                        : 'No description available.',
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: AppTheme.labelSecondary,
                  ),
                ),
                const SizedBox(height: 25),
                _info(
                  Icons.location_on_outlined,
                  _isArabic ? 'العنوان' : 'Address',
                  [
                    _value(place['address']),
                    _value(place['Area']),
                    _value(place['City']),
                  ].where((e) => e.isNotEmpty).join(', '),
                ),
                _info(
                  Icons.access_time,
                  _isArabic ? 'ساعات العمل' : 'Opening hours',
                  _value(place['opening_hours']),
                ),
                _info(
                  Icons.phone_outlined,
                  _isArabic ? 'الهاتف' : 'Phone',
                  phoneText,
                ),
                _info(
                  Icons.confirmation_number_outlined,
                  _isArabic ? 'رسوم الدخول' : 'Entry fee',
                  _entryFee <= 0
                      ? (_isArabic ? 'مجاناً' : 'Free')
                      : '${_entryFee.toStringAsFixed(2)} ${AppCurrency.currency.value}',
                ),
                if (_entryFee > 0) ...[
                  const SizedBox(height: 12),
                  _buildBookingSection(),
                ],
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.ivory,
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppTheme.primaryGreen,
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off_outlined,
                          size: 48,
                          color: AppTheme.labelSecondary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _loading = true;
                              _error = null;
                            });
                            _loadPlace();
                          },
                          child: Text(
                            _isArabic ? 'إعادة المحاولة' : 'Try Again',
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildContent(),
    );
  }
}
