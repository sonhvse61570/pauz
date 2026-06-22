// lib/services/account_service.dart
// ignore_for_file: prefer_initializing_formals
import 'package:hive/hive.dart';

import '../data/local/database.dart';
import 'analytics.dart';

/// Permanently deletes the user's account: first server-side (via the
/// `delete-account` edge function), then all local state. A failed server
/// delete throws **before** any local wipe, so local data is never lost on a
/// half-completed deletion.
class AccountService {
  AccountService({
    required Future<void> Function() deleteRemote,
    required AppDatabase db,
    required Box<String> settingsBox,
    required Analytics analytics,
    required Future<void> Function() signOut,
  }) : _deleteRemote = deleteRemote,
       _db = db,
       _settingsBox = settingsBox,
       _analytics = analytics,
       _signOut = signOut;

  final Future<void> Function() _deleteRemote;
  final AppDatabase _db;
  final Box<String> _settingsBox;
  final Analytics _analytics;
  final Future<void> Function() _signOut;

  Future<void> deleteAccount() async {
    await _deleteRemote(); // throws on failure → local data untouched
    await _db.wipe();
    await _settingsBox.clear();
    _analytics.reset();
    await _signOut();
  }
}
