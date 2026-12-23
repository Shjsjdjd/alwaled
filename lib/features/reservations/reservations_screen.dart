  import 'package:flutter/material.dart';

  import '../../core/services/hotel_api_service.dart';
  import '../../core/services/parking_api_service.dart';
import '../../core/services/place_api_service.dart';
  import '../../core/theme/app_theme.dart';
  import '../../core/widgets/main_header.dart';
  import '../../l10n/app_localizations.dart';
  import 'booking_storage.dart';

  class ReservationsScreen extends StatefulWidget {
    final VoidCallback onProfileTap;
    final int refreshTrigger;

    const ReservationsScreen({
      super.key,
      required this.onProfileTap,
      this.refreshTrigger = 0,
    });

    @override
    State<ReservationsScreen> createState() => _ReservationsScreenState();
  }

  class _ReservationsScreenState extends State<ReservationsScreen> {
    Future<List<Map<String, dynamic>>>? _bookingsFuture;

    bool get _isArabic =>
        Localizations.localeOf(context).languageCode == 'ar';

    double _toDouble(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0.0;
    }

    int _toInt(dynamic value, {int fallback = 0}) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? fallback;
    }

    @override
    void initState() {
      super.initState();
      _loadBookings();
    }

    @override
    void didUpdateWidget(covariant ReservationsScreen oldWidget) {
      super.didUpdateWidget(oldWidget);

      if (oldWidget.refreshTrigger != widget.refreshTrigger) {
        _loadBookings();
      }
    }

    void _loadBookings() {
      _bookingsFuture = _fetchAllBookings();
    }

    Future<List<Map<String, dynamic>>> _fetchAllBookings() async {
      final localBookings = await BookingStorage.getBookings();

      final formattedHotelBookings = <Map<String, dynamic>>[];
      final formattedRestaurantBookings = <Map<String, dynamic>>[];
      final formattedParkingBookings = <Map<String, dynamic>>[];
      final formattedPlaceBookings = <Map<String, dynamic>>[];

      debugPrint('========== RESERVATIONS DEBUG ==========');
      debugPrint('Local bookings: ${localBookings.length}');

      // HOTEL BOOKINGS
      try {
        final hotelBookings =
            await HotelApiService.fetchMyHotelBookings();

        debugPrint('Hotel bookings received: ${hotelBookings.length}');

        for (final booking in hotelBookings) {
          try {
            formattedHotelBookings.add(
              _formatHotelBooking(booking),
            );
          } catch (error, stackTrace) {
            debugPrint('HOTEL FORMATTING ERROR: $error');
            debugPrint('$stackTrace');
          }
        }
      } catch (error, stackTrace) {
        debugPrint('HOTEL REQUEST FAILED: $error');
        debugPrint('$stackTrace');
      }

      // RESTAURANT BOOKINGS
      try {
        final restaurantBookings =
            await HotelApiService.fetchMyRestaurantBookings();

        debugPrint(
          'Restaurant bookings received: ${restaurantBookings.length}',
        );

        for (final booking in restaurantBookings) {
          try {
            formattedRestaurantBookings.add(
              _formatRestaurantBooking(booking),
            );
          } catch (error, stackTrace) {
            debugPrint('RESTAURANT FORMATTING ERROR: $error');
            debugPrint('$stackTrace');
          }
        }
      } catch (error, stackTrace) {
        debugPrint('RESTAURANT REQUEST FAILED: $error');
        debugPrint('$stackTrace');
      }

      // PLACE BOOKINGS
      try {
        final placeBookings =
            await PlaceApiService.fetchMyPlaceBookings();

        debugPrint(
          'Place bookings received: ${placeBookings.length}',
        );

        for (final booking in placeBookings) {
          try {
            formattedPlaceBookings.add(
              _formatPlaceBooking(booking),
            );
          } catch (error, stackTrace) {
            debugPrint('PLACE FORMATTING ERROR: $error');
            debugPrint('$stackTrace');
          }
        }
      } catch (error, stackTrace) {
        debugPrint('PLACE REQUEST FAILED: $error');
        debugPrint('$stackTrace');
      }

      // PARKING BOOKINGS
      try {
        final parkingBookings =
            await ParkingApiService.fetchMyParkingBookings();

        debugPrint(
          'Parking bookings received: ${parkingBookings.length}',
        );

        debugPrint('Raw parking bookings: $parkingBookings');

        for (final booking in parkingBookings) {
          try {
            formattedParkingBookings.add(
              _formatParkingBooking(booking),
            );
          } catch (error, stackTrace) {
            debugPrint('PARKING FORMATTING ERROR: $error');
            debugPrint('$stackTrace');
          }
        }
      } catch (error, stackTrace) {
        debugPrint('PARKING REQUEST FAILED: $error');
        debugPrint('$stackTrace');
      }

      final allBookings = [
        ...localBookings,
        ...formattedHotelBookings.reversed,
        ...formattedRestaurantBookings.reversed,
        ...formattedPlaceBookings.reversed,
        ...formattedParkingBookings.reversed,
      ];

      debugPrint('Total reservations: ${allBookings.length}');
      debugPrint('Hotel reservations: ${formattedHotelBookings.length}');
      debugPrint(
        'Restaurant reservations: ${formattedRestaurantBookings.length}',
      );
      debugPrint('Parking reservations: ${formattedParkingBookings.length}');
      debugPrint('========================================');

      return allBookings;
    }

    // ============================================================
    // HOTEL FORMATTING
    // ============================================================

    Map<String, dynamic> _formatHotelBooking(
      Map<String, dynamic> booking,
    ) {
      final rawRooms = booking['rooms'];
      final selectedRooms = <Map<String, dynamic>>[];

      if (rawRooms is List) {
        for (final item in rawRooms) {
          if (item is! Map) continue;

          final room = Map<String, dynamic>.from(item);
          final quantity = _toInt(room['quantity'], fallback: 1);

          for (int i = 0; i < quantity; i++) {
            selectedRooms.add({
              'roomType': room['room_type']?.toString() ?? '-',
              'nightlyPrice': _toDouble(room['price_per_night']),
            });
          }
        }
      }

      final payment = booking['payment'] is Map
          ? Map<String, dynamic>.from(booking['payment'])
          : <String, dynamic>{};

      final rawStatus =
          booking['status']?.toString().toLowerCase() ?? '';

      final rawPaymentStatus =
          (payment['status'] ?? booking['payment_status'])
              ?.toString()
              .toLowerCase();

      final displayStatus = switch (rawStatus) {
        'cancelled' || 'canceled' => 'Cancelled',
        'pending' => 'Pending',
        'confirmed' => 'Confirmed',
        'completed' => 'Completed',
        'rejected' => 'Rejected',
        _ => 'Unknown',
      };

      String displayPaymentStatus;

      switch (rawPaymentStatus) {
        case 'success':
        case 'succeeded':
        case 'paid':
          displayPaymentStatus = 'Paid';
          break;
        case 'pending':
          displayPaymentStatus = 'Pending';
          break;
        case 'failed':
          displayPaymentStatus = 'Failed';
          break;
        case 'refunded':
          displayPaymentStatus = 'Refunded';
          break;
        default:
          displayPaymentStatus = 'Unknown';
      }

      final roomCount = booking['room_count'] != null
          ? _toInt(booking['room_count'])
          : selectedRooms.length;

      return {
        'bookingType': 'HOTEL',
        'bookingReference':
            booking['booking_reference']?.toString() ??
                'HOTEL-${booking['id'] ?? '-'}',
        'hotelName': booking['hotel']?.toString() ?? '-',
        'selectedRooms': selectedRooms,
        'roomType': selectedRooms
            .map((room) => room['roomType'])
            .join(', '),
        'checkInDate': booking['check_in']?.toString() ?? '',
        'checkOutDate': booking['check_out']?.toString() ?? '',
        'roomCount': roomCount,
        'guestCount': booking['guest_count']?.toString() ?? '-',
        'totalPrice': _toDouble(booking['total_price']),
        'currency': booking['currency']?.toString() ?? 'USD',
        'status': displayStatus,
        'paymentStatus': displayPaymentStatus,
        'paymentMethod':
            payment['payment_method']?.toString() ??
                booking['payment_method']?.toString() ??
                '-',
        'transactionId':
            payment['transaction_id']?.toString() ??
                booking['transaction_id']?.toString(),
        'createdAt': booking['created_at']?.toString() ?? '',
      };
    }

    // ============================================================
    // RESTAURANT FORMATTING
    // ============================================================

    Map<String, dynamic> _formatRestaurantBooking(
      Map<String, dynamic> booking,
    ) {
      final rawStatus =
          booking['status']?.toString().toLowerCase().trim() ?? '';

      final displayStatus = switch (rawStatus) {
        'cancelled' || 'canceled' => 'Cancelled',
        'pending' => 'Pending',
        'confirmed' => 'Confirmed',
        'completed' => 'Completed',
        'rejected' => 'Rejected',
        _ => 'Unknown',
      };

      final id = _toInt(booking['id']);

      return {
        'bookingType': 'RESTAURANT',
        'backendBookingId': id,
        'bookingReference': 'RESTAURANT-$id',
        'restaurantName': booking['restaurant']?.toString() ?? '-',
        'startDateTime': booking['start_datetime']?.toString() ?? '',
        'endDateTime': booking['end_datetime']?.toString() ?? '',
        'numberOfPeople':
            booking['number_of_people']?.toString() ?? '-',
        'status': displayStatus,
        'paymentStatus': 'Not Required',
        'totalPrice': _toDouble(booking['total_price']),
        'currency': booking['currency']?.toString() ?? 'USD',
      };
    }

    // ============================================================
    // PLACE FORMATTING
    // ============================================================

    Map<String, dynamic> _formatPlaceBooking(
      Map<String, dynamic> booking,
    ) {
      final id = _toInt(booking['id']);

      if (id <= 0) {
        throw Exception('Invalid place booking ID.');
      }

      final rawStatus =
          booking['status']?.toString().toLowerCase().trim() ?? '';

      final displayStatus = switch (rawStatus) {
        'cancelled' || 'canceled' => 'Cancelled',
        'pending' => 'Pending',
        'confirmed' => 'Confirmed',
        'completed' => 'Completed',
        'rejected' => 'Rejected',
        _ => 'Unknown',
      };

      final payment = booking['payment'] is Map
          ? Map<String, dynamic>.from(booking['payment'])
          : <String, dynamic>{};

      final rawPaymentStatus =
          (payment['status'] ?? booking['payment_status'])
              ?.toString()
              .toLowerCase()
              .trim() ?? '';

      final displayPaymentStatus = switch (rawPaymentStatus) {
        'success' || 'succeeded' || 'paid' => 'Paid',
        'pending' => 'Pending',
        'failed' => 'Failed',
        'refunded' => 'Refunded',
        _ => 'Unknown',
      };

      return {
        'bookingType': 'PLACE',
        'backendBookingId': id,
        'bookingReference':
            booking['booking_reference']?.toString() ?? 'PLACE-$id',
        'placeName': booking['place']?.toString() ?? '-',
        'startDateTime': booking['start_datetime']?.toString() ?? '',
        'endDateTime': booking['end_datetime']?.toString() ?? '',
        'numberOfPeople':
            booking['number_of_people']?.toString() ?? '-',
        'status': displayStatus,
        'paymentStatus': displayPaymentStatus,
        'totalPrice': _toDouble(booking['total_price']),
        'currency': booking['currency']?.toString() ?? 'USD',
      };
    }

    // ============================================================
    // PARKING FORMATTING
    // ============================================================

    Map<String, dynamic> _formatParkingBooking(
      Map<String, dynamic> booking,
    ) {
      final id = _toInt(booking['id']);

      if (id <= 0) {
        throw Exception('Invalid parking booking ID.');
      }

      final rawStatus =
          booking['status']?.toString().toLowerCase().trim() ?? '';

      final displayStatus = switch (rawStatus) {
        'cancelled' || 'canceled' => 'Cancelled',
        'pending' => 'Pending',
        'confirmed' => 'Confirmed',
        'completed' => 'Completed',
        'rejected' => 'Rejected',
        _ => 'Unknown',
      };

      return {
        'bookingType': 'PARKING',
        'backendBookingId': id,
        'bookingReference': 'PARKING-$id',
        'location': booking['parking']?.toString() ?? '-',
        'vehiclePlate': booking['vehicle_plate']?.toString() ?? '-',
        'startDateTime': booking['start_datetime']?.toString() ?? '',
        'endDateTime': booking['end_datetime']?.toString() ?? '',
        'totalPrice': _toDouble(booking['total_price']),
        'currency': booking['currency']?.toString() ?? 'USD',
        'status': displayStatus,

        // The current ParkingBookingResource does not return payment
        // details. Do not assume a payment status or method here.
        'paymentStatus': 'Unknown',
        'paymentMethod': '-',
      };
    }

    // ============================================================
    // REFRESH
    // ============================================================

    Future<void> _refreshBookings() async {
      setState(_loadBookings);
      await _bookingsFuture;
    }

    // ============================================================
    // DATE AND TIME FORMATTING
    // ============================================================

    String _formatDate(String date) {
      final parsedDate = DateTime.tryParse(date);

      if (parsedDate == null) {
        return date.isEmpty ? '-' : date;
      }

      return '${parsedDate.day}/${parsedDate.month}/${parsedDate.year}';
    }

    String _formatTime(String dateTime) {
      final parsedDate = DateTime.tryParse(dateTime);

      if (parsedDate == null) return '-';

      final hour = parsedDate.hour;
      final minute = parsedDate.minute;

      final period = hour >= 12
          ? (_isArabic ? 'م' : 'PM')
          : (_isArabic ? 'ص' : 'AM');

      final displayHour = hour % 12 == 0 ? 12 : hour % 12;
      final displayMinute = minute.toString().padLeft(2, '0');

      return '$displayHour:$displayMinute $period';
    }

    // ============================================================
    // LOCALIZATION HELPERS
    // ============================================================

    String _paymentStatusLabel(String status) {
      if (!_isArabic) return status;

      switch (status) {
        case 'Paid':
          return 'مدفوع';
        case 'Not Required':
          return 'غير مطلوب';
        case 'Pending':
          return 'قيد الانتظار';
        case 'Failed':
          return 'فشل الدفع';
        case 'Refunded':
          return 'تم استرداد المبلغ';
        case 'Unknown':
          return 'غير معروف';
        default:
          return status;
      }
    }

    String _paymentMethodLabel(String method) {
      if (!_isArabic) return method;

      if (method == 'Credit / Debit Card' || method == 'card') {
        return 'بطاقة ائتمان / خصم';
      }

      return method;
    }

    String _hotelStatusLabel(String status) {
      if (!_isArabic) return status;

      switch (status) {
        case 'Confirmed':
          return 'مؤكد';
        case 'Pending':
          return 'قيد الانتظار';
        case 'Cancelled':
          return 'ملغى';
        case 'Completed':
          return 'مكتمل';
        case 'Rejected':
          return 'مرفوض';
        default:
          return 'غير معروف';
      }
    }

    Color _hotelStatusColor(String status) {
      switch (status) {
        case 'Confirmed':
        case 'Completed':
          return AppTheme.primaryGreen;
        case 'Pending':
          return Colors.orange.shade900;
        case 'Cancelled':
        case 'Rejected':
          return Colors.red.shade800;
        default:
          return AppTheme.labelSecondary;
      }
    }

    // ============================================================
    // BOOKING TYPE CHECKS
    // ============================================================

    bool _isHotelBooking(Map<String, dynamic> booking) {
      return booking['bookingType']?.toString().toUpperCase() == 'HOTEL';
    }

    bool _isRestaurantBooking(Map<String, dynamic> booking) {
      return booking['bookingType']?.toString().toUpperCase() ==
          'RESTAURANT';
    }

    bool _isPlaceBooking(Map<String, dynamic> booking) {
      return booking['bookingType']?.toString().toUpperCase() ==
          'PLACE';
    }

    bool _isParkingBooking(Map<String, dynamic> booking) {
      return booking['bookingType']?.toString().toUpperCase() ==
          'PARKING';
    }

    // ============================================================
    // CANCELLATION ELIGIBILITY
    // ============================================================

    bool _canCancel(Map<String, dynamic> booking) {
      if (_isHotelBooking(booking)) return false;
      if (_isPlaceBooking(booking)) return false;

      if (_isRestaurantBooking(booking)) {
        final status = booking['status']?.toString();

        if (status != 'Pending' && status != 'Confirmed') {
          return false;
        }

        final dateString =
            booking['startDateTime']?.toString() ?? '';

        final date = DateTime.tryParse(dateString);

        if (date == null) return false;

        return date.isAfter(DateTime.now());
      }

      if (_isParkingBooking(booking)) {
        if (booking['status'] != 'Confirmed') return false;

        final dateString =
            booking['startDateTime']?.toString() ?? '';

        final date = DateTime.tryParse(dateString);

        if (date == null) return false;

        return date.isAfter(DateTime.now());
      }

      // Legacy locally stored parking bookings.
      if (booking['status'] != 'Confirmed') return false;

      final dateString = booking['date']?.toString() ?? '';
      final date = DateTime.tryParse(dateString);

      if (date == null) return false;

      final now = DateTime.now();

      return date.isAfter(
        DateTime(now.year, now.month, now.day),
      );
    }

    // ============================================================
    // CANCELLATION
    // ============================================================

    Future<void> _cancelBooking(
      Map<String, dynamic> booking,
    ) async {
            if (_isPlaceBooking(booking)) return;

final l10n = AppLocalizations.of(context)!;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.cancelReservationTitle),
          content: Text(l10n.cancelReservationMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.keepReservation),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.confirmCancellation),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      try {
        if (_isRestaurantBooking(booking)) {
          final bookingId = _toInt(booking['backendBookingId']);

          if (bookingId <= 0) {
            throw Exception('Invalid restaurant booking ID.');
          }

          await HotelApiService.cancelRestaurantBooking(bookingId);

          debugPrint(
            'Restaurant booking $bookingId cancelled successfully.',
          );
        } else if (_isParkingBooking(booking)) {
          final bookingId = _toInt(booking['backendBookingId']);

          if (bookingId <= 0) {
            throw Exception('Invalid parking booking ID.');
          }

          await ParkingApiService.cancelParkingBooking(bookingId);

          debugPrint(
            'Parking booking $bookingId cancellation requested.',
          );
        } else {
          // Legacy local parking bookings only.
          final updates = <String, dynamic>{
            'status': 'Cancelled',
            'cancelledAt': DateTime.now().toIso8601String(),
            'refundStatus': 'Refund Processed (Demo)',
          };

          await BookingStorage.updateBooking(
            booking['bookingReference'].toString(),
            updates,
          );
        }

        if (!mounted) return;

        await _refreshBookings();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.cancellationSuccess),
            backgroundColor: AppTheme.primaryGreen,
          ),
        );
      } catch (error, stackTrace) {
        debugPrint('RESERVATION CANCELLATION ERROR: $error');
        debugPrint('$stackTrace');

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.cancellationFailed),
            backgroundColor: Colors.red.shade800,
          ),
        );
      }
    }

    // ============================================================
    // SHARED DETAIL ROW
    // ============================================================

    Widget _detailRow(
      String label,
      String value, {
      Color? valueColor,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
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
              flex: 3,
              child: Text(
                value,
                textAlign: TextAlign.end,
                softWrap: true,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? AppTheme.textDark,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // ============================================================
    // HOTEL ROOM DETAILS
    // ============================================================

    Widget _buildHotelRoomDetails(Map<String, dynamic> booking) {
      final currency = booking['currency']?.toString() ?? 'USD';
      final rawRooms = booking['selectedRooms'];

      if (rawRooms is List && rawRooms.isNotEmpty) {
        final rooms = rawRooms
            .whereType<Map>()
            .map((room) => Map<String, dynamic>.from(room))
            .toList();

        if (rooms.isNotEmpty) {
          return Column(
            children: [
              for (int i = 0; i < rooms.length; i++) ...[
                _detailRow(
                  _isArabic ? 'الغرفة ${i + 1}' : 'Room ${i + 1}',
                  rooms[i]['roomType']?.toString() ?? '-',
                ),
                _detailRow(
                  _isArabic ? 'السعر لليلة' : 'Nightly Price',
                  '$currency ${_toDouble(rooms[i]['nightlyPrice']).toStringAsFixed(2)}',
                ),
              ],
            ],
          );
        }
      }

      return _detailRow(
        AppLocalizations.of(context)!.roomType,
        booking['roomType']?.toString() ?? '-',
      );
    }

    // ============================================================
    // HOTEL CARD
    // ============================================================

    Widget _buildHotelCard(
      Map<String, dynamic> booking,
      AppLocalizations l10n,
    ) {
      final status = booking['status']?.toString() ?? '';
      final rawPaymentStatus =
          booking['paymentStatus']?.toString() ?? 'Unknown';
      final paymentStatus = _paymentStatusLabel(rawPaymentStatus);
      final cancelled = status == 'Cancelled';
      final displayedHotelStatus = _hotelStatusLabel(status);
      final totalPrice = _toDouble(booking['totalPrice']);
      final currency = booking['currency']?.toString() ?? 'USD';

      return Card(
        color: AppTheme.white,
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.hotel,
                    color: AppTheme.primaryGreen,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      booking['hotelName']?.toString() ?? '-',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _detailRow(
                l10n.bookingReference,
                booking['bookingReference']?.toString() ?? '-',
              ),
              _buildHotelRoomDetails(booking),
              _detailRow(
                l10n.checkInDate,
                _formatDate(booking['checkInDate']?.toString() ?? ''),
              ),
              _detailRow(
                l10n.checkOutDate,
                _formatDate(booking['checkOutDate']?.toString() ?? ''),
              ),
              _detailRow(
                l10n.guestCount,
                booking['guestCount']?.toString() ?? '-',
              ),
              _detailRow(
                l10n.roomCount,
                booking['roomCount']?.toString() ?? '-',
              ),
              _detailRow(
                l10n.statusLabel,
                displayedHotelStatus,
                valueColor: _hotelStatusColor(status),
              ),
              _detailRow(
                _isArabic ? 'حالة الدفع' : 'Payment Status',
                paymentStatus,
                valueColor: rawPaymentStatus == 'Paid'
                    ? AppTheme.primaryGreen
                    : rawPaymentStatus == 'Failed'
                        ? Colors.red.shade800
                        : rawPaymentStatus == 'Refunded'
                            ? Colors.blue.shade800
                            : Colors.orange.shade900,
              ),
              _detailRow(
                l10n.paymentMethod,
                _paymentMethodLabel(
                  booking['paymentMethod']?.toString() ?? '-',
                ),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.totalLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.textDark,
                    ),
                  ),
                  Text(
                    '$currency ${totalPrice.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ],
              ),
              if (booking['transactionId'] != null) ...[
                const SizedBox(height: 12),
                _detailRow(
                  _isArabic ? 'رقم المعاملة' : 'Transaction ID',
                  booking['transactionId'].toString(),
                ),
              ],
              if (cancelled)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    l10n.reservationCancelledNotice,
                    style: TextStyle(
                      color: Colors.red.shade800,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // ============================================================
    // PARKING CARD
    // ============================================================

    Widget _buildParkingCard(
      Map<String, dynamic> booking,
      AppLocalizations l10n,
    ) {
      final isBackendBooking = _isParkingBooking(booking);

      final status = booking['status']?.toString() ?? 'Unknown';
      final cancelled = status == 'Cancelled';

      final displayStatus = _hotelStatusLabel(status);

      final currency = booking['currency']?.toString() ?? 'USD';

      final totalPrice = isBackendBooking
          ? _toDouble(booking['totalPrice'])
          : _toDouble(booking['price']);

      final location =
          booking['location']?.toString() ?? l10n.parkingLocation;

      final startDateTime =
          booking['startDateTime']?.toString() ?? '';

      final endDateTime =
          booking['endDateTime']?.toString() ?? '';

      final vehiclePlate =
          booking['vehiclePlate']?.toString() ?? '-';

      final paymentMethod =
          booking['paymentMethod']?.toString() ?? '-';

      final paymentStatus =
          booking['paymentStatus']?.toString() ?? 'Unknown';

      return Card(
        color: AppTheme.white,
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.local_parking,
                    color: AppTheme.primaryGreen,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      location,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _detailRow(
                l10n.bookingReference,
                booking['bookingReference']?.toString() ?? '-',
              ),

              if (isBackendBooking) ...[
                _detailRow(
                  _isArabic ? 'رقم لوحة المركبة' : 'Vehicle Registration',
                  vehiclePlate,
                ),
                _detailRow(
                  l10n.dateLabel,
                  _formatDate(startDateTime),
                ),
                _detailRow(
                  _isArabic ? 'وقت البداية' : 'Start Time',
                  _formatTime(startDateTime),
                ),
                _detailRow(
                  _isArabic ? 'وقت الانتهاء' : 'End Time',
                  _formatTime(endDateTime),
                ),
                _detailRow(
                  _isArabic ? 'حالة الدفع' : 'Payment Status',
                  _paymentStatusLabel(paymentStatus),
                ),
              ] else ...[
                _detailRow(
                  l10n.dateLabel,
                  _formatDate(booking['date']?.toString() ?? ''),
                ),
                _detailRow(
                  l10n.timeLabel,
                  booking['time']?.toString() ?? '-',
                ),
              ],

              _detailRow(
                l10n.paymentMethod,
                _paymentMethodLabel(paymentMethod),
              ),
              _detailRow(
                l10n.statusLabel,
                displayStatus,
                valueColor: _hotelStatusColor(status),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.totalLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.textDark,
                    ),
                  ),
                  Text(
                    '$currency ${totalPrice.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ],
              ),
              if (_canCancel(booking)) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _cancelBooking(booking),
                    icon: const Icon(
                      Icons.cancel_outlined,
                      color: Colors.red,
                    ),
                    label: Text(l10n.cancelReservation),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade800,
                      side: BorderSide(color: Colors.red.shade800),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
              if (cancelled)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    l10n.reservationCancelledNotice,
                    style: TextStyle(
                      color: Colors.red.shade800,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // ============================================================
    // RESTAURANT CARD
    // ============================================================

    Widget _buildRestaurantCard(
      Map<String, dynamic> booking,
      AppLocalizations l10n,
    ) {
      final status = booking['status']?.toString() ?? 'Unknown';
      final cancelled = status == 'Cancelled';

      final startDateTime =
          booking['startDateTime']?.toString() ?? '';

      final endDateTime =
          booking['endDateTime']?.toString() ?? '';

      final numberOfPeople =
          booking['numberOfPeople']?.toString() ?? '-';

      final rawPaymentStatus =
          booking['paymentStatus']?.toString() ?? 'Not Required';

      return Card(
        color: AppTheme.white,
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.restaurant,
                    color: AppTheme.primaryGreen,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      booking['restaurantName']?.toString() ?? '-',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _detailRow(
                l10n.bookingReference,
                booking['bookingReference']?.toString() ?? '-',
              ),
              _detailRow(
                _isArabic ? 'تاريخ الحجز' : 'Reservation Date',
                _formatDate(startDateTime),
              ),
              _detailRow(
                _isArabic ? 'وقت الحجز' : 'Reservation Time',
                _formatTime(startDateTime),
              ),
              _detailRow(
                _isArabic ? 'وقت الانتهاء' : 'End Time',
                _formatTime(endDateTime),
              ),
              _detailRow(
                _isArabic ? 'عدد الأشخاص' : 'Number of People',
                numberOfPeople,
              ),
              _detailRow(
                l10n.statusLabel,
                _hotelStatusLabel(status),
                valueColor: _hotelStatusColor(status),
              ),
              _detailRow(
                _isArabic ? 'حالة الدفع' : 'Payment Status',
                _paymentStatusLabel(rawPaymentStatus),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.totalLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.textDark,
                    ),
                  ),
                  Text(
                    _isArabic ? 'لا يتطلب الدفع' : 'No payment required',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ],
              ),
              if (_canCancel(booking)) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _cancelBooking(booking),
                    icon: const Icon(
                      Icons.cancel_outlined,
                      color: Colors.red,
                    ),
                    label: Text(l10n.cancelReservation),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade800,
                      side: BorderSide(color: Colors.red.shade800),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
              if (cancelled)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    l10n.reservationCancelledNotice,
                    style: TextStyle(
                      color: Colors.red.shade800,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    Widget _buildPlaceCard(
      Map<String, dynamic> booking,
      AppLocalizations l10n,
    ) {
      final status = booking['status']?.toString() ?? 'Unknown';
      final paymentStatus =
          booking['paymentStatus']?.toString() ?? 'Unknown';

      final startDateTime =
          booking['startDateTime']?.toString() ?? '';
      final endDateTime =
          booking['endDateTime']?.toString() ?? '';

      final currency = booking['currency']?.toString() ?? 'USD';
      final totalPrice = _toDouble(booking['totalPrice']);

      return Card(
        color: AppTheme.white,
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.place,
                    color: AppTheme.primaryGreen,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      booking['placeName']?.toString() ?? '-',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _detailRow(
                l10n.bookingReference,
                booking['bookingReference']?.toString() ?? '-',
              ),
              _detailRow(
                _isArabic ? 'تاريخ الزيارة' : 'Visit Date',
                _formatDate(startDateTime),
              ),
              _detailRow(
                _isArabic ? 'وقت البداية' : 'Start Time',
                _formatTime(startDateTime),
              ),
              _detailRow(
                _isArabic ? 'وقت النهاية' : 'End Time',
                _formatTime(endDateTime),
              ),
              _detailRow(
                _isArabic ? 'عدد الأشخاص' : 'Number of People',
                booking['numberOfPeople']?.toString() ?? '-',
              ),
              _detailRow(
                l10n.statusLabel,
                _hotelStatusLabel(status),
                valueColor: _hotelStatusColor(status),
              ),
              _detailRow(
                _isArabic ? 'حالة الدفع' : 'Payment Status',
                _paymentStatusLabel(paymentStatus),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.totalLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.textDark,
                    ),
                  ),
                  Text(
                    '$currency ${totalPrice.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    // ============================================================
    // RESERVATIONS CONTENT
    // ============================================================

    Widget _buildReservationsContent(AppLocalizations l10n) {
      return FutureBuilder<List<Map<String, dynamic>>>(
        future: _bookingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                l10n.unableToLoadReservations,
                style: const TextStyle(
                  color: AppTheme.labelSecondary,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }

          final bookings = snapshot.data ?? [];

          if (bookings.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refreshBookings,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 180),
                  const Icon(
                    Icons.event_busy,
                    size: 64,
                    color: AppTheme.labelSecondary,
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      l10n.noReservationsYet,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        l10n.reservationsWillAppearHere,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppTheme.labelSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshBookings,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: bookings.length,
              itemBuilder: (context, index) {
                final booking = bookings[bookings.length - 1 - index];

                if (_isHotelBooking(booking)) {
                  return _buildHotelCard(booking, l10n);
                }

                if (_isRestaurantBooking(booking)) {
                  return _buildRestaurantCard(booking, l10n);
                }

                if (_isPlaceBooking(booking)) {
                  return _buildPlaceCard(booking, l10n);
                }

                return _buildParkingCard(booking, l10n);
              },
            ),
          );
        },
      );
    }

    // ============================================================
    // SCREEN
    // ============================================================

    @override
    Widget build(BuildContext context) {
      final l10n = AppLocalizations.of(context)!;

      return Scaffold(
        backgroundColor: AppTheme.ivory,
        body: SafeArea(
          child: Column(
            children: [
              MainHeader(onProfileTap: widget.onProfileTap),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.myReservations,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _refreshBookings,
                      tooltip: _isArabic ? 'تحديث' : 'Refresh',
                      icon: const Icon(
                        Icons.refresh,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _buildReservationsContent(l10n),
              ),
            ],
          ),
        ),
      );
    }
  }