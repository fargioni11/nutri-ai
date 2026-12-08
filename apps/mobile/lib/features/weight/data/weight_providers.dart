import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/weight.dart';
import 'remote_weight_repository.dart';

final weightRepositoryProvider = Provider<WeightRepository>(
  (ref) => RemoteWeightRepository(ref.watch(apiClientProvider)),
);
