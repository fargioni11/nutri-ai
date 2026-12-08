import 'package:flutter_timezone/flutter_timezone.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../domain/profile_models.dart';
import '../domain/profile_repository.dart';

class RemoteProfileRepository implements ProfileRepository {
  RemoteProfileRepository(this._api);

  final ApiClient _api;

  @override
  Future<ProfileResult> saveProfile(ProfileInput input) async =>
      ProfileResult.fromJson(
        await _api.putJson('/v1/me/profile', body: input.toJson()),
      );
}

class DeviceTimezoneProvider implements TimezoneProvider {
  const DeviceTimezoneProvider();

  @override
  Future<String> currentTimezone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      final id = info.identifier;
      // IANA identifiers look like Area/Location (or UTC).
      if (id.contains('/') || id == 'UTC') return id;
    } on Exception {
      // Plugin unavailable (tests, unsupported platform).
    }
    return AppConfig.fallbackTimezone;
  }
}
