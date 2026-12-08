import '../../../core/l10n/l10n.dart';

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(AppLocalizations l10n, String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return l10n.emailRequired;
  if (!_emailPattern.hasMatch(v)) return l10n.emailInvalid;
  return null;
}

String? validateLoginPassword(AppLocalizations l10n, String? value) {
  if (value == null || value.isEmpty) return l10n.passwordRequired;
  return null;
}

/// Mirrors the API contract input constraint (password >= 10).
String? validateNewPassword(AppLocalizations l10n, String? value) {
  if (value == null || value.isEmpty) return l10n.passwordRequired;
  if (value.length < 10) return l10n.passwordTooShort;
  return null;
}
