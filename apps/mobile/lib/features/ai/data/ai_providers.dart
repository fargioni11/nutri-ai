import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/ai_repository.dart';
import 'remote_ai_repository.dart';

final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => RemoteAiRepository(ref.watch(apiClientProvider)),
);
