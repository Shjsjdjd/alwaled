import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../localization/app_language.dart';

enum AuthResult {
  success,
  emailAlreadyRegistered,
  invalidCredentials,
  serverError,
}

class AuthService {
  static final ValueNotifier<bool> isLoggedIn = ValueNotifier(false);

  static String? currentUserEmail;
  static String? currentUserName;

  static const String _baseUrl = 'http://10.0.2.2:8000/api';
  static const String _tokenKey = 'auth_token';

  static const FlutterSecureStorage _secureStorage =
      FlutterSecureStorage();

  static const String _emailKey = 'auth_user_email';
  static const String _nameKey = 'auth_user_name';
  static const String _sessionKey = 'auth_is_logged_in';

  static Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };

  static Future<void> loadSession() async {
    final token = await _secureStorage.read(key: _tokenKey);

    if (token == null || token.isEmpty) {
      isLoggedIn.value = false;
      currentUserName = null;
      currentUserEmail = null;
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/User/auth/me'),
        headers: {
          ..._headers,
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final user = decoded['data']['user'];

        final name = user['full_name']?.toString() ?? '';
        final email = user['email']?.toString() ?? '';

        final prefs = await SharedPreferences.getInstance();

        currentUserName = name;
        currentUserEmail = email;

        await prefs.setString(_nameKey, name);
        await prefs.setString(_emailKey, email);
        await prefs.setString('profile_name', name);
        await prefs.setString('profile_email', email);
        await prefs.setBool(_sessionKey, true);

        isLoggedIn.value = true;
      } else {
        await _clearSession();
      }
    } catch (_) {
      // Keep the saved token if the server is temporarily unavailable.
      final prefs = await SharedPreferences.getInstance();

      currentUserName = prefs.getString(_nameKey);
      currentUserEmail = prefs.getString(_emailKey);

      isLoggedIn.value = true;
    }
  }

  static Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/User/auth/register'),
        headers: _headers,
        body: jsonEncode({
          'full_name': name.trim(),
          'email': email.trim().toLowerCase(),
          'password': password,
          'preferred_language':
              AppLanguage.locale.value.languageCode,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 201 ||
          response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final data = decoded['data'];

        final token = data['token']?.toString();

        if (token == null || token.isEmpty) {
          return AuthResult.serverError;
        }

        await _saveSession(
          token: token,
          name: data['user']['full_name']?.toString() ??
              name.trim(),
          email: data['user']['email']?.toString() ??
              email.trim().toLowerCase(),
        );

        return AuthResult.success;
      }

      if (response.statusCode == 422) {
        final decoded = jsonDecode(response.body);
        final errors = decoded['errors'];

        if (errors != null && errors['email'] != null) {
          return AuthResult.emailAlreadyRegistered;
        }
      }

      return AuthResult.serverError;
    } catch (_) {
      return AuthResult.serverError;
    }
  }

  static Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/User/auth/login'),
        headers: _headers,
        body: jsonEncode({
          'email': email.trim().toLowerCase(),
          'password': password,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final data = decoded['data'];

        final token = data['token']?.toString();

        if (token == null || token.isEmpty) {
          return AuthResult.serverError;
        }

        await _saveSession(
          token: token,
          name: data['user']['full_name']?.toString() ?? '',
          email: data['user']['email']?.toString() ??
              email.trim().toLowerCase(),
        );

        return AuthResult.success;
      }

      if (response.statusCode == 401 ||
          response.statusCode == 422) {
        return AuthResult.invalidCredentials;
      }

      return AuthResult.serverError;
    } catch (_) {
      return AuthResult.serverError;
    }
  }

  static Future<void> _saveSession({
    required String token,
    required String name,
    required String email,
  }) async {
    await _secureStorage.write(
      key: _tokenKey,
      value: token,
    );

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_nameKey, name);
    await prefs.setString(_emailKey, email);
    await prefs.setString('profile_name', name);
    await prefs.setString('profile_email', email);
    await prefs.setBool(_sessionKey, true);

    currentUserName = name;
    currentUserEmail = email;

    isLoggedIn.value = true;
  }

  static Future<void> logout() async {
    final token = await _secureStorage.read(key: _tokenKey);

    if (token != null && token.isNotEmpty) {
      try {
        await http.post(
          Uri.parse('$_baseUrl/User/auth/logout'),
          headers: {
            ..._headers,
            'Authorization': 'Bearer $token',
          },
        ).timeout(const Duration(seconds: 10));
      } catch (_) {
        // Clear the local session even if the server is unavailable.
      }
    }

    await _clearSession();
  }

  static Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();

    await _secureStorage.delete(key: _tokenKey);
    await prefs.setBool(_sessionKey, false);

    currentUserName = null;
    currentUserEmail = null;

    isLoggedIn.value = false;
  }
}