import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/profile_repository.dart';
import 'remote_profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => RemoteProfileRepository(ref.watch(apiClientProvider)),
);

final timezoneProviderProvider = Provider<TimezoneProvider>(
  (ref) => const DeviceTimezoneProvider(),
);
