import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../features/hotels/hotel_room_selection.dart';
import '../localization/app_language.dart';

class HotelApiService {
  static const String _baseUrl = 'http://10.0.2.2:8000/api';
  static const Duration _timeout = Duration(seconds: 20);

  static const FlutterSecureStorage _storage =
      FlutterSecureStorage();

  static const String _tokenKey = 'auth_token';

  static Map<String, String> get _headers {
    final languageCode =
        AppLanguage.locale.value.languageCode.toLowerCase();

    final language =
        ['en', 'ar'].contains(languageCode) ? languageCode : 'en';

    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Accept-Language': language,
    };
  }

  static Future<Map<String, String>>
      _authenticatedHeaders() async {
    final token = await _storage.read(key: _tokenKey);

    if (token == null || token.isEmpty) {
      throw Exception(
        'Your session has expired. Please log in again.',
      );
    }

    return {
      ..._headers,
      'Authorization': 'Bearer $token',
    };
  }

  // ============================================================
  // HOTELS
  // ============================================================

  static Future<List<Map<String, dynamic>>> fetchHotels({
    Map<String, dynamic> filters = const {},
  }) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/User/hotels/All'),
          headers: _headers,
          body: jsonEncode(filters),
        )
        .timeout(_timeout);

    final data = _handleResponse(response);

    return _extractList(data, ['hotels']);
  }

  static Future<Map<String, dynamic>> fetchHotel(
    int hotelId,
  ) async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/User/hotels/$hotelId'),
          headers: _headers,
        )
        .timeout(_timeout);

    final data = _handleResponse(response);
    final hotel = data['hotel'];

    if (hotel is Map) {
      return Map<String, dynamic>.from(hotel);
    }

    throw Exception('Hotel information was not found.');
  }

  static Future<List<Map<String, dynamic>>> fetchRoomTypes(
    int hotelId,
  ) async {
    final response = await http
        .get(
          Uri.parse(
            '$_baseUrl/User/hotels/RoomTypes/All/$hotelId',
          ),
          headers: _headers,
        )
        .timeout(_timeout);

    final data = _handleResponse(response);

    return _extractList(
      data,
      ['Room Types', 'room_types'],
    );
  }

  static Future<Map<String, dynamic>> createHotelBooking({
    required int hotelId,
    required DateTime checkInDate,
    required DateTime checkOutDate,
    required List<HotelRoomSelection> selectedRooms,
    String currency = 'USD',
  }) async {
    if (selectedRooms.isEmpty) {
      throw Exception('Select at least one room.');
    }

    final groupedRooms = <int, int>{};

    for (final room in selectedRooms) {
      if (room.roomTypeId <= 0) {
        throw Exception('Invalid room type ID.');
      }

      groupedRooms.update(
        room.roomTypeId,
        (quantity) => quantity + 1,
        ifAbsent: () => 1,
      );
    }

    final rooms = groupedRooms.entries.map((entry) {
      return {
        'room_type_id': entry.key,
        'quantity': entry.value,
      };
    }).toList();

    final response = await http
        .post(
          Uri.parse(
            '$_baseUrl/User/Bookings/Hotel/Book_Create',
          ),
          headers: await _authenticatedHeaders(),
          body: jsonEncode({
            'hotel_id': hotelId,
            'start_datetime': checkInDate.toIso8601String(),
            'end_datetime': checkOutDate.toIso8601String(),
            'rooms': rooms,
            'currency': currency,
          }),
        )
        .timeout(_timeout);

    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> createPaymentIntent({
    required int bookingId,
  }) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/User/Payments/Pay_Create'),
          headers: await _authenticatedHeaders(),
          body: jsonEncode({
            'booking_id': bookingId,
          }),
        )
        .timeout(_timeout);

    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> verifyPayment({
    required int paymentId,
  }) async {
    final response = await http
        .post(
          Uri.parse(
            '$_baseUrl/User/Payments/Verify/$paymentId',
          ),
          headers: await _authenticatedHeaders(),
        )
        .timeout(_timeout);

    return _handleResponse(response);
  }

  static Future<List<Map<String, dynamic>>>
      fetchMyHotelBookings() async {
    final response = await http
        .get(
          Uri.parse(
            '$_baseUrl/User/Bookings/Hotel/My_Bookings',
          ),
          headers: await _authenticatedHeaders(),
        )
        .timeout(_timeout);

    final data = _handleResponse(response);

    return _extractList(
      data,
      ['Hotel Bookings', 'hotel_bookings'],
    );
  }

  // ============================================================
  // RESTAURANTS
  // ============================================================

  static Future<List<Map<String, dynamic>>> fetchRestaurants({
    Map<String, dynamic> filters = const {},
  }) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/User/restaurants/All'),
          headers: _headers,
          body: jsonEncode(filters),
        )
        .timeout(_timeout);

    final data = _handleResponse(response);

    return _extractList(data, ['restaurants']);
  }

  static Future<Map<String, dynamic>> fetchRestaurant(
    int restaurantId,
  ) async {
    final response = await http
        .get(
          Uri.parse(
            '$_baseUrl/User/restaurants/$restaurantId',
          ),
          headers: _headers,
        )
        .timeout(_timeout);

    final data = _handleResponse(response);
    final restaurant = data['restaurant'];

    if (restaurant is Map) {
      return Map<String, dynamic>.from(restaurant);
    }

    throw Exception('Restaurant information was not found.');
  }

  static Future<Map<String, dynamic>>
      createRestaurantBooking({
    required int restaurantId,
    required DateTime startDateTime,
    required DateTime endDateTime,
    required int numberOfPeople,
    String currency = 'USD',
  }) async {
    if (restaurantId <= 0) {
      throw Exception('Invalid restaurant ID.');
    }

    if (numberOfPeople < 1 || numberOfPeople > 50) {
      throw Exception(
        'Number of people must be between 1 and 50.',
      );
    }

    if (!endDateTime.isAfter(startDateTime)) {
      throw Exception(
        'Reservation end time must be after start time.',
      );
    }

    final response = await http
        .post(
          Uri.parse(
            '$_baseUrl/User/Bookings/Restaurant/Book_Create',
          ),
          headers: await _authenticatedHeaders(),
          body: jsonEncode({
            'restaurant_id': restaurantId,
            'start_datetime':
                startDateTime.toIso8601String(),
            'end_datetime':
                endDateTime.toIso8601String(),
            'number_of_people': numberOfPeople,
            'currency': currency,
          }),
        )
        .timeout(_timeout);

    return _handleResponse(response);
  }

  static Future<List<Map<String, dynamic>>>
      fetchMyRestaurantBookings() async {
    final response = await http
        .get(
          Uri.parse(
            '$_baseUrl/User/Bookings/Restaurant/My_Bookings',
          ),
          headers: await _authenticatedHeaders(),
        )
        .timeout(_timeout);

    final data = _handleResponse(response);

    return _extractList(
      data,
      ['Restaurant Bookings', 'restaurant_bookings'],
    );
  }

  static Future<Map<String, dynamic>>
      cancelRestaurantBooking(int bookingId) async {
    if (bookingId <= 0) {
      throw Exception('Invalid booking ID.');
    }

    final response = await http
        .post(
          Uri.parse(
            '$_baseUrl/User/Bookings/Restaurant/Cancel/$bookingId',
          ),
          headers: await _authenticatedHeaders(),
        )
        .timeout(_timeout);

    return _handleResponse(response);
  }

  // ============================================================
  // RESPONSE HANDLING
  // ============================================================

  static Map<String, dynamic> _handleResponse(
    http.Response response,
  ) {
    dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception(
        'Invalid server response. Status: ${response.statusCode}',
      );
    }

    if (response.statusCode != 200 &&
        response.statusCode != 201) {
      String message =
          'Request failed (${response.statusCode}).';

      if (decoded is Map) {
        message =
            decoded['message']?.toString() ?? message;

        final errors = decoded['errors'];

        if (errors is Map && errors.isNotEmpty) {
          final firstError = errors.values.first;

          if (firstError is List && firstError.isNotEmpty) {
            message = firstError.first.toString();
          }
        }
      }

      throw Exception(message);
    }

    if (decoded is! Map) {
      throw Exception(
        'Unexpected server response format.',
      );
    }

    final root = Map<String, dynamic>.from(decoded);
    final data = root['data'];

    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    return root;
  }

  static List<Map<String, dynamic>> _extractList(
    Map<String, dynamic> data,
    List<String> possibleKeys,
  ) {
    for (final key in possibleKeys) {
      final value = data[key];

      if (value is List) {
        return value
            .whereType<Map>()
            .map(
              (item) => Map<String, dynamic>.from(item),
            )
            .toList();
      }
    }

    throw Exception(
      'Requested data was not found in the response.',
    );
  }
}