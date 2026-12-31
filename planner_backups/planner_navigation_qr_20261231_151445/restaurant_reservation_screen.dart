import 'package:flutter/material.dart';

import '../../core/auth/auth_service.dart';
import '../../core/auth/auth_entry_screen.dart';
import '../../core/services/hotel_api_service.dart';
import '../../core/theme/app_theme.dart';

class RestaurantReservationScreen extends StatefulWidget {
  final int restaurantId;
  final String restaurantName;

  const RestaurantReservationScreen({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
  });

  @override
  State<RestaurantReservationScreen> createState() =>
      _RestaurantReservationScreenState();
}

class _RestaurantReservationScreenState
    extends State<RestaurantReservationScreen> {
  late DateTime selectedDate;

  TimeOfDay selectedTime = const TimeOfDay(
    hour: 19,
    minute: 0,
  );

  int numberOfPeople = 2;
  bool isSubmitting = false;

  bool get isArabic =>
      Localizations.localeOf(context).languageCode == 'ar';

  String get reservationTitle =>
      isArabic ? 'حجز طاولة' : 'Reserve a Table';

  @override
  void initState() {
    super.initState();

    selectedDate = DateUtils.dateOnly(
      DateTime.now().add(const Duration(days: 1)),
    );
  }

  Future<void> _selectDate() async {
    final now = DateUtils.dateOnly(DateTime.now());

    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate.isBefore(now)
          ? now
          : selectedDate,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryGreen,
              onPrimary: Colors.white,
              surface: AppTheme.ivory,
              onSurface: AppTheme.textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        selectedDate = DateUtils.dateOnly(picked);
      });
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryGreen,
              onPrimary: Colors.white,
              surface: AppTheme.ivory,
              onSurface: AppTheme.textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        selectedTime = picked;
      });
    }
  }

  DateTime _buildStartDateTime() {
    return DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );
  }

  String _extractErrorMessage(Object error) {
    var message = error.toString().trim();

    if (message.startsWith('Exception: ')) {
      message = message.substring('Exception: '.length);
    }

    if (message.isEmpty) {
      return isArabic
          ? 'تعذر إكمال الحجز. يرجى المحاولة مرة أخرى.'
          : 'Unable to complete the reservation.';
    }

    return message;
  }

  Future<void> _confirmReservation() async {
    if (isSubmitting) return;

    setState(() {
      isSubmitting = true;
    });

    try {
      // Authentication.
      if (!AuthService.isLoggedIn.value) {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AuthEntryScreen(),
          ),
        );

        if (!mounted) return;

        if (result != true && !AuthService.isLoggedIn.value) {
          setState(() {
            isSubmitting = false;
          });
          return;
        }
      }

      // Build the selected reservation date and time.
      final startDateTime = _buildStartDateTime();

      final endDateTime = startDateTime.add(
        const Duration(minutes: 90),
      );

      // Validate that the reservation is in the future.
      if (!startDateTime.isAfter(DateTime.now())) {
        setState(() {
          isSubmitting = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'يرجى اختيار موعد حجز في المستقبل.'
                  : 'Please select a future reservation time.',
            ),
          ),
        );

        return;
      }

      // Diagnostic information.
      final utcOffset = DateTime.now().timeZoneOffset;

      debugPrint('');
      debugPrint('========== RESTAURANT BOOKING REQUEST ==========');
      debugPrint('Restaurant name: ${widget.restaurantName}');
      debugPrint('Restaurant ID: ${widget.restaurantId}');
      debugPrint('Selected date: ${selectedDate.toIso8601String()}');
      debugPrint('Selected time: ${selectedTime.format(context)}');
      debugPrint('Start DateTime: $startDateTime');
      debugPrint('End DateTime: $endDateTime');
      debugPrint('Start ISO: ${startDateTime.toIso8601String()}');
      debugPrint('End ISO: ${endDateTime.toIso8601String()}');
      debugPrint('Number of people: $numberOfPeople');
      debugPrint('Device timezone: ${DateTime.now().timeZoneName}');
      debugPrint('UTC offset: $utcOffset');
      debugPrint('Start is UTC: ${startDateTime.isUtc}');
      debugPrint('================================================');
      debugPrint('');

      // Submit reservation to Laravel.
      final response =
          await HotelApiService.createRestaurantBooking(
        restaurantId: widget.restaurantId,
        startDateTime: startDateTime,
        endDateTime: endDateTime,
        numberOfPeople: numberOfPeople,
        currency: 'USD',
      );

      if (!mounted) return;

      debugPrint('RESTAURANT BOOKING RESPONSE: $response');

      final bookingId = response['id']?.toString() ??
          response['booking_id']?.toString() ??
          response['booking']?['id']?.toString();

      final bookingReference =
          response['booking_reference']?.toString() ??
          response['reference']?.toString() ??
          (bookingId != null ? 'REST-$bookingId' : 'N/A');

      setState(() {
        isSubmitting = false;
      });

      await _showSuccessDialog(bookingReference);
    } catch (error, stackTrace) {
      debugPrint('');
      debugPrint('========== RESTAURANT BOOKING ERROR ==========');
      debugPrint('Restaurant ID: ${widget.restaurantId}');
      debugPrint('Error: $error');
      debugPrint('Stack trace: $stackTrace');
      debugPrint('================================================');
      debugPrint('');

      if (!mounted) return;

      setState(() {
        isSubmitting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_extractErrorMessage(error)),
          backgroundColor: Colors.red.shade800,
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  Future<void> _showSuccessDialog(String reference) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.ivory,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: AppTheme.primaryGreen,
                size: 65,
              ),
              const SizedBox(height: 16),
              Text(
                isArabic
                    ? 'تم إرسال طلب الحجز'
                    : 'Reservation Submitted',
                style: const TextStyle(
                  color: AppTheme.primaryGreen,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                isArabic
                    ? 'تم إرسال طلب حجز طاولتك في ${widget.restaurantName}. حالة الحجز: قيد الانتظار.'
                    : 'Your table reservation request at ${widget.restaurantName} has been submitted. Status: Pending.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textDark,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isArabic ? 'رقم الحجز' : 'Booking Reference',
                style: const TextStyle(
                  color: AppTheme.labelSecondary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              SelectableText(
                reference,
                style: const TextStyle(
                  color: AppTheme.primaryGreen,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);

                    Navigator.of(context).popUntil(
                      (route) => route.isFirst,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    isArabic ? 'تم' : 'Done',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');

    if (isArabic) {
      final period = time.period == DayPeriod.am ? 'ص' : 'م';
      return '$hour:$minute $period';
    }

    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.primaryGreen,
        elevation: 0,
        title: Text(
          reservationTitle,
          style: const TextStyle(
            fontSize: 21,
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
                    widget.restaurantName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isArabic
                        ? 'اختر التاريخ والوقت وعدد الأشخاص المناسب لك.'
                        : 'Choose your preferred date, time, and party size.',
                    style: const TextStyle(
                      color: AppTheme.labelSecondary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 28),

                  _buildSectionTitle(
                    isArabic ? 'تاريخ الحجز' : 'Reservation Date',
                  ),
                  const SizedBox(height: 10),
                  _buildSelectionTile(
                    icon: Icons.calendar_month_outlined,
                    value: _formatDate(selectedDate),
                    onTap: _selectDate,
                  ),

                  const SizedBox(height: 24),

                  _buildSectionTitle(
                    isArabic ? 'وقت الحجز' : 'Reservation Time',
                  ),
                  const SizedBox(height: 10),
                  _buildSelectionTile(
                    icon: Icons.access_time,
                    value: _formatTime(selectedTime),
                    onTap: _selectTime,
                  ),

                  const SizedBox(height: 24),

                  _buildSectionTitle(
                    isArabic ? 'عدد الأشخاص' : 'Number of People',
                  ),
                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.people_outline,
                          color: AppTheme.primaryGreen,
                          size: 25,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            isArabic ? 'الضيوف' : 'Guests',
                            style: const TextStyle(
                              color: AppTheme.textDark,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: numberOfPeople > 1
                              ? () {
                                  setState(() {
                                    numberOfPeople--;
                                  });
                                }
                              : null,
                          icon: const Icon(
                            Icons.remove_circle_outline,
                          ),
                          color: AppTheme.primaryGreen,
                        ),
                        Text(
                          '$numberOfPeople',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        IconButton(
                          onPressed: numberOfPeople < 50
                              ? () {
                                  setState(() {
                                    numberOfPeople++;
                                  });
                                }
                              : null,
                          icon: const Icon(
                            Icons.add_circle_outline,
                          ),
                          color: AppTheme.primaryGreen,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: AppTheme.primaryGreen,
                          size: 23,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isArabic
                                ? 'لا يلزم الدفع الإلكتروني. يتم دفع قيمة الطعام مباشرة في المطعم. يخضع طلب الحجز لموافقة المطعم.'
                                : 'No online payment is required. Pay for your meal directly at the restaurant. Your reservation request is subject to restaurant approval.',
                            style: const TextStyle(
                              color: AppTheme.textDark,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              height: 1.5,
                            ),
                          ),
                        ),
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
                      isSubmitting ? null : _confirmReservation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        AppTheme.labelSecondary,
                    disabledForegroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isArabic
                              ? 'تأكيد الحجز'
                              : 'Submit Reservation',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: AppTheme.textDark,
      ),
    );
  }

  Widget _buildSelectionTile({
    required IconData icon,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: AppTheme.primaryGreen,
              size: 24,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  color: AppTheme.textDark,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down,
              color: AppTheme.labelSecondary,
              size: 25,
            ),
          ],
        ),
      ),
    );
  }
}