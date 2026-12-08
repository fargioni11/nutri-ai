import 'profile_models.dart';

abstract interface class ProfileRepository {
  Future<ProfileResult> saveProfile(ProfileInput input);
}

/// Resolves the device IANA timezone.
abstract interface class TimezoneProvider {
  Future<String> currentTimezone();
}
