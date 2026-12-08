import '../../../core/models/json_utils.dart';
import '../../../core/models/targets.dart';

enum Sex { female, male }

enum ActivityLevel {
  sedentary,
  light,
  moderate,
  active,
  veryActive('very_active');

  const ActivityLevel([this._wire]);

  final String? _wire;

  String get wireName => _wire ?? name;

  static ActivityLevel fromJson(String? value) => ActivityLevel.values
      .firstWhere((a) => a.wireName == value, orElse: () => sedentary);
}

enum Goal {
  lose,
  maintain,
  gain;

  static Goal fromJson(String? value) =>
      Goal.values.firstWhere((g) => g.name == value, orElse: () => maintain);
}

/// Weekly rate options the API accepts for each goal (contract enum, not a
/// calculation): maintain ⇒ 0; gain ⇒ 0 / 0.25; lose ⇒ 0 / 0.25 / 0.5.
List<double> weeklyRateOptionsFor(Goal goal) => switch (goal) {
  Goal.maintain => const [0],
  Goal.gain => const [0, 0.25],
  Goal.lose => const [0, 0.25, 0.5],
};

class ProfileInput {
  const ProfileInput({
    required this.birthDate,
    required this.sex,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.goal,
    required this.weeklyRateKg,
    required this.timezone,
  });

  /// `YYYY-MM-DD`.
  final String birthDate;
  final Sex sex;
  final num heightCm;
  final num weightKg;
  final ActivityLevel activityLevel;
  final Goal goal;
  final double weeklyRateKg;
  final String timezone;

  Map<String, dynamic> toJson() => {
    'birthDate': birthDate,
    'sex': sex.name,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'activityLevel': activityLevel.wireName,
    'goal': goal.name,
    'weeklyRateKg': weeklyRateKg,
    'timezone': timezone,
  };
}

class Profile {
  const Profile({
    required this.birthDate,
    required this.sex,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.goal,
    required this.weeklyRateKg,
    required this.timezone,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    birthDate: json['birthDate'] as String? ?? '',
    sex: json['sex'] == 'male' ? Sex.male : Sex.female,
    heightCm: readNum(json['heightCm']) ?? 0,
    weightKg: readNum(json['weightKg']) ?? 0,
    activityLevel: ActivityLevel.fromJson(json['activityLevel'] as String?),
    goal: Goal.fromJson(json['goal'] as String?),
    weeklyRateKg: readNum(json['weeklyRateKg']) ?? 0,
    timezone: json['timezone'] as String? ?? '',
  );

  static Profile? maybeFromJson(Object? json) =>
      json is Map<String, dynamic> ? Profile.fromJson(json) : null;

  final String birthDate;
  final Sex sex;
  final num heightCm;
  final num weightKg;
  final ActivityLevel activityLevel;
  final Goal goal;
  final num weeklyRateKg;
  final String timezone;
}

/// Known warning codes returned by `PUT /v1/me/profile`.
enum ProfileWarning {
  lowBmiGoalChangedToMaintain('LOW_BMI_GOAL_CHANGED_TO_MAINTAIN'),
  rateClamped('RATE_CLAMPED'),
  energyFloorApplied('ENERGY_FLOOR_APPLIED'),
  consultProfessional('CONSULT_PROFESSIONAL'),
  unknown('');

  const ProfileWarning(this.code);

  final String code;

  static ProfileWarning fromCode(String code) => ProfileWarning.values
      .firstWhere((w) => w.code == code, orElse: () => unknown);
}

class ProfileResult {
  const ProfileResult({
    required this.profile,
    required this.targets,
    required this.warnings,
  });

  factory ProfileResult.fromJson(Map<String, dynamic> json) => ProfileResult(
    profile: Profile.maybeFromJson(json['profile']),
    targets: Targets.maybeFromJson(json['targets']),
    warnings: (json['warnings'] as List? ?? const [])
        .whereType<String>()
        .toList(),
  );

  final Profile? profile;
  final Targets? targets;

  /// Raw codes; map with [ProfileWarning.fromCode] for display.
  final List<String> warnings;
}
