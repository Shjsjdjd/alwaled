import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../currency/app_currency.dart';
import '../localization/app_language.dart';

class PlaceApiService {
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

  static Future<Map<String, String>> _authenticatedHeaders() async {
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
  // PLACES
  // ============================================================

  static Future<List<Map<String, dynamic>>> fetchPlaces({
    Map<String, dynamic> filters = const {},
  }) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/User/places/All'),
          headers: _headers,
          body: jsonEncode(filters),
        )
        .timeout(_timeout);

    final data = _handleResponse(response);

    return _extractList(data, ['places']);
  }

  static Future<Map<String, dynamic>> fetchPlace(int placeId) async {
    if (placeId <= 0) {
      throw Exception('Invalid place ID.');
    }

    final response = await http
        .get(
          Uri.parse('$_baseUrl/User/places/$placeId'),
          headers: _headers,
        )
        .timeout(_timeout);

    final data = _handleResponse(response);
    final place = data['place'];

    if (place is Map) {
      return Map<String, dynamic>.from(place);
    }

    throw Exception('Place information was not found.');
  }

  // ============================================================
  // PLACE BOOKINGS
  // ============================================================

  static Future<Map<String, dynamic>> createPlaceBooking({
    required int placeId,
    required DateTime startDateTime,
    required DateTime endDateTime,
    required int numberOfPeople,
    String? currency,
  }) async {
    if (placeId <= 0) {
      throw Exception('Invalid place ID.');
    }

    if (numberOfPeople < 1 || numberOfPeople > 100) {
      throw Exception(
        'Number of people must be between 1 and 100.',
      );
    }

    if (!endDateTime.isAfter(startDateTime)) {
      throw Exception(
        'End time must be later than start time.',
      );
    }

    final selectedCurrency =
        currency ?? AppCurrency.currency.value;

    if (!AppCurrency.supportedCurrencies.contains(selectedCurrency)) {
      throw Exception('Unsupported currency.');
    }

    final response = await http
        .post(
          Uri.parse(
            '$_baseUrl/User/Bookings/Place/Book_Create',
          ),
          headers: await _authenticatedHeaders(),
          body: jsonEncode({
            'place_id': placeId,
            'start_datetime': startDateTime.toIso8601String(),
            'end_datetime': endDateTime.toIso8601String(),
            'number_of_people': numberOfPeople,
            'currency': selectedCurrency,
          }),
        )
        .timeout(_timeout);

    return _handleResponse(response);
  }

  static Future<List<Map<String, dynamic>>> fetchMyPlaceBookings() async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/User/Bookings/Place/My_Bookings'),
          headers: await _authenticatedHeaders(),
        )
        .timeout(_timeout);

    final data = _handleResponse(response);

    final bookings = _extractList(data, [
      'Place Bookings',
      'place_bookings',
      'bookings',
    ]);

    // Temporary diagnostic logging for place booking images.
    for (final booking in bookings) {
      debugPrint(
        'PLACE IMAGE CHECK: '
        'place=${booking['place']}, '
        'images=${booking['images']}, '
        'cover_image=${booking['cover_image']}',
      );
    }

    return bookings;
  }

  // ============================================================
  // PAYMENTS
  // ============================================================

  static Future<Map<String, dynamic>> createPaymentIntent({
    required int bookingId,
  }) async {
    if (bookingId <= 0) {
      throw Exception('Invalid booking ID.');
    }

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
    if (paymentId <= 0) {
      throw Exception('Invalid payment ID.');
    }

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
        message = decoded['message']?.toString() ?? message;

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
      throw Exception('Unexpected server response format.');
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
