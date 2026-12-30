import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';

class AccountFailure implements Exception {
  const AccountFailure(this.message);
  final String message;
}

class AccountRepository {
  AccountRepository(this._http, this._client);

  final http.Client _http;
  final SupabaseClient _client;

  /// Deletes the account and its order history on the server.
  /// The server identifies the user from this access token.
  Future<void> deleteAccount() async {
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) {
      throw const AccountFailure('You are not logged in.');
    }

    try {
      final res = await _http
          .delete(
        Uri.parse('${AppConfig.baseUrl}/api/account'),
        headers: {'Authorization': 'Bearer $token'},
      )
          .timeout(const Duration(seconds: 60));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['success'] != true) {
        throw AccountFailure(
            data['message']?.toString() ?? 'Could not delete your account.');
      }
    } on AccountFailure {
      rethrow;
    } on TimeoutException {
      throw const AccountFailure(
          'The server is taking too long to respond. Please try again.');
    } on FormatException {
      throw const AccountFailure('Unexpected response from the server.');
    } catch (_) {
      throw const AccountFailure('Network error. Check your connection.');
    }
  }
}