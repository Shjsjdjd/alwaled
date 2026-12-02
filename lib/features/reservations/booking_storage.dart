  import 'dart:convert';

  import 'package:shared_preferences/shared_preferences.dart';

  class BookingStorage {
    static const String _storageKey = 'parking_bookings';

    // Save parking and hotel bookings.
    static Future<void> saveBooking(
      Map<String, dynamic> booking,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      final bookings = await getBookings();

      bookings.add(booking);

      await prefs.setString(_storageKey, jsonEncode(bookings));
    }

    // Save a hotel booking after successful demo payment.
    static Future<String> saveHotelBooking({
      required String hotelName,
      required String roomType,
      required DateTime checkInDate,
      required DateTime checkOutDate,
      required int guestCount,
      required int roomCount,
      required double nightlyPrice,
      required double totalPrice,
    }) async {
      final bookingReference =
          'HOTEL-${DateTime.now().microsecondsSinceEpoch}';

      final transactionId =
          'DEMO-TXN-${DateTime.now().microsecondsSinceEpoch}';

      final numberOfNights =
          checkOutDate.difference(checkInDate).inDays;

      final booking = <String, dynamic>{
        'bookingType': 'HOTEL',
        'bookingReference': bookingReference,

        // Hotel booking information.
        'hotelName': hotelName,
        'roomType': roomType,
        'checkInDate': checkInDate.toIso8601String(),
        'checkOutDate': checkOutDate.toIso8601String(),
        'guestCount': guestCount,
        'roomCount': roomCount,
        'numberOfNights': numberOfNights,
        'nightlyPrice': nightlyPrice,

        // Booking amount.
        'totalPrice': totalPrice,
        'currency': 'USD',

        // Booking and payment statuses are separate.
        'status': 'Confirmed',
        'paymentStatus': 'Paid',
        'paymentMethod': 'Credit/Debit Card',
        'transactionId': transactionId,

        // Demo payment information.
        'isDemoPayment': true,

        'createdAt': DateTime.now().toIso8601String(),
      };

      await saveBooking(booking);

      return bookingReference;
    }

    // Retrieve all parking and hotel bookings.
    static Future<List<Map<String, dynamic>>> getBookings() async {
      final prefs = await SharedPreferences.getInstance();
      final storedData = prefs.getString(_storageKey);

      if (storedData == null) return [];

      final decodedData = jsonDecode(storedData) as List;

      return decodedData
          .map((booking) => Map<String, dynamic>.from(booking))
          .toList();
    }

    // Update either a parking or hotel booking.
    static Future<void> updateBooking(
      String bookingReference,
      Map<String, dynamic> updates,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      final bookings = await getBookings();

      final index = bookings.indexWhere(
        (booking) =>
            booking['bookingReference'] == bookingReference,
      );

      if (index == -1) {
        throw Exception('Booking not found.');
      }

      bookings[index] = {
        ...bookings[index],
        ...updates,
      };

      await prefs.setString(_storageKey, jsonEncode(bookings));
    }
  }