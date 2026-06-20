import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/env.dart';
import '../app/router.dart';
import '../data/local/database.dart';
import '../data/local/device_user.dart';
import '../data/remote/supabase_auth.dart';
import '../data/repositories/snapshot_repository.dart';

final envProvider = Provider<Env>((ref) => throw UnimplementedError('override in bootstrap'));

final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => throw UnimplementedError('override in bootstrap'),
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(openConnection());
  ref.onDispose(db.close);
  return db;
});

final settingsBoxProvider = Provider<Box<String>>((ref) {
  throw UnimplementedError('override in bootstrap once Hive is open');
});

final deviceUserProvider = Provider<DeviceUser>((ref) {
  return DeviceUser(ref.watch(settingsBoxProvider));
});

final snapshotRepositoryProvider = Provider<SnapshotRepository>((ref) {
  return SnapshotRepository(
    ref.watch(databaseProvider),
    resolveUserId: ref.watch(currentUserIdResolverProvider),
  );
});

final recentSnapshotsProvider = StreamProvider.autoDispose<List<Snapshot>>((ref) {
  return ref.watch(snapshotRepositoryProvider).watchRecent();
});

final allSnapshotsProvider = StreamProvider.autoDispose<List<Snapshot>>((ref) {
  return ref.watch(snapshotRepositoryProvider).watchAll();
});

final snapshotByIdProvider =
    StreamProvider.autoDispose.family<Snapshot?, String>((ref, id) {
  return ref.watch(snapshotRepositoryProvider).watchById(id);
});

class TagFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setTag(String? tag) => state = tag;
}

final tagFilterProvider = NotifierProvider<TagFilterNotifier, String?>(TagFilterNotifier.new);

class LocaleNotifier extends Notifier<Locale> {
  static const _key = 'locale';
  @override
  Locale build() {
    final code = ref.watch(settingsBoxProvider).get(_key);
    return Locale(code ?? 'en');
  }

  void setLocale(String code) {
    ref.read(settingsBoxProvider).put(_key, code);
    state = Locale(code);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);

final routerProvider = Provider<GoRouter>((ref) => buildRouter());

final supabaseAuthProvider = Provider<SupabaseAuth>(
  (ref) => SupabaseAuth(ref.watch(supabaseClientProvider)),
);

final authStateProvider = StreamProvider<User?>((ref) {
  final auth = ref.watch(supabaseAuthProvider);
  return auth.authStateChanges().map((s) => s.session?.user);
});

/// Resolver used by the repository to stamp writes with the active identity.
final currentUserIdResolverProvider = Provider<Future<String> Function()>((ref) {
  final auth = ref.watch(supabaseAuthProvider);
  final deviceUser = ref.watch(deviceUserProvider);
  return () => resolveCurrentUserId(
        authUserId: auth.currentUserId,
        deviceUser: deviceUser,
      );
});
