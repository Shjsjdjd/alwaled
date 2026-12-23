import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/auth_entry_screen.dart';
import '../../l10n/app_localizations.dart';
import 'parking_reservation_screen.dart';

class ParkingDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> location;

  const ParkingDetailsScreen({
    super.key,
    required this.location,
  });

  @override
  State<ParkingDetailsScreen> createState() =>
      _ParkingDetailsScreenState();
}

class _ParkingDetailsScreenState extends State<ParkingDetailsScreen> {
  DateTime selectedDate = DateUtils.dateOnly(DateTime.now());

  String? selectedTime;

  final List<String> timeSlots = [
    '08:00 AM - 09:00 AM',
    '09:00 AM - 10:00 AM',
    '10:00 AM - 11:00 AM',
    '11:00 AM - 12:00 PM',
    '12:00 PM - 01:00 PM',
    '01:00 PM - 02:00 PM',
    '02:00 PM - 03:00 PM',
    '03:00 PM - 04:00 PM',
  ];

  String get formattedDate {
    return '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}';
  }

  // Convert a time such as "02:00 PM" into a DateTime
  // using the currently selected reservation date.
  DateTime _parseSlotTime(String time, DateTime date) {
    final parts = time.trim().split(' ');

    if (parts.length != 2) {
      throw FormatException('Invalid parking time: $time');
    }

    final hourMinute = parts[0].split(':');

    if (hourMinute.length != 2) {
      throw FormatException('Invalid parking time: $time');
    }

    int hour = int.parse(hourMinute[0]);
    final int minute = int.parse(hourMinute[1]);
    final String period = parts[1].toUpperCase();

    if (period == 'PM' && hour != 12) {
      hour += 12;
    } else if (period == 'AM' && hour == 12) {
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

  DateTime _getSlotStart(String slot) {
    final time = slot.split(' - ').first.trim();
    return _parseSlotTime(time, selectedDate);
  }

  bool _isSlotExpired(String slot) {
    final now = DateTime.now();
    final slotStart = _getSlotStart(slot);

    return !slotStart.isAfter(now);
  }

  

  Future<void> _selectDate() async {
    final today = DateUtils.dateOnly(DateTime.now());

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate.isBefore(today) ? today : selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
    );

    if (!mounted || picked == null) return;

    setState(() {
      selectedDate = DateUtils.dateOnly(picked);
      selectedTime = null;
    });
  }

  Future<void> _continueBooking() async {
    if (selectedTime == null) return;

    // Revalidate immediately before continuing.
    if (_isSlotExpired(selectedTime!)) {
      setState(() {
        selectedTime = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This parking time has passed. Select another time.',
          ),
        ),
      );

      return;
    }

    if (!AuthService.isLoggedIn.value) {
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => const AuthEntryScreen(),
        ),
      );

      if (!mounted) return;

      if (result != true || !AuthService.isLoggedIn.value) {
        return;
      }
    }

    if (!mounted) return;

    // Check again because authentication may have taken time.
    if (_isSlotExpired(selectedTime!)) {
      setState(() {
        selectedTime = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This parking time has passed. Select another time.',
          ),
        ),
      );

      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ParkingReservationScreen(
          location: widget.location,
          selectedDate: selectedDate,
          selectedTime: selectedTime!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final location = widget.location;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.primaryGreen,
        elevation: 0,
        title: Text(
          l10n.parkingDetails,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLocationCard(location, l10n),

              const SizedBox(height: 30),

              _buildSectionTitle(l10n.selectDate),

              const SizedBox(height: 14),

              _buildDateSelector(),

              const SizedBox(height: 30),

              _buildSectionTitle(l10n.availableTimeSlots),

              const SizedBox(height: 14),

              _buildTimeSlots(),

              const SizedBox(height: 30),

              _buildSectionTitle(l10n.parkingSummary),

              const SizedBox(height: 14),

              _buildSummary(location, l10n),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: selectedTime == null
                      ? null
                      : _continueBooking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade400,
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: Text(
                    l10n.continueButton,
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

  Widget _buildLocationCard(
    Map<String, dynamic> location,
    AppLocalizations l10n,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 110,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFEAE3D2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.local_parking,
              size: 55,
              color: AppTheme.primaryGreen,
            ),
          ),

          const SizedBox(height: 20),

          Text(
            location['name']?.toString() ?? '',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: AppTheme.labelSecondary,
                size: 19,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  location['distance']?.toString() ?? '',
                  style: const TextStyle(
                    color: AppTheme.labelSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            location['price']?.toString() ?? '',
            style: const TextStyle(
              color: AppTheme.primaryGreen,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            '${l10n.statusLabel}: ${location['status'] ?? ''}',
            style: const TextStyle(
              color: AppTheme.labelSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppTheme.primaryGreen,
      ),
    );
  }

  Widget _buildDateSelector() {
    return InkWell(
      onTap: _selectDate,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              color: AppTheme.primaryGreen,
              size: 25,
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Text(
                formattedDate,
                style: const TextStyle(
                  color: AppTheme.textDark,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const Icon(
              Icons.keyboard_arrow_down,
              color: AppTheme.labelSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSlots() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: timeSlots.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.5,
      ),
      itemBuilder: (context, index) {
        final slot = timeSlots[index];
        final isSelected = selectedTime == slot;
        final isExpired = _isSlotExpired(slot);

        return GestureDetector(
          onTap: isExpired
              ? null
              : () {
                  setState(() {
                    selectedTime = slot;
                  });
                },
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isExpired
                  ? Colors.grey.shade200
                  : isSelected
                      ? AppTheme.primaryGreen
                      : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected
                    ? AppTheme.primaryGreen
                    : AppTheme.border,
              ),
            ),
            child: Text(
              slot,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isExpired
                    ? Colors.grey.shade500
                    : isSelected
                        ? Colors.white
                        : AppTheme.textDark,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummary(
    Map<String, dynamic> location,
    AppLocalizations l10n,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          _summaryRow(
            l10n.parkingLocationLabel,
            location['name']?.toString() ?? '',
          ),

          const SizedBox(height: 14),

          _summaryRow(
            l10n.dateLabel,
            formattedDate,
          ),

          const SizedBox(height: 14),

          _summaryRow(
            l10n.timeLabel,
            selectedTime ?? l10n.notSelected,
          ),

          const SizedBox(height: 14),

          _summaryRow(
            l10n.priceLabel,
            location['price']?.toString() ?? '',
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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

        const SizedBox(width: 12),

        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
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