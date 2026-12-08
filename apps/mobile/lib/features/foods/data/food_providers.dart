import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/food_repository.dart';
import 'remote_food_repository.dart';

final foodRepositoryProvider = Provider<FoodRepository>(
  (ref) => RemoteFoodRepository(ref.watch(apiClientProvider)),
);
