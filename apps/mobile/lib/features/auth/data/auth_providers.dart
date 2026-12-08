import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/auth_repository.dart';
import 'remote_auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return RemoteAuthRepository(
    api: ref.watch(apiClientProvider),
    storage: ref.watch(tokenStorageProvider),
    sessionExpired: ref.watch(sessionExpiredControllerProvider).stream,
    onLocalDataCleared: () async {
      // Health-related data must not survive a logout / account deletion.
      await ref.read(outboxStoreProvider).clear();
      await ref.read(dayCacheStoreProvider).clearAll();
      await ref.read(documentCacheStoreProvider).clearAll();
    },
  );
});
