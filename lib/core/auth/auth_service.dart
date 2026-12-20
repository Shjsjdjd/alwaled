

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
  static const String _emailKey = 'auth_user_email';
  static const String _nameKey = 'auth_user_name';
  static const String _sessionKey = 'auth_is_logged_in';

  static const FlutterSecureStorage _secureStorage =
      FlutterSecureStorage();

  static const Duration _requestTimeout = Duration(seconds: 15);

  static Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };

  // LOAD EXISTING SESSION
  static Future<void> loadSession() async {
    try {
      final token = await _secureStorage.read(key: _tokenKey);

      if (token == null || token.isEmpty) {
        await _clearSession();
        return;
      }

      final uri = Uri.parse('$_baseUrl/User/auth/me');

      debugPrint('[AUTH] Checking session: $uri');

      final response = await http
          .get(
            uri,
            headers: {
              ..._headers,
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_requestTimeout);

      debugPrint('[AUTH] Session status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final data = decoded['data'];
        final user = data['user'];

        if (user is! Map) {
          throw const FormatException('Invalid user response.');
        }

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

        debugPrint('[AUTH] Session restored successfully.');
      } else if (response.statusCode == 401 ||
          response.statusCode == 403) {
        debugPrint('[AUTH] Token rejected by server.');
        await _clearSession();
      } else {
        debugPrint(
          '[AUTH] Session validation failed: ${response.statusCode}',
        );

        isLoggedIn.value = false;
      }
    } catch (e, stackTrace) {
      debugPrint('[AUTH] Session exception: $e');
      debugPrint('[AUTH] Stack trace: $stackTrace');

      final prefs = await SharedPreferences.getInstance();

      currentUserName = prefs.getString(_nameKey);
      currentUserEmail = prefs.getString(_emailKey);

      isLoggedIn.value = false;
    }
  }

  // REGISTER
  static Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$_baseUrl/User/auth/register');

    try {
      debugPrint('[AUTH] Register URL: $uri');

      final response = await http
          .post(
            uri,
            headers: _headers,
            body: jsonEncode({
              'full_name': name.trim(),
              'email': email.trim().toLowerCase(),
              'password': password,
              'preferred_language':
                  AppLanguage.locale.value.languageCode,
            }),
          )
          .timeout(_requestTimeout);

      debugPrint('[AUTH] Register status: ${response.statusCode}');

      if (response.statusCode == 201 ||
          response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final data = decoded['data'];

        final token = data['token']?.toString();

        if (token == null || token.isEmpty) {
          return AuthResult.serverError;
        }

        final user = data['user'];

        await _saveSession(
          token: token,
          name: user['full_name']?.toString() ?? name.trim(),
          email: user['email']?.toString() ??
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
    } catch (e, stackTrace) {
      debugPrint('[AUTH] Registration exception: $e');
      debugPrint('[AUTH] Stack trace: $stackTrace');

      return AuthResult.serverError;
    }
  }

  // LOGIN
  static Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$_baseUrl/User/auth/login');

    try {
      debugPrint('========== LOGIN DEBUG ==========');
      debugPrint('[AUTH] Login URL: $uri');

      final response = await http
          .post(
            uri,
            headers: _headers,
            body: jsonEncode({
              'email': email.trim().toLowerCase(),
              'password': password,
            }),
          )
          .timeout(_requestTimeout);

      debugPrint('[AUTH] Login status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final data = decoded['data'];

        final token = data['token']?.toString();

        if (token == null || token.isEmpty) {
          return AuthResult.serverError;
        }

        final user = data['user'];

        await _saveSession(
          token: token,
          name: user['full_name']?.toString() ?? '',
          email: user['email']?.toString() ??
              email.trim().toLowerCase(),
        );

        debugPrint('[AUTH] Login successful.');

        return AuthResult.success;
      }

      if (response.statusCode == 401 ||
          response.statusCode == 422) {
        return AuthResult.invalidCredentials;
      }

      return AuthResult.serverError;
    } catch (e, stackTrace) {
      debugPrint('[AUTH] LOGIN EXCEPTION: $e');
      debugPrint('[AUTH] Stack trace: $stackTrace');

      return AuthResult.serverError;
    }
  }

  // UPDATE PROFILE ON BACKEND
  static Future<AuthResult> updateProfile({
    required String name,
    required String email,
  }) async {
    try {
      final token = await _secureStorage.read(key: _tokenKey);

      if (token == null || token.isEmpty) {
        debugPrint('[AUTH] Profile update rejected: no token.');
        return AuthResult.invalidCredentials;
      }

      final uri = Uri.parse('$_baseUrl/User/auth/profile');

      debugPrint('[AUTH] Updating profile: $uri');

      final response = await http
          .put(
            uri,
            headers: {
              ..._headers,
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'full_name': name.trim(),
              'email': email.trim().toLowerCase(),
            }),
          )
          .timeout(_requestTimeout);

      debugPrint('[AUTH] Profile update status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final user = decoded['data']?['user'];

        if (user is! Map) {
          debugPrint('[AUTH] Invalid profile update response.');
          return AuthResult.serverError;
        }

        final updatedName = user['full_name']?.toString();
        final updatedEmail = user['email']?.toString();

        if (updatedName == null || updatedEmail == null) {
          return AuthResult.serverError;
        }

        final prefs = await SharedPreferences.getInstance();

        await prefs.setString(_nameKey, updatedName);
        await prefs.setString(_emailKey, updatedEmail);
        await prefs.setString('profile_name', updatedName);
        await prefs.setString('profile_email', updatedEmail);

        currentUserName = updatedName;
        currentUserEmail = updatedEmail;

        debugPrint('[AUTH] Profile updated successfully.');

        return AuthResult.success;
      }

      if (response.statusCode == 401 ||
          response.statusCode == 403) {
        debugPrint('[AUTH] Profile update unauthorized.');
        return AuthResult.invalidCredentials;
      }

      if (response.statusCode == 422) {
        debugPrint('[AUTH] Profile validation failed: ${response.body}');
        return AuthResult.emailAlreadyRegistered;
      }

      debugPrint('[AUTH] Profile update failed: ${response.body}');

      return AuthResult.serverError;
    } catch (e, stackTrace) {
      debugPrint('[AUTH] Profile update exception: $e');
      debugPrint('[AUTH] Stack trace: $stackTrace');

      return AuthResult.serverError;
    }
  }

  // SAVE SESSION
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

    debugPrint('[AUTH] Session saved successfully.');
  }

  // LOGOUT
  static Future<void> logout() async {
    final token = await _secureStorage.read(key: _tokenKey);

    if (token != null && token.isNotEmpty) {
      try {
        final uri = Uri.parse('$_baseUrl/User/auth/logout');

        debugPrint('[AUTH] Logout URL: $uri');

        final response = await http
            .post(
              uri,
              headers: {
                ..._headers,
                'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 10));

        debugPrint('[AUTH] Logout status: ${response.statusCode}');
      } catch (e) {
        debugPrint('[AUTH] Logout exception: $e');
      }
    }

    await _clearSession();
  }

  // CLEAR SESSION
  static Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();

    await _secureStorage.delete(key: _tokenKey);

    await prefs.setBool(_sessionKey, false);

    currentUserName = null;
    currentUserEmail = null;

    isLoggedIn.value = false;

    debugPrint('[AUTH] Local session cleared.');
  }
}
