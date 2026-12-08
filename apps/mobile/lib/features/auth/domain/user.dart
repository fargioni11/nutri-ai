class User {
  const User({
    required this.id,
    required this.email,
    this.displayName,
    required this.locale,
    required this.onboardingCompleted,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as String,
    email: json['email'] as String? ?? '',
    displayName: json['displayName'] as String?,
    locale: json['locale'] as String? ?? 'es-AR',
    onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
  );

  final String id;
  final String email;
  final String? displayName;
  final String locale;
  final bool onboardingCompleted;

  User copyWith({bool? onboardingCompleted}) => User(
    id: id,
    email: email,
    displayName: displayName,
    locale: locale,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'displayName': displayName,
    'locale': locale,
    'onboardingCompleted': onboardingCompleted,
  };
}

class RegisterInput {
  const RegisterInput({
    required this.email,
    required this.password,
    this.displayName,
    required this.locale,
    required this.confirmedAdult,
    required this.acceptedTermsVersion,
  });

  final String email;
  final String password;
  final String? displayName;

  /// `es-AR` | `en`.
  final String locale;
  final bool confirmedAdult;
  final String acceptedTermsVersion;

  Map<String, dynamic> toJson() => {
    'email': email,
    'password': password,
    if (displayName != null && displayName!.trim().isNotEmpty)
      'displayName': displayName!.trim(),
    'locale': locale,
    'confirmedAdult': confirmedAdult,
    'acceptedTermsVersion': acceptedTermsVersion,
  };
}
