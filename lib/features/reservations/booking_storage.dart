import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../hotels/hotel_room_selection.dart';

class BookingStorage {
  static const String _storageKey = 'parking_bookings';

  // Save parking, hotel, and restaurant bookings.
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
    required List<HotelRoomSelection> selectedRooms,
    required DateTime checkInDate,
    required DateTime checkOutDate,
    required int guestCount,
    required double totalPrice,
  }) async {
    if (selectedRooms.isEmpty) {
      throw Exception('At least one room must be selected.');
    }

    final bookingReference =
        'HOTEL-${DateTime.now().microsecondsSinceEpoch}';

    final transactionId =
        'DEMO-TXN-${DateTime.now().microsecondsSinceEpoch}';

    final numberOfNights =
        checkOutDate.difference(checkInDate).inDays;

    final totalNightlyPrice = selectedRooms.fold<double>(
      0,
      (total, room) => total + room.nightlyPrice,
    );

    final booking = <String, dynamic>{
      'bookingType': 'HOTEL',
      'bookingReference': bookingReference,
      'hotelName': hotelName,

      // Individual room selections.
      'selectedRooms': selectedRooms
          .map((room) => room.toMap())
          .toList(),

      // Summary fields.
      'roomType': selectedRooms
          .map((room) => room.roomType)
          .join(', '),
      'checkInDate': checkInDate.toIso8601String(),
      'checkOutDate': checkOutDate.toIso8601String(),
      'guestCount': guestCount,
      'roomCount': selectedRooms.length,
      'numberOfNights': numberOfNights,
      'nightlyPrice': totalNightlyPrice,
      'totalPrice': totalPrice,
      'currency': 'USD',
      'status': 'Confirmed',
      'paymentStatus': 'Paid',
      'paymentMethod': 'Credit/Debit Card',
      'transactionId': transactionId,
      'isDemoPayment': true,
      'createdAt': DateTime.now().toIso8601String(),
    };

    await saveBooking(booking);

    return bookingReference;
  }

  // Save a restaurant table reservation.
  static Future<String> saveRestaurantBooking({
    required String restaurantName,
    required int numberOfPeople,
    required DateTime startDateTime,
    required DateTime endDateTime,
  }) async {
    final bookingReference =
        'REST-${DateTime.now().microsecondsSinceEpoch}';

    final booking = <String, dynamic>{
      'bookingType': 'RESTAURANT',
      'bookingReference': bookingReference,
      'restaurantName': restaurantName,
      'numberOfPeople': numberOfPeople,
      'startDateTime': startDateTime.toIso8601String(),
      'endDateTime': endDateTime.toIso8601String(),
      'totalPrice': 0.0,
      'currency': 'USD',
      'status': 'Confirmed',
      'paymentStatus': 'Not Required',
      'createdAt': DateTime.now().toIso8601String(),
    };

    await saveBooking(booking);

    return bookingReference;
  }

  // Retrieve all parking, hotel, and restaurant bookings.
  static Future<List<Map<String, dynamic>>> getBookings() async {
    final prefs = await SharedPreferences.getInstance();
    final storedData = prefs.getString(_storageKey);

    if (storedData == null) return [];

    final decodedData = jsonDecode(storedData) as List;

    return decodedData
        .map((booking) => Map<String, dynamic>.from(booking))
        .toList();
  }

  // Update an existing booking.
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