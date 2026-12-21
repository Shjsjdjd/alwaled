import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../localization/app_language.dart';

class AIChatApiService {
  static const String _baseUrl = 'http://10.0.2.2:8000/api';

  static const FlutterSecureStorage _storage =
      FlutterSecureStorage();

  static const String _tokenKey = 'auth_token';

  static const Duration _requestTimeout =
      Duration(seconds: 20);

  static const Duration _chatTimeout =
      Duration(seconds: 110);

  static Map<String, String> get _headers {
    final code =
        AppLanguage.locale.value.languageCode.toLowerCase();

    final language = ['en', 'ar'].contains(code) ? code : 'en';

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
        'Please log in to use the AI assistant.',
      );
    }

    return {
      ..._headers,
      'Authorization': 'Bearer $token',
    };
  }

  // SEND MESSAGE
  static Future<Map<String, dynamic>> sendMessage({
    required String message,
    String? conversationId,
  }) async {
    final body = <String, dynamic>{
      'message': message.trim(),
    };

    if (conversationId != null && conversationId.isNotEmpty) {
      body['conversation_id'] = conversationId;
    }

    final response = await http
        .post(
          Uri.parse('$_baseUrl/User/AI/Chat'),
          headers: await _authenticatedHeaders(),
          body: jsonEncode(body),
        )
        .timeout(_chatTimeout);

    return _handleResponse(response);
  }

  // FETCH SAVED CONVERSATIONS
  static Future<List<Map<String, dynamic>>>
      fetchConversations() async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/User/AI/Conversations'),
          headers: await _authenticatedHeaders(),
        )
        .timeout(_requestTimeout);

    final data = _handleResponse(response);

    final conversations = data['data'];

    if (conversations is! List) {
      throw Exception(
        'Invalid conversations response from server.',
      );
    }

    return conversations
        .whereType<Map>()
        .map(
          (item) => Map<String, dynamic>.from(item),
        )
        .toList();
  }

  // OPEN SAVED CONVERSATION
  static Future<Map<String, dynamic>> fetchConversation(
    String conversationId,
  ) async {
    final response = await http
        .get(
          Uri.parse(
            '$_baseUrl/User/AI/Conversations/$conversationId',
          ),
          headers: await _authenticatedHeaders(),
        )
        .timeout(_requestTimeout);

    return _handleResponse(response);
  }

  // RENAME CONVERSATION
  static Future<Map<String, dynamic>> renameConversation({
    required String conversationId,
    required String title,
  }) async {
    final response = await http
        .patch(
          Uri.parse(
            '$_baseUrl/User/AI/Conversations/$conversationId',
          ),
          headers: await _authenticatedHeaders(),
          body: jsonEncode({
            'title': title.trim(),
          }),
        )
        .timeout(_requestTimeout);

    return _handleResponse(response);
  }

  // DELETE CONVERSATION
  static Future<void> deleteConversation(
    String conversationId,
  ) async {
    final response = await http
        .delete(
          Uri.parse(
            '$_baseUrl/User/AI/Conversations/$conversationId',
          ),
          headers: await _authenticatedHeaders(),
        )
        .timeout(_requestTimeout);

    _handleResponse(response);
  }

  // RESPONSE HANDLING
  static Map<String, dynamic> _handleResponse(
    http.Response response,
  ) {
    dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception(
        'Invalid server response (${response.statusCode}).',
      );
    }

    if (decoded is! Map) {
      throw Exception('Unexpected server response format.');
    }

    final root = Map<String, dynamic>.from(decoded);

    if (response.statusCode != 200 &&
        response.statusCode != 201) {
      String message =
          root['message']?.toString() ??
              'Request failed (${response.statusCode}).';

      final errors = root['errors'];

      if (errors is Map && errors.isNotEmpty) {
        final firstError = errors.values.first;

        if (firstError is List && firstError.isNotEmpty) {
          message = firstError.first.toString();
        }
      }

      throw Exception(message);
    }

    if (root['success'] == false) {
      throw Exception(
        root['message']?.toString() ??
            'The request could not be completed.',
      );
    }

    final data = root['data'];

    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    if (data == null) {
      return {};
    }

    throw Exception('Unexpected server data format.');
  }
}