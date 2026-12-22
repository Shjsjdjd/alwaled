import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../localization/app_language.dart';

class ParkingApiService {
  static const String _baseUrl = 'http://10.0.2.2:8000/api';
  static const Duration _timeout = Duration(seconds: 20);

  static const FlutterSecureStorage _storage =
      FlutterSecureStorage();

  static const String _tokenKey = 'auth_token';

  static Map<String, String> get _headers {
    final languageCode =
        AppLanguage.locale.value.languageCode.toLowerCase();

    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Accept-Language':
          ['en', 'ar'].contains(languageCode) ? languageCode : 'en',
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
  // PARKING LISTING
  // ============================================================

  static Future<List<Map<String, dynamic>>> fetchParkings({
    Map<String, dynamic> filters = const {},
  }) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/User/parkings/All'),
          headers: _headers,
          body: jsonEncode(filters),
        )
        .timeout(_timeout);

    final data = _handleResponse(response);

    return _extractList(
      data,
      ['Parkings', 'parkings'],
    );
  }

  static Future<Map<String, dynamic>> fetchParking(
    int parkingId,
  ) async {
    if (parkingId <= 0) {
      throw Exception('Invalid parking ID.');
    }

    final response = await http
        .get(
          Uri.parse('$_baseUrl/User/parkings/$parkingId'),
          headers: _headers,
        )
        .timeout(_timeout);

    final data = _handleResponse(response);
    final parking = data['parking'];

    if (parking is Map) {
      return Map<String, dynamic>.from(parking);
    }

    throw Exception('Parking information was not found.');
  }

  // ============================================================
  // PARKING BOOKING
  // ============================================================

  static Future<Map<String, dynamic>> createParkingBooking({
    required int parkingId,
    required String vehiclePlate,
    required DateTime startDateTime,
    required DateTime endDateTime,
    String currency = 'USD',
  }) async {
    if (parkingId <= 0) {
      throw Exception('Invalid parking ID.');
    }

    final plate = vehiclePlate
        .replaceAll(RegExp(r'\s+'), '')
        .toUpperCase();

    if (plate.length < 3 || plate.length > 20) {
      throw Exception('Enter a valid vehicle registration number.');
    }

    if (!endDateTime.isAfter(startDateTime)) {
      throw Exception(
        'Parking end time must be after the start time.',
      );
    }

    if (startDateTime.isBefore(DateTime.now())) {
      throw Exception('Parking start time cannot be in the past.');
    }

    if (currency.length != 3) {
      throw Exception('Invalid payment currency.');
    }

    final response = await http
        .post(
          Uri.parse(
            '$_baseUrl/User/Bookings/Parking/Book_Create',
          ),
          headers: await _authenticatedHeaders(),
          body: jsonEncode({
            'parking_lot_id': parkingId,
            'vehicle_plate': plate,
            'start_datetime': startDateTime.toIso8601String(),
            'end_datetime': endDateTime.toIso8601String(),
            'currency': currency.toUpperCase(),
          }),
        )
        .timeout(_timeout);

    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> cancelParkingBooking(
    int bookingId,
  ) async {
    if (bookingId <= 0) {
      throw Exception('Invalid booking ID.');
    }

    final response = await http
        .post(
          Uri.parse(
            '$_baseUrl/User/Bookings/Parking/Cancel/$bookingId',
          ),
          headers: await _authenticatedHeaders(),
        )
        .timeout(_timeout);

    return _handleResponse(response);
  }

  static Future<List<Map<String, dynamic>>>
      fetchMyParkingBookings() async {
    final response = await http
        .get(
          Uri.parse(
            '$_baseUrl/User/Bookings/Parking/My_Bookings',
          ),
          headers: await _authenticatedHeaders(),
        )
        .timeout(_timeout);

    final data = _handleResponse(response);

    return _extractList(
      data,
      ['Parking Bookings', 'parking_bookings'],
    );
  }

  // ============================================================
  // STRIPE PAYMENT
  // ============================================================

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
      'Requested parking data was not found in the response.',
    );
  }
}