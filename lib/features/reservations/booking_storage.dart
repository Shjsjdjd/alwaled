import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class BookingStorage {
  static const String _storageKey = 'parking_bookings';

  // Existing parking booking storage.
  static Future<void> saveBooking(
    Map<String, dynamic> booking,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final bookings = await getBookings();

    bookings.add(booking);

    await prefs.setString(_storageKey, jsonEncode(bookings));
  }

  // New hotel booking request storage.
  static Future<String> saveHotelBooking({
    required String hotelName,
    required String roomType,
    required DateTime checkInDate,
    required DateTime checkOutDate,
    required int guestCount,
    required int roomCount,
  }) async {
    final bookingReference =
        'HOTEL-${DateTime.now().microsecondsSinceEpoch}';

    final booking = <String, dynamic>{
      'bookingType': 'HOTEL',
      'bookingReference': bookingReference,
      'hotelName': hotelName,
      'roomType': roomType,
      'checkInDate': checkInDate.toIso8601String(),
      'checkOutDate': checkOutDate.toIso8601String(),
      'guestCount': guestCount,
      'roomCount': roomCount,
      'status': 'Pending External Confirmation',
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