import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/diary_repository.dart';
import 'remote_diary_repository.dart';

final diaryRepositoryProvider = Provider<DiaryRepository>(
  (ref) => RemoteDiaryRepository(
    api: ref.watch(apiClientProvider),
    cache: ref.watch(dayCacheStoreProvider),
    outbox: ref.watch(outboxStoreProvider),
  ),
);
