import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';

class ProfileFailure implements Exception {
  const ProfileFailure(this.message);
  final String message;
}

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 15);

  /// Returns null when the user has no profile yet (first login).
  /// Throws [ProfileFailure] when we could not find out, so a network error
  /// is never mistaken for "new user".
  Future<UserProfile?> fetch() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const ProfileFailure('You are not logged in.');

    try {
      final row = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle()
          .timeout(_timeout);
      return row == null ? null : UserProfile.fromJson(row);
    } catch (e) {
      debugPrint('Profile fetch failed: $e');
      throw const ProfileFailure(
          'Could not load your profile. Check your connection.');
    }
  }

  Future<UserProfile> save({
    required String fullName,
    required DateTime dateOfBirth,
    String? email,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const ProfileFailure('You are not logged in.');

    final cleanEmail = email?.trim();

    try {
      final row = await _client
          .from('profiles')
          .upsert({
        'id': userId,
        'full_name': fullName.trim(),
        'date_of_birth': _dateOnly(dateOfBirth),
        'email': (cleanEmail == null || cleanEmail.isEmpty)
            ? null
            : cleanEmail,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      })
          .select()
          .single()
          .timeout(_timeout);
      return UserProfile.fromJson(row);
    } catch (e) {
      debugPrint('Profile save failed: $e');
      throw const ProfileFailure('Could not save your profile. Try again.');
    }
  }

  String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';
}