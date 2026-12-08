import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/app_config.dart';
import 'connectivity/connectivity_service.dart';
import 'db/app_database.dart';
import 'db/day_cache_store.dart';
import 'db/document_cache_store.dart';
import 'db/outbox_store.dart';
import 'network/api_client.dart';
import 'storage/token_storage.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);

/// Overridden in `main()` with the opened database.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final dayCacheStoreProvider = Provider<DayCacheStore>(
  (ref) => DayCacheStore(ref.watch(appDatabaseProvider)),
);

final documentCacheStoreProvider = Provider<DocumentCacheStore>(
  (ref) => DocumentCacheStore(ref.watch(appDatabaseProvider)),
);

final outboxStoreProvider = Provider<OutboxStore>(
  (ref) => OutboxStore(ref.watch(appDatabaseProvider)),
);

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);

/// Broadcasts when token refresh fails so the auth state can reset.
final sessionExpiredControllerProvider = Provider<StreamController<void>>((
  ref,
) {
  final controller = StreamController<void>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});

final dioProvider = Provider<Dio>((ref) {
  final expired = ref.watch(sessionExpiredControllerProvider);
  final dio = createAuthenticatedDio(
    baseUrl: ref.watch(appConfigProvider).apiBaseUrl,
    storage: ref.watch(tokenStorageProvider),
    onSessionExpired: () {
      if (!expired.isClosed) expired.add(null);
    },
  );
  ref.onDispose(dio.close);
  return dio;
});

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(dioProvider)),
);

final connectivityServiceProvider = Provider<ConnectivityService>(
  (ref) => PlusConnectivityService(),
);

/// `true` while the device reports a network connection.
final onlineStatusProvider = StreamProvider<bool>((ref) async* {
  final service = ref.watch(connectivityServiceProvider);
  yield await service.isOnline();
  yield* service.onlineChanges;
});
