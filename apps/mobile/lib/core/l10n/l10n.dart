import 'package:material_ui/material_ui.dart';

import '../../features/onboarding/domain/profile_models.dart';
import '../../l10n/app_localizations.dart';
import '../models/meal_type.dart';
import '../models/nutrients.dart';
import '../network/app_failure.dart';

export '../../l10n/app_localizations.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// Locale name for number formatting (e.g. `es`, `en`).
  String get localeName => AppLocalizations.of(this).localeName;
}

/// Wire value for the API `locale` field.
String apiLocaleFor(Locale locale) =>
    locale.languageCode == 'en' ? 'en' : 'es-AR';

String failureMessage(AppLocalizations l10n, Object error) {
  if (error is! AppFailure) return l10n.errorUnknown;
  switch (error.code) {
    case 'UNDERAGE':
      return l10n.errorUnderage;
    case 'EMAIL_TAKEN' || 'EMAIL_ALREADY_EXISTS' || 'EMAIL_IN_USE':
      return l10n.errorEmailTaken;
    case 'INVALID_CREDENTIALS':
      return l10n.errorInvalidCredentials;
    case 'AI_DAILY_LIMIT':
      return l10n.errorAiDailyLimit;
    case 'AI_UNAVAILABLE':
      return l10n.errorAiUnavailable;
    case 'AI_TIMEOUT':
      return l10n.errorAiTimeout;
    case 'AI_REFUSED':
      return l10n.errorAiRefused;
    case 'UNSUPPORTED_IMAGE' || 'HTTP_413':
      return l10n.errorUnsupportedImage;
    case 'RATE_LIMITED':
      return l10n.errorRateLimited;
    case 'YIELD_OUT_OF_RANGE':
      return l10n.errorYieldOutOfRange;
    case 'NESTED_RECIPE':
      return l10n.errorNestedRecipe;
    case 'INGREDIENT_NOT_FOUND':
      return l10n.errorIngredientNotFound;
    case 'RECIPE_TOO_LARGE':
      return l10n.errorRecipeTooLarge;
    case 'LIST_FULL':
      return l10n.errorListFull;
    case 'PLAN_EMPTY':
      return l10n.errorPlanEmpty;
    case 'PLAN_DAY_FULL':
      return l10n.errorPlanDayFull;
    case 'DATE_OUT_OF_RANGE':
      return l10n.errorDateOutOfRange;
    case 'HABIT_UNAVAILABLE':
      return l10n.habitUnavailable;
    case 'COACH_DAILY_LIMIT':
      return l10n.errorCoachDailyLimit;
    case 'MEMORY_DISABLED':
      return l10n.errorMemoryDisabled;
    case 'MEMORY_SENSITIVE':
      return l10n.errorMemorySensitive;
    case 'MEMORY_FULL':
      return l10n.errorMemoryFull;
  }
  return switch (error.kind) {
    FailureKind.network => l10n.errorNetwork,
    FailureKind.unauthorized => l10n.errorSessionExpired,
    FailureKind.validation => l10n.errorValidation,
    FailureKind.notFound => l10n.errorNotFound,
    FailureKind.conflict => l10n.errorEmailTaken,
    FailureKind.server => l10n.errorServer,
    FailureKind.unknown => l10n.errorUnknown,
  };
}

String mealLabel(AppLocalizations l10n, MealType meal) => switch (meal) {
  MealType.breakfast => l10n.breakfast,
  MealType.lunch => l10n.lunch,
  MealType.dinner => l10n.dinner,
  MealType.snack => l10n.snack,
};

String nutrientLabel(AppLocalizations l10n, NutrientKey key) => switch (key) {
  NutrientKey.energyKcal => l10n.energy,
  NutrientKey.proteinG => l10n.protein,
  NutrientKey.carbsG => l10n.carbs,
  NutrientKey.fatG => l10n.fat,
  NutrientKey.fiberG => l10n.fiber,
  NutrientKey.sugarG => l10n.sugar,
  NutrientKey.saturatedFatG => l10n.saturatedFat,
  NutrientKey.sodiumMg => l10n.sodium,
};

/// Unit suffix for each nutrient.
String nutrientUnit(NutrientKey key) => switch (key) {
  NutrientKey.energyKcal => 'kcal',
  NutrientKey.sodiumMg => 'mg',
  _ => 'g',
};

String warningText(AppLocalizations l10n, String code) =>
    switch (ProfileWarning.fromCode(code)) {
      ProfileWarning.lowBmiGoalChangedToMaintain => l10n.warningLowBmi,
      ProfileWarning.rateClamped => l10n.warningRateClamped,
      ProfileWarning.energyFloorApplied => l10n.warningEnergyFloor,
      ProfileWarning.consultProfessional => l10n.warningConsultProfessional,
      ProfileWarning.unknown => l10n.warningGeneric,
    };

String activityLabel(AppLocalizations l10n, ActivityLevel level) =>
    switch (level) {
      ActivityLevel.sedentary => l10n.activitySedentary,
      ActivityLevel.light => l10n.activityLight,
      ActivityLevel.moderate => l10n.activityModerate,
      ActivityLevel.active => l10n.activityActive,
      ActivityLevel.veryActive => l10n.activityVeryActive,
    };

String activityHelp(AppLocalizations l10n, ActivityLevel level) =>
    switch (level) {
      ActivityLevel.sedentary => l10n.activitySedentaryHelp,
      ActivityLevel.light => l10n.activityLightHelp,
      ActivityLevel.moderate => l10n.activityModerateHelp,
      ActivityLevel.active => l10n.activityActiveHelp,
      ActivityLevel.veryActive => l10n.activityVeryActiveHelp,
    };

String goalLabel(AppLocalizations l10n, Goal goal) => switch (goal) {
  Goal.lose => l10n.goalLose,
  Goal.maintain => l10n.goalMaintain,
  Goal.gain => l10n.goalGain,
};
