import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In es, this message translates to:
  /// **'Nutri AI'**
  String get appTitle;

  /// No description provided for @retry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get save;

  /// No description provided for @add.
  ///
  /// In es, this message translates to:
  /// **'Agregar'**
  String get add;

  /// No description provided for @done.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get done;

  /// No description provided for @next.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get next;

  /// No description provided for @back.
  ///
  /// In es, this message translates to:
  /// **'Atrás'**
  String get back;

  /// No description provided for @undo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get undo;

  /// No description provided for @close.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get close;

  /// No description provided for @loading.
  ///
  /// In es, this message translates to:
  /// **'Cargando…'**
  String get loading;

  /// No description provided for @errorNetwork.
  ///
  /// In es, this message translates to:
  /// **'No pudimos conectarnos. Revisá tu conexión e intentá de nuevo.'**
  String get errorNetwork;

  /// No description provided for @errorSessionExpired.
  ///
  /// In es, this message translates to:
  /// **'Tu sesión expiró. Volvé a ingresar.'**
  String get errorSessionExpired;

  /// No description provided for @errorValidation.
  ///
  /// In es, this message translates to:
  /// **'Revisá los datos ingresados.'**
  String get errorValidation;

  /// No description provided for @errorNotFound.
  ///
  /// In es, this message translates to:
  /// **'No encontramos lo que buscabas.'**
  String get errorNotFound;

  /// No description provided for @errorServer.
  ///
  /// In es, this message translates to:
  /// **'Tuvimos un problema de nuestro lado. Probá de nuevo en unos minutos.'**
  String get errorServer;

  /// No description provided for @errorUnknown.
  ///
  /// In es, this message translates to:
  /// **'Algo salió mal. Intentá de nuevo.'**
  String get errorUnknown;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In es, this message translates to:
  /// **'Email o contraseña incorrectos.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorEmailTaken.
  ///
  /// In es, this message translates to:
  /// **'Ya existe una cuenta con ese email.'**
  String get errorEmailTaken;

  /// No description provided for @errorUnderage.
  ///
  /// In es, this message translates to:
  /// **'Nutri AI está disponible solo para personas de 18 años o más.'**
  String get errorUnderage;

  /// No description provided for @welcomeTitle.
  ///
  /// In es, this message translates to:
  /// **'Comé con calma,\nregistrá con claridad'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Tu diario de alimentación y bienestar, sin culpas ni juicios.'**
  String get welcomeSubtitle;

  /// No description provided for @welcomeCreateAccount.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get welcomeCreateAccount;

  /// No description provided for @welcomeLogin.
  ///
  /// In es, this message translates to:
  /// **'Ya tengo cuenta'**
  String get welcomeLogin;

  /// No description provided for @wellnessDisclaimer.
  ///
  /// In es, this message translates to:
  /// **'Nutri AI es una herramienta de bienestar general. No brinda diagnóstico ni tratamiento y no reemplaza el consejo de profesionales de la salud.'**
  String get wellnessDisclaimer;

  /// No description provided for @emailLabel.
  ///
  /// In es, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get passwordLabel;

  /// No description provided for @displayNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre (opcional)'**
  String get displayNameLabel;

  /// No description provided for @loginTitle.
  ///
  /// In es, this message translates to:
  /// **'Ingresar'**
  String get loginTitle;

  /// No description provided for @loginButton.
  ///
  /// In es, this message translates to:
  /// **'Ingresar'**
  String get loginButton;

  /// No description provided for @registerTitle.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get registerTitle;

  /// No description provided for @registerButton.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get registerButton;

  /// No description provided for @emailRequired.
  ///
  /// In es, this message translates to:
  /// **'Ingresá tu email'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In es, this message translates to:
  /// **'Ingresá un email válido'**
  String get emailInvalid;

  /// No description provided for @passwordRequired.
  ///
  /// In es, this message translates to:
  /// **'Ingresá tu contraseña'**
  String get passwordRequired;

  /// No description provided for @passwordTooShort.
  ///
  /// In es, this message translates to:
  /// **'La contraseña debe tener al menos 10 caracteres'**
  String get passwordTooShort;

  /// No description provided for @confirmAdultLabel.
  ///
  /// In es, this message translates to:
  /// **'Confirmo que tengo 18 años o más'**
  String get confirmAdultLabel;

  /// No description provided for @confirmAdultRequired.
  ///
  /// In es, this message translates to:
  /// **'Necesitás confirmar que tenés 18 años o más'**
  String get confirmAdultRequired;

  /// No description provided for @acceptTermsLabel.
  ///
  /// In es, this message translates to:
  /// **'Acepto los términos y la política de privacidad'**
  String get acceptTermsLabel;

  /// No description provided for @acceptTermsRequired.
  ///
  /// In es, this message translates to:
  /// **'Necesitás aceptar los términos para continuar'**
  String get acceptTermsRequired;

  /// No description provided for @noAccountCta.
  ///
  /// In es, this message translates to:
  /// **'¿No tenés cuenta? Creala'**
  String get noAccountCta;

  /// No description provided for @haveAccountCta.
  ///
  /// In es, this message translates to:
  /// **'¿Ya tenés cuenta? Ingresá'**
  String get haveAccountCta;

  /// No description provided for @showPassword.
  ///
  /// In es, this message translates to:
  /// **'Mostrar contraseña'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In es, this message translates to:
  /// **'Ocultar contraseña'**
  String get hidePassword;

  /// No description provided for @onboardingTitle.
  ///
  /// In es, this message translates to:
  /// **'Contanos sobre vos'**
  String get onboardingTitle;

  /// No description provided for @onboardingStepOf.
  ///
  /// In es, this message translates to:
  /// **'Paso {current} de {total}'**
  String onboardingStepOf(String current, String total);

  /// No description provided for @birthDateTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Cuándo naciste?'**
  String get birthDateTitle;

  /// No description provided for @birthDateSelect.
  ///
  /// In es, this message translates to:
  /// **'Elegir fecha'**
  String get birthDateSelect;

  /// No description provided for @birthDateRequired.
  ///
  /// In es, this message translates to:
  /// **'Elegí tu fecha de nacimiento'**
  String get birthDateRequired;

  /// No description provided for @sexTitle.
  ///
  /// In es, this message translates to:
  /// **'Sexo biológico'**
  String get sexTitle;

  /// No description provided for @sexHelp.
  ///
  /// In es, this message translates to:
  /// **'Lo usamos solo para estimar tu gasto de energía.'**
  String get sexHelp;

  /// No description provided for @sexFemale.
  ///
  /// In es, this message translates to:
  /// **'Femenino'**
  String get sexFemale;

  /// No description provided for @sexMale.
  ///
  /// In es, this message translates to:
  /// **'Masculino'**
  String get sexMale;

  /// No description provided for @bodyTitle.
  ///
  /// In es, this message translates to:
  /// **'Altura y peso'**
  String get bodyTitle;

  /// No description provided for @heightLabel.
  ///
  /// In es, this message translates to:
  /// **'Altura (cm)'**
  String get heightLabel;

  /// No description provided for @weightLabel.
  ///
  /// In es, this message translates to:
  /// **'Peso (kg)'**
  String get weightLabel;

  /// No description provided for @heightRange.
  ///
  /// In es, this message translates to:
  /// **'Ingresá una altura entre 120 y 230 cm'**
  String get heightRange;

  /// No description provided for @weightRange.
  ///
  /// In es, this message translates to:
  /// **'Ingresá un peso entre 35 y 300 kg'**
  String get weightRange;

  /// No description provided for @activityTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Qué tan activo es tu día a día?'**
  String get activityTitle;

  /// No description provided for @activitySedentary.
  ///
  /// In es, this message translates to:
  /// **'Sedentario'**
  String get activitySedentary;

  /// No description provided for @activitySedentaryHelp.
  ///
  /// In es, this message translates to:
  /// **'Poco movimiento, mayormente sentado'**
  String get activitySedentaryHelp;

  /// No description provided for @activityLight.
  ///
  /// In es, this message translates to:
  /// **'Liviano'**
  String get activityLight;

  /// No description provided for @activityLightHelp.
  ///
  /// In es, this message translates to:
  /// **'Caminatas o ejercicio suave 1–3 días'**
  String get activityLightHelp;

  /// No description provided for @activityModerate.
  ///
  /// In es, this message translates to:
  /// **'Moderado'**
  String get activityModerate;

  /// No description provided for @activityModerateHelp.
  ///
  /// In es, this message translates to:
  /// **'Ejercicio moderado 3–5 días'**
  String get activityModerateHelp;

  /// No description provided for @activityActive.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get activityActive;

  /// No description provided for @activityActiveHelp.
  ///
  /// In es, this message translates to:
  /// **'Ejercicio intenso 6–7 días'**
  String get activityActiveHelp;

  /// No description provided for @activityVeryActive.
  ///
  /// In es, this message translates to:
  /// **'Muy activo'**
  String get activityVeryActive;

  /// No description provided for @activityVeryActiveHelp.
  ///
  /// In es, this message translates to:
  /// **'Trabajo físico o entrenamiento diario exigente'**
  String get activityVeryActiveHelp;

  /// No description provided for @goalTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Cuál es tu objetivo?'**
  String get goalTitle;

  /// No description provided for @goalLose.
  ///
  /// In es, this message translates to:
  /// **'Bajar de peso'**
  String get goalLose;

  /// No description provided for @goalMaintain.
  ///
  /// In es, this message translates to:
  /// **'Mantener mi peso'**
  String get goalMaintain;

  /// No description provided for @goalGain.
  ///
  /// In es, this message translates to:
  /// **'Subir de peso'**
  String get goalGain;

  /// No description provided for @rateTitle.
  ///
  /// In es, this message translates to:
  /// **'Ritmo semanal'**
  String get rateTitle;

  /// No description provided for @rateNone.
  ///
  /// In es, this message translates to:
  /// **'Sin cambio de peso (0 kg)'**
  String get rateNone;

  /// No description provided for @rateKg.
  ///
  /// In es, this message translates to:
  /// **'{rate} kg por semana'**
  String rateKg(String rate);

  /// No description provided for @rateHelp.
  ///
  /// In es, this message translates to:
  /// **'Un ritmo gradual suele ser más fácil de sostener.'**
  String get rateHelp;

  /// No description provided for @reviewTitle.
  ///
  /// In es, this message translates to:
  /// **'Revisá tus datos'**
  String get reviewTitle;

  /// No description provided for @timezoneLabel.
  ///
  /// In es, this message translates to:
  /// **'Zona horaria'**
  String get timezoneLabel;

  /// No description provided for @calculateTargets.
  ///
  /// In es, this message translates to:
  /// **'Calcular mis objetivos'**
  String get calculateTargets;

  /// No description provided for @resultTitle.
  ///
  /// In es, this message translates to:
  /// **'Tus objetivos diarios'**
  String get resultTitle;

  /// No description provided for @resultSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Son una referencia orientativa calculada a partir de tus datos.'**
  String get resultSubtitle;

  /// No description provided for @minimumAppliedNote.
  ///
  /// In es, this message translates to:
  /// **'Aplicamos un mínimo de energía para cuidarte.'**
  String get minimumAppliedNote;

  /// No description provided for @start.
  ///
  /// In es, this message translates to:
  /// **'Empezar'**
  String get start;

  /// No description provided for @warningLowBmi.
  ///
  /// In es, this message translates to:
  /// **'Por tu peso actual, ajustamos el objetivo a mantener. Cuidarte también es eso.'**
  String get warningLowBmi;

  /// No description provided for @warningRateClamped.
  ///
  /// In es, this message translates to:
  /// **'Ajustamos el ritmo semanal a uno más gradual y sostenible.'**
  String get warningRateClamped;

  /// No description provided for @warningEnergyFloor.
  ///
  /// In es, this message translates to:
  /// **'Tu objetivo de energía se ajustó a un mínimo recomendado.'**
  String get warningEnergyFloor;

  /// No description provided for @warningConsultProfessional.
  ///
  /// In es, this message translates to:
  /// **'Te sugerimos conversar con un profesional de la salud para que te acompañe en tu objetivo.'**
  String get warningConsultProfessional;

  /// No description provided for @warningGeneric.
  ///
  /// In es, this message translates to:
  /// **'Revisamos tus datos y ajustamos algunos valores.'**
  String get warningGeneric;

  /// No description provided for @today.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get yesterday;

  /// No description provided for @previousDay.
  ///
  /// In es, this message translates to:
  /// **'Día anterior'**
  String get previousDay;

  /// No description provided for @nextDay.
  ///
  /// In es, this message translates to:
  /// **'Día siguiente'**
  String get nextDay;

  /// No description provided for @goToToday.
  ///
  /// In es, this message translates to:
  /// **'Ir a hoy'**
  String get goToToday;

  /// No description provided for @energy.
  ///
  /// In es, this message translates to:
  /// **'Energía'**
  String get energy;

  /// No description provided for @kcalUnit.
  ///
  /// In es, this message translates to:
  /// **'kcal'**
  String get kcalUnit;

  /// No description provided for @consumedOf.
  ///
  /// In es, this message translates to:
  /// **'de {target} kcal'**
  String consumedOf(String target);

  /// No description provided for @remainingKcal.
  ///
  /// In es, this message translates to:
  /// **'Quedan {value} kcal'**
  String remainingKcal(String value);

  /// No description provided for @overTargetKcal.
  ///
  /// In es, this message translates to:
  /// **'{value} kcal sobre el objetivo'**
  String overTargetKcal(String value);

  /// No description provided for @noTarget.
  ///
  /// In es, this message translates to:
  /// **'Sin objetivo definido'**
  String get noTarget;

  /// No description provided for @energyRingSemantics.
  ///
  /// In es, this message translates to:
  /// **'Energía consumida: {consumed} de {target} kilocalorías. {status}'**
  String energyRingSemantics(String consumed, String target, String status);

  /// No description provided for @macrosTitle.
  ///
  /// In es, this message translates to:
  /// **'Nutrientes'**
  String get macrosTitle;

  /// No description provided for @protein.
  ///
  /// In es, this message translates to:
  /// **'Proteínas'**
  String get protein;

  /// No description provided for @carbs.
  ///
  /// In es, this message translates to:
  /// **'Carbohidratos'**
  String get carbs;

  /// No description provided for @fat.
  ///
  /// In es, this message translates to:
  /// **'Grasas'**
  String get fat;

  /// No description provided for @fiber.
  ///
  /// In es, this message translates to:
  /// **'Fibra'**
  String get fiber;

  /// No description provided for @sugar.
  ///
  /// In es, this message translates to:
  /// **'Azúcares'**
  String get sugar;

  /// No description provided for @saturatedFat.
  ///
  /// In es, this message translates to:
  /// **'Grasas saturadas'**
  String get saturatedFat;

  /// No description provided for @sodium.
  ///
  /// In es, this message translates to:
  /// **'Sodio'**
  String get sodium;

  /// No description provided for @macroValue.
  ///
  /// In es, this message translates to:
  /// **'{value} / {target} g'**
  String macroValue(String value, String target);

  /// No description provided for @macroValueNoTarget.
  ///
  /// In es, this message translates to:
  /// **'{value} g'**
  String macroValueNoTarget(String value);

  /// No description provided for @macroSemantics.
  ///
  /// In es, this message translates to:
  /// **'{name}: {value} de {target} gramos'**
  String macroSemantics(String name, String value, String target);

  /// No description provided for @incompleteDataHint.
  ///
  /// In es, this message translates to:
  /// **'Algunos alimentos no informan todos sus nutrientes; estos totales podrían ser algo mayores.'**
  String get incompleteDataHint;

  /// No description provided for @water.
  ///
  /// In es, this message translates to:
  /// **'Agua'**
  String get water;

  /// No description provided for @waterOf.
  ///
  /// In es, this message translates to:
  /// **'{total} de {target} ml'**
  String waterOf(String total, String target);

  /// No description provided for @waterTotal.
  ///
  /// In es, this message translates to:
  /// **'{total} ml'**
  String waterTotal(String total);

  /// No description provided for @addWaterAmount.
  ///
  /// In es, this message translates to:
  /// **'+{amount} ml'**
  String addWaterAmount(String amount);

  /// No description provided for @addWaterSemantics.
  ///
  /// In es, this message translates to:
  /// **'Agregar {amount} mililitros de agua'**
  String addWaterSemantics(String amount);

  /// No description provided for @waterAdded.
  ///
  /// In es, this message translates to:
  /// **'Sumaste {amount} ml de agua'**
  String waterAdded(String amount);

  /// No description provided for @breakfast.
  ///
  /// In es, this message translates to:
  /// **'Desayuno'**
  String get breakfast;

  /// No description provided for @lunch.
  ///
  /// In es, this message translates to:
  /// **'Almuerzo'**
  String get lunch;

  /// No description provided for @dinner.
  ///
  /// In es, this message translates to:
  /// **'Cena'**
  String get dinner;

  /// No description provided for @snack.
  ///
  /// In es, this message translates to:
  /// **'Colación'**
  String get snack;

  /// No description provided for @addFoodToMeal.
  ///
  /// In es, this message translates to:
  /// **'Agregar a {meal}'**
  String addFoodToMeal(String meal);

  /// No description provided for @mealEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no registraste nada.'**
  String get mealEmpty;

  /// No description provided for @dayEmptyHint.
  ///
  /// In es, this message translates to:
  /// **'Tu día está en blanco. Empezá por lo que quieras, sin presión.'**
  String get dayEmptyHint;

  /// No description provided for @offlineBanner.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Mostramos los últimos datos guardados.'**
  String get offlineBanner;

  /// No description provided for @offlineBannerNoData.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión.'**
  String get offlineBannerNoData;

  /// No description provided for @pendingSync.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 registro pendiente de sincronizar} other{{count} registros pendientes de sincronizar}}'**
  String pendingSync(int count);

  /// No description provided for @entryDeleted.
  ///
  /// In es, this message translates to:
  /// **'Registro eliminado'**
  String get entryDeleted;

  /// No description provided for @entryQueued.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: lo guardamos y se sincroniza al volver.'**
  String get entryQueued;

  /// No description provided for @entryPortion.
  ///
  /// In es, this message translates to:
  /// **'{quantity} × {portion} ({grams} g)'**
  String entryPortion(String quantity, String portion, String grams);

  /// No description provided for @entryGrams.
  ///
  /// In es, this message translates to:
  /// **'{grams} g'**
  String entryGrams(String grams);

  /// No description provided for @kcalValue.
  ///
  /// In es, this message translates to:
  /// **'{value} kcal'**
  String kcalValue(String value);

  /// No description provided for @editEntryHint.
  ///
  /// In es, this message translates to:
  /// **'Tocá para editar, deslizá para eliminar'**
  String get editEntryHint;

  /// No description provided for @navToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get navToday;

  /// No description provided for @navWeight.
  ///
  /// In es, this message translates to:
  /// **'Peso'**
  String get navWeight;

  /// No description provided for @navSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get navSettings;

  /// No description provided for @searchTitle.
  ///
  /// In es, this message translates to:
  /// **'Buscar alimento'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In es, this message translates to:
  /// **'Ej.: manzana, arroz, yogur'**
  String get searchHint;

  /// No description provided for @searchPrompt.
  ///
  /// In es, this message translates to:
  /// **'Escribí al menos 2 letras para buscar.'**
  String get searchPrompt;

  /// No description provided for @searchNoResults.
  ///
  /// In es, this message translates to:
  /// **'No encontramos resultados para “{query}”.'**
  String searchNoResults(String query);

  /// No description provided for @demoBadge.
  ///
  /// In es, this message translates to:
  /// **'Demo'**
  String get demoBadge;

  /// No description provided for @kcalPer100g.
  ///
  /// In es, this message translates to:
  /// **'{value} kcal / 100 g'**
  String kcalPer100g(String value);

  /// No description provided for @createCustomFood.
  ///
  /// In es, this message translates to:
  /// **'Crear alimento propio'**
  String get createCustomFood;

  /// No description provided for @loadMore.
  ///
  /// In es, this message translates to:
  /// **'Cargar más'**
  String get loadMore;

  /// No description provided for @clearSearch.
  ///
  /// In es, this message translates to:
  /// **'Borrar búsqueda'**
  String get clearSearch;

  /// No description provided for @nutrientsPer100g.
  ///
  /// In es, this message translates to:
  /// **'Nutrientes cada 100 g'**
  String get nutrientsPer100g;

  /// No description provided for @portionLabel.
  ///
  /// In es, this message translates to:
  /// **'Porción'**
  String get portionLabel;

  /// No description provided for @gramsOption.
  ///
  /// In es, this message translates to:
  /// **'Gramos'**
  String get gramsOption;

  /// No description provided for @quantityLabel.
  ///
  /// In es, this message translates to:
  /// **'Cantidad'**
  String get quantityLabel;

  /// No description provided for @gramsLabel.
  ///
  /// In es, this message translates to:
  /// **'Gramos'**
  String get gramsLabel;

  /// No description provided for @mealLabel.
  ///
  /// In es, this message translates to:
  /// **'Comida'**
  String get mealLabel;

  /// No description provided for @sourceLabel.
  ///
  /// In es, this message translates to:
  /// **'Fuente: {source}'**
  String sourceLabel(String source);

  /// No description provided for @addToDiary.
  ///
  /// In es, this message translates to:
  /// **'Agregar al diario'**
  String get addToDiary;

  /// No description provided for @addedTitle.
  ///
  /// In es, this message translates to:
  /// **'Agregado a {meal}'**
  String addedTitle(String meal);

  /// No description provided for @addedNutrients.
  ///
  /// In es, this message translates to:
  /// **'Calculado para {grams} g'**
  String addedNutrients(String grams);

  /// No description provided for @decrease.
  ///
  /// In es, this message translates to:
  /// **'Disminuir'**
  String get decrease;

  /// No description provided for @increase.
  ///
  /// In es, this message translates to:
  /// **'Aumentar'**
  String get increase;

  /// No description provided for @demoDataNote.
  ///
  /// In es, this message translates to:
  /// **'Datos sintéticos de demostración: no son valores reales de referencia.'**
  String get demoDataNote;

  /// No description provided for @gramsInvalid.
  ///
  /// In es, this message translates to:
  /// **'Ingresá una cantidad mayor a 0'**
  String get gramsInvalid;

  /// No description provided for @createFoodTitle.
  ///
  /// In es, this message translates to:
  /// **'Nuevo alimento'**
  String get createFoodTitle;

  /// No description provided for @foodNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get foodNameLabel;

  /// No description provided for @brandLabel.
  ///
  /// In es, this message translates to:
  /// **'Marca (opcional)'**
  String get brandLabel;

  /// No description provided for @per100gSection.
  ///
  /// In es, this message translates to:
  /// **'Valores cada 100 g'**
  String get per100gSection;

  /// No description provided for @optionalUnknownHint.
  ///
  /// In es, this message translates to:
  /// **'Dejá vacío lo que no sepas: lo mostraremos como desconocido.'**
  String get optionalUnknownHint;

  /// No description provided for @energyField.
  ///
  /// In es, this message translates to:
  /// **'Energía (kcal)'**
  String get energyField;

  /// No description provided for @proteinField.
  ///
  /// In es, this message translates to:
  /// **'Proteínas (g)'**
  String get proteinField;

  /// No description provided for @carbsField.
  ///
  /// In es, this message translates to:
  /// **'Carbohidratos (g)'**
  String get carbsField;

  /// No description provided for @fatField.
  ///
  /// In es, this message translates to:
  /// **'Grasas (g)'**
  String get fatField;

  /// No description provided for @fiberField.
  ///
  /// In es, this message translates to:
  /// **'Fibra (g)'**
  String get fiberField;

  /// No description provided for @sugarField.
  ///
  /// In es, this message translates to:
  /// **'Azúcares (g)'**
  String get sugarField;

  /// No description provided for @saturatedFatField.
  ///
  /// In es, this message translates to:
  /// **'Grasas saturadas (g)'**
  String get saturatedFatField;

  /// No description provided for @sodiumField.
  ///
  /// In es, this message translates to:
  /// **'Sodio (mg)'**
  String get sodiumField;

  /// No description provided for @portionSection.
  ///
  /// In es, this message translates to:
  /// **'Porción habitual (opcional)'**
  String get portionSection;

  /// No description provided for @portionNameField.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la porción'**
  String get portionNameField;

  /// No description provided for @portionGramsField.
  ///
  /// In es, this message translates to:
  /// **'Gramos de la porción'**
  String get portionGramsField;

  /// No description provided for @requiredField.
  ///
  /// In es, this message translates to:
  /// **'Campo obligatorio'**
  String get requiredField;

  /// No description provided for @invalidNumber.
  ///
  /// In es, this message translates to:
  /// **'Ingresá un número válido'**
  String get invalidNumber;

  /// No description provided for @createFoodButton.
  ///
  /// In es, this message translates to:
  /// **'Guardar alimento'**
  String get createFoodButton;

  /// No description provided for @editEntryTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar registro'**
  String get editEntryTitle;

  /// No description provided for @saveChanges.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get saveChanges;

  /// No description provided for @weightTitle.
  ///
  /// In es, this message translates to:
  /// **'Peso'**
  String get weightTitle;

  /// No description provided for @logTodayWeight.
  ///
  /// In es, this message translates to:
  /// **'Peso de hoy'**
  String get logTodayWeight;

  /// No description provided for @weightSaved.
  ///
  /// In es, this message translates to:
  /// **'Peso guardado'**
  String get weightSaved;

  /// No description provided for @recentWeights.
  ///
  /// In es, this message translates to:
  /// **'Registros recientes'**
  String get recentWeights;

  /// No description provided for @weightEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no registraste tu peso. Cuando quieras, empezá por hoy.'**
  String get weightEmpty;

  /// No description provided for @weightChartTitle.
  ///
  /// In es, this message translates to:
  /// **'Últimos 30 días'**
  String get weightChartTitle;

  /// No description provided for @weightChartSemantics.
  ///
  /// In es, this message translates to:
  /// **'Gráfico de peso: {count} registros, entre {min} y {max} kg'**
  String weightChartSemantics(int count, String min, String max);

  /// No description provided for @weightKgValue.
  ///
  /// In es, this message translates to:
  /// **'{value} kg'**
  String weightKgValue(String value);

  /// No description provided for @weightNote.
  ///
  /// In es, this message translates to:
  /// **'El peso varía día a día; mirá la tendencia, no un número aislado.'**
  String get weightNote;

  /// No description provided for @settingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settingsTitle;

  /// No description provided for @language.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In es, this message translates to:
  /// **'Según el sistema'**
  String get languageSystem;

  /// No description provided for @languageSpanish.
  ///
  /// In es, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// No description provided for @languageEnglish.
  ///
  /// In es, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @theme.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In es, this message translates to:
  /// **'Según el sistema'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get themeDark;

  /// No description provided for @preferences.
  ///
  /// In es, this message translates to:
  /// **'Preferencias'**
  String get preferences;

  /// No description provided for @haptics.
  ///
  /// In es, this message translates to:
  /// **'Vibración al agregar'**
  String get haptics;

  /// No description provided for @hapticsHelp.
  ///
  /// In es, this message translates to:
  /// **'Una vibración suave confirma cada registro.'**
  String get hapticsHelp;

  /// No description provided for @account.
  ///
  /// In es, this message translates to:
  /// **'Cuenta'**
  String get account;

  /// No description provided for @logout.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get logout;

  /// No description provided for @deleteAccount.
  ///
  /// In es, this message translates to:
  /// **'Eliminar cuenta'**
  String get deleteAccount;

  /// No description provided for @deleteAccountConfirmTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar tu cuenta?'**
  String get deleteAccountConfirmTitle;

  /// No description provided for @deleteAccountConfirmBody.
  ///
  /// In es, this message translates to:
  /// **'Se borrarán tu cuenta y todos tus datos de forma permanente. Esta acción no se puede deshacer.'**
  String get deleteAccountConfirmBody;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In es, this message translates to:
  /// **'Eliminar definitivamente'**
  String get deleteAccountConfirm;

  /// No description provided for @about.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get about;

  /// No description provided for @aboutBody.
  ///
  /// In es, this message translates to:
  /// **'Nutri AI te ayuda a registrar lo que comés y tomás, con información clara y sin juicios. Los objetivos y valores nutricionales son estimaciones orientativas calculadas por nuestro servidor; algunos alimentos no informan todos sus nutrientes y en ese caso los mostramos como desconocidos (—).'**
  String get aboutBody;

  /// No description provided for @disclaimerTitle.
  ///
  /// In es, this message translates to:
  /// **'Aviso de bienestar'**
  String get disclaimerTitle;

  /// No description provided for @signedInAs.
  ///
  /// In es, this message translates to:
  /// **'Sesión iniciada como {email}'**
  String signedInAs(String email);

  /// No description provided for @aiLogTitle.
  ///
  /// In es, this message translates to:
  /// **'Registrar con IA'**
  String get aiLogTitle;

  /// No description provided for @aiLogOpen.
  ///
  /// In es, this message translates to:
  /// **'Registrar con IA'**
  String get aiLogOpen;

  /// No description provided for @aiIntro.
  ///
  /// In es, this message translates to:
  /// **'Describí lo que comiste o sacá una foto. La IA sólo sugiere: vos elegís el alimento, ajustás los gramos y confirmás. Las calorías salen de la base de alimentos, no del modelo.'**
  String get aiIntro;

  /// No description provided for @aiTextLabel.
  ///
  /// In es, this message translates to:
  /// **'¿Qué comiste?'**
  String get aiTextLabel;

  /// No description provided for @aiTextHint.
  ///
  /// In es, this message translates to:
  /// **'Ej.: arroz con pollo y una ensalada'**
  String get aiTextHint;

  /// No description provided for @aiAnalyze.
  ///
  /// In es, this message translates to:
  /// **'Analizar'**
  String get aiAnalyze;

  /// No description provided for @aiTakePhoto.
  ///
  /// In es, this message translates to:
  /// **'Cámara'**
  String get aiTakePhoto;

  /// No description provided for @aiPickPhoto.
  ///
  /// In es, this message translates to:
  /// **'Galería'**
  String get aiPickPhoto;

  /// No description provided for @aiAnalyzing.
  ///
  /// In es, this message translates to:
  /// **'Analizando…'**
  String get aiAnalyzing;

  /// No description provided for @aiSimulatedTitle.
  ///
  /// In es, this message translates to:
  /// **'Resultado simulado'**
  String get aiSimulatedTitle;

  /// No description provided for @aiSimulatedBody.
  ///
  /// In es, this message translates to:
  /// **'No hay un proveedor de IA conectado: estas sugerencias son datos de demostración. Revisalas antes de registrar.'**
  String get aiSimulatedBody;

  /// No description provided for @aiWarningNoFood.
  ///
  /// In es, this message translates to:
  /// **'No detectamos comida. Probá con otra descripción o registrá manualmente.'**
  String get aiWarningNoFood;

  /// No description provided for @aiWarningHiddenFat.
  ///
  /// In es, this message translates to:
  /// **'Puede haber aceite, manteca o salsas que no se ven. Si los usaste, agregalos aparte.'**
  String get aiWarningHiddenFat;

  /// No description provided for @aiWarningLowQuality.
  ///
  /// In es, this message translates to:
  /// **'La imagen no es muy clara; las sugerencias pueden ser menos precisas.'**
  String get aiWarningLowQuality;

  /// No description provided for @aiConfidenceLow.
  ///
  /// In es, this message translates to:
  /// **'Confianza baja'**
  String get aiConfidenceLow;

  /// No description provided for @aiConfidenceMedium.
  ///
  /// In es, this message translates to:
  /// **'Confianza media'**
  String get aiConfidenceMedium;

  /// No description provided for @aiConfidenceHigh.
  ///
  /// In es, this message translates to:
  /// **'Confianza alta'**
  String get aiConfidenceHigh;

  /// No description provided for @aiRange.
  ///
  /// In es, this message translates to:
  /// **'Estimado: {min}–{max} g'**
  String aiRange(String min, String max);

  /// No description provided for @aiMatchLabel.
  ///
  /// In es, this message translates to:
  /// **'Alimento de la base'**
  String get aiMatchLabel;

  /// No description provided for @aiGramsLabel.
  ///
  /// In es, this message translates to:
  /// **'Gramos'**
  String get aiGramsLabel;

  /// No description provided for @aiGramsInvalid.
  ///
  /// In es, this message translates to:
  /// **'Ingresá entre 1 y 5000 g'**
  String get aiGramsInvalid;

  /// No description provided for @aiNoMatch.
  ///
  /// In es, this message translates to:
  /// **'No encontramos este alimento en la base.'**
  String get aiNoMatch;

  /// No description provided for @aiSearchManually.
  ///
  /// In es, this message translates to:
  /// **'Buscar manualmente'**
  String get aiSearchManually;

  /// No description provided for @aiInclude.
  ///
  /// In es, this message translates to:
  /// **'Incluir {label}'**
  String aiInclude(String label);

  /// No description provided for @aiConfirm.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Elegí al menos un ítem} =1{Registrar 1 ítem} other{Registrar {count} ítems}}'**
  String aiConfirm(int count);

  /// No description provided for @aiLogged.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Registramos 1 ítem.} other{Registramos {count} ítems.}}'**
  String aiLogged(int count);

  /// No description provided for @aiPartialFailure.
  ///
  /// In es, this message translates to:
  /// **'Se registraron {done} de {total}. Revisá los pendientes y volvé a intentar.'**
  String aiPartialFailure(int done, int total);

  /// No description provided for @aiPhotoUnavailable.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir la cámara o la galería.'**
  String get aiPhotoUnavailable;

  /// No description provided for @errorAiDailyLimit.
  ///
  /// In es, this message translates to:
  /// **'Llegaste al límite diario de análisis con IA. Podés seguir registrando manualmente.'**
  String get errorAiDailyLimit;

  /// No description provided for @errorAiUnavailable.
  ///
  /// In es, this message translates to:
  /// **'El análisis con IA no está disponible ahora. Registrá la comida manualmente.'**
  String get errorAiUnavailable;

  /// No description provided for @errorAiTimeout.
  ///
  /// In es, this message translates to:
  /// **'El análisis tardó demasiado. Probá de nuevo o registrá manualmente.'**
  String get errorAiTimeout;

  /// No description provided for @errorAiRefused.
  ///
  /// In es, this message translates to:
  /// **'Este contenido no se pudo analizar.'**
  String get errorAiRefused;

  /// No description provided for @errorUnsupportedImage.
  ///
  /// In es, this message translates to:
  /// **'Formato de imagen no admitido. Usá JPG, PNG o WebP de hasta 5 MB.'**
  String get errorUnsupportedImage;

  /// No description provided for @errorRateLimited.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Esperá un momento y volvé a probar.'**
  String get errorRateLimited;

  /// No description provided for @barcodeOpen.
  ///
  /// In es, this message translates to:
  /// **'Escanear código de barras'**
  String get barcodeOpen;

  /// No description provided for @barcodeTitle.
  ///
  /// In es, this message translates to:
  /// **'Escanear código'**
  String get barcodeTitle;

  /// No description provided for @barcodeHint.
  ///
  /// In es, this message translates to:
  /// **'Apuntá la cámara al código de barras del envase. Si no se lee, ingresalo a mano.'**
  String get barcodeHint;

  /// No description provided for @barcodeCameraSemantics.
  ///
  /// In es, this message translates to:
  /// **'Vista de la cámara para escanear códigos de barras'**
  String get barcodeCameraSemantics;

  /// No description provided for @barcodeCameraDenied.
  ///
  /// In es, this message translates to:
  /// **'Sin permiso de cámara. Podés habilitarlo en los ajustes del teléfono o ingresar el código a mano.'**
  String get barcodeCameraDenied;

  /// No description provided for @barcodeCameraUnavailable.
  ///
  /// In es, this message translates to:
  /// **'La cámara no está disponible. Ingresá el código a mano.'**
  String get barcodeCameraUnavailable;

  /// No description provided for @barcodeTorchOn.
  ///
  /// In es, this message translates to:
  /// **'Encender linterna'**
  String get barcodeTorchOn;

  /// No description provided for @barcodeTorchOff.
  ///
  /// In es, this message translates to:
  /// **'Apagar linterna'**
  String get barcodeTorchOff;

  /// No description provided for @barcodeManualLabel.
  ///
  /// In es, this message translates to:
  /// **'Código (8 a 14 dígitos)'**
  String get barcodeManualLabel;

  /// No description provided for @barcodeManualSubmit.
  ///
  /// In es, this message translates to:
  /// **'Buscar código'**
  String get barcodeManualSubmit;

  /// No description provided for @barcodeInvalidFormat.
  ///
  /// In es, this message translates to:
  /// **'Ingresá entre 8 y 14 dígitos.'**
  String get barcodeInvalidFormat;

  /// No description provided for @barcodeInvalidCheckDigit.
  ///
  /// In es, this message translates to:
  /// **'El código no es válido. Revisá los números.'**
  String get barcodeInvalidCheckDigit;

  /// No description provided for @barcodeLookingUp.
  ///
  /// In es, this message translates to:
  /// **'Buscando producto…'**
  String get barcodeLookingUp;

  /// No description provided for @barcodeCode.
  ///
  /// In es, this message translates to:
  /// **'Código {code}'**
  String barcodeCode(String code);

  /// No description provided for @barcodeNotFoundTitle.
  ///
  /// In es, this message translates to:
  /// **'No encontramos este producto'**
  String get barcodeNotFoundTitle;

  /// No description provided for @barcodeNotFoundBody.
  ///
  /// In es, this message translates to:
  /// **'Podés crearlo con los datos de la etiqueta; quedará guardado sólo para vos con este código.'**
  String get barcodeNotFoundBody;

  /// No description provided for @barcodeCreateFood.
  ///
  /// In es, this message translates to:
  /// **'Crear alimento con este código'**
  String get barcodeCreateFood;

  /// No description provided for @barcodeScanAgain.
  ///
  /// In es, this message translates to:
  /// **'Escanear otro'**
  String get barcodeScanAgain;

  /// No description provided for @barcodeLabel.
  ///
  /// In es, this message translates to:
  /// **'Código de barras'**
  String get barcodeLabel;

  /// No description provided for @barcodeSavedWithFood.
  ///
  /// In es, this message translates to:
  /// **'Se guarda con el alimento para encontrarlo la próxima vez.'**
  String get barcodeSavedWithFood;

  /// No description provided for @aiVoiceStart.
  ///
  /// In es, this message translates to:
  /// **'Dictar'**
  String get aiVoiceStart;

  /// No description provided for @aiVoiceStop.
  ///
  /// In es, this message translates to:
  /// **'Terminar dictado'**
  String get aiVoiceStop;

  /// No description provided for @aiVoiceListening.
  ///
  /// In es, this message translates to:
  /// **'Escuchando… decí lo que comiste. Tocá ■ para terminar.'**
  String get aiVoiceListening;

  /// No description provided for @aiVoicePrivacy.
  ///
  /// In es, this message translates to:
  /// **'El dictado usa el reconocimiento de voz de tu teléfono (puede procesarse en servidores de Apple o Google). Nutri AI sólo recibe el texto, que podés revisar antes de analizar.'**
  String get aiVoicePrivacy;

  /// No description provided for @aiVoiceUnavailable.
  ///
  /// In es, this message translates to:
  /// **'No pudimos usar el micrófono. Revisá el permiso en los ajustes del teléfono o escribí lo que comiste.'**
  String get aiVoiceUnavailable;

  /// No description provided for @aiVoiceError.
  ///
  /// In es, this message translates to:
  /// **'El dictado se interrumpió. Probá de nuevo o escribí lo que comiste.'**
  String get aiVoiceError;

  /// No description provided for @recipesOpen.
  ///
  /// In es, this message translates to:
  /// **'Mis recetas'**
  String get recipesOpen;

  /// No description provided for @recipesTitle.
  ///
  /// In es, this message translates to:
  /// **'Mis recetas'**
  String get recipesTitle;

  /// No description provided for @recipesEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no creaste recetas. Armá una con sus ingredientes y la calculamos por porción.'**
  String get recipesEmpty;

  /// No description provided for @recipeNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva receta'**
  String get recipeNew;

  /// No description provided for @recipeSummaryLine.
  ///
  /// In es, this message translates to:
  /// **'{servings, plural, =1{1 porción} other{{servings} porciones}} de {grams} g · {kcal} kcal por porción'**
  String recipeSummaryLine(int servings, String grams, String kcal);

  /// No description provided for @recipeEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar receta'**
  String get recipeEditTitle;

  /// No description provided for @recipeNewTitle.
  ///
  /// In es, this message translates to:
  /// **'Nueva receta'**
  String get recipeNewTitle;

  /// No description provided for @recipeNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la receta'**
  String get recipeNameLabel;

  /// No description provided for @recipeServingsLabel.
  ///
  /// In es, this message translates to:
  /// **'Porciones que rinde'**
  String get recipeServingsLabel;

  /// No description provided for @recipeServingsDecrease.
  ///
  /// In es, this message translates to:
  /// **'Menos porciones'**
  String get recipeServingsDecrease;

  /// No description provided for @recipeServingsIncrease.
  ///
  /// In es, this message translates to:
  /// **'Más porciones'**
  String get recipeServingsIncrease;

  /// No description provided for @recipeCookedWeightLabel.
  ///
  /// In es, this message translates to:
  /// **'Peso final cocido (opcional, g)'**
  String get recipeCookedWeightLabel;

  /// No description provided for @recipeCookedWeightHelp.
  ///
  /// In es, this message translates to:
  /// **'Si pesás la preparación terminada, el cálculo por porción es más preciso (el agua que se evapora o absorbe cambia el peso).'**
  String get recipeCookedWeightHelp;

  /// No description provided for @recipeIngredientsSection.
  ///
  /// In es, this message translates to:
  /// **'Ingredientes'**
  String get recipeIngredientsSection;

  /// No description provided for @recipeIngredientsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Agregá al menos un ingrediente.'**
  String get recipeIngredientsEmpty;

  /// No description provided for @recipeAddIngredient.
  ///
  /// In es, this message translates to:
  /// **'Agregar ingrediente'**
  String get recipeAddIngredient;

  /// No description provided for @recipeRemoveIngredient.
  ///
  /// In es, this message translates to:
  /// **'Quitar {name}'**
  String recipeRemoveIngredient(String name);

  /// No description provided for @recipeIngredientGrams.
  ///
  /// In es, this message translates to:
  /// **'Gramos'**
  String get recipeIngredientGrams;

  /// No description provided for @recipeGramsInvalid.
  ///
  /// In es, this message translates to:
  /// **'Entre 0,01 y 5000 g'**
  String get recipeGramsInvalid;

  /// No description provided for @recipeWeightInvalid.
  ///
  /// In es, this message translates to:
  /// **'Entre 1 y 20000 g'**
  String get recipeWeightInvalid;

  /// No description provided for @recipeSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar receta'**
  String get recipeSave;

  /// No description provided for @recipeSaved.
  ///
  /// In es, this message translates to:
  /// **'Receta guardada.'**
  String get recipeSaved;

  /// No description provided for @recipeDiscardTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Descartar cambios?'**
  String get recipeDiscardTitle;

  /// No description provided for @recipeDiscard.
  ///
  /// In es, this message translates to:
  /// **'Descartar'**
  String get recipeDiscard;

  /// No description provided for @ingredientPickerTitle.
  ///
  /// In es, this message translates to:
  /// **'Elegí un ingrediente'**
  String get ingredientPickerTitle;

  /// No description provided for @ingredientPickerHint.
  ///
  /// In es, this message translates to:
  /// **'Buscá un alimento (las recetas no pueden ser ingredientes)'**
  String get ingredientPickerHint;

  /// No description provided for @recipeYield.
  ///
  /// In es, this message translates to:
  /// **'Rinde {servings, plural, =1{1 porción} other{{servings} porciones}} de {grams} g'**
  String recipeYield(int servings, String grams);

  /// No description provided for @recipeWeights.
  ///
  /// In es, this message translates to:
  /// **'Ingredientes crudos: {raw} g · Peso final: {finalWeight} g'**
  String recipeWeights(String raw, String finalWeight);

  /// No description provided for @recipeWeightCooked.
  ///
  /// In es, this message translates to:
  /// **'pesado cocido'**
  String get recipeWeightCooked;

  /// No description provided for @recipeWeightRaw.
  ///
  /// In es, this message translates to:
  /// **'suma de crudos'**
  String get recipeWeightRaw;

  /// No description provided for @recipeIncomplete.
  ///
  /// In es, this message translates to:
  /// **'Algún ingrediente no informa {nutrients}. Lo mostramos como desconocido (—) para no subestimar; podés reemplazar ese ingrediente.'**
  String recipeIncomplete(String nutrients);

  /// No description provided for @recipePerPortion.
  ///
  /// In es, this message translates to:
  /// **'Por porción ({grams} g)'**
  String recipePerPortion(String grams);

  /// No description provided for @recipePer100g.
  ///
  /// In es, this message translates to:
  /// **'Por 100 g'**
  String get recipePer100g;

  /// No description provided for @recipeIngredientLine.
  ///
  /// In es, this message translates to:
  /// **'{grams} g · {kcal} kcal'**
  String recipeIngredientLine(String grams, String kcal);

  /// No description provided for @recipeLogQuantity.
  ///
  /// In es, this message translates to:
  /// **'{quantity} porciones'**
  String recipeLogQuantity(String quantity);

  /// No description provided for @recipeLogButton.
  ///
  /// In es, this message translates to:
  /// **'Registrar en {meal}'**
  String recipeLogButton(String meal);

  /// No description provided for @recipeLogged.
  ///
  /// In es, this message translates to:
  /// **'Registramos tu receta.'**
  String get recipeLogged;

  /// No description provided for @recipeEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get recipeEdit;

  /// No description provided for @recipeDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar receta'**
  String get recipeDelete;

  /// No description provided for @recipeDeleteConfirmTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar esta receta?'**
  String get recipeDeleteConfirmTitle;

  /// No description provided for @recipeDeleteConfirmBody.
  ///
  /// In es, this message translates to:
  /// **'Lo que ya registraste en tu diario se conserva.'**
  String get recipeDeleteConfirmBody;

  /// No description provided for @recipeDeleted.
  ///
  /// In es, this message translates to:
  /// **'Receta eliminada.'**
  String get recipeDeleted;

  /// No description provided for @recipeCalcNote.
  ///
  /// In es, this message translates to:
  /// **'Calculado en nuestro servidor con los datos de cada ingrediente. Es una estimación orientativa.'**
  String get recipeCalcNote;

  /// No description provided for @errorYieldOutOfRange.
  ///
  /// In es, this message translates to:
  /// **'El peso final no es coherente con los ingredientes (debe estar entre 0,1 y 4 veces el peso crudo). Revisalo o dejalo vacío.'**
  String get errorYieldOutOfRange;

  /// No description provided for @errorNestedRecipe.
  ///
  /// In es, this message translates to:
  /// **'Una receta no puede tener otra receta como ingrediente.'**
  String get errorNestedRecipe;

  /// No description provided for @errorIngredientNotFound.
  ///
  /// In es, this message translates to:
  /// **'Algún ingrediente ya no está disponible. Quitalo y volvé a intentar.'**
  String get errorIngredientNotFound;

  /// No description provided for @errorRecipeTooLarge.
  ///
  /// In es, this message translates to:
  /// **'La receta supera los 20 kg de ingredientes.'**
  String get errorRecipeTooLarge;

  /// No description provided for @shoppingTitle.
  ///
  /// In es, this message translates to:
  /// **'Lista de compras'**
  String get shoppingTitle;

  /// No description provided for @shoppingAddLabel.
  ///
  /// In es, this message translates to:
  /// **'Agregar algo a la lista'**
  String get shoppingAddLabel;

  /// No description provided for @shoppingAdd.
  ///
  /// In es, this message translates to:
  /// **'Agregar'**
  String get shoppingAdd;

  /// No description provided for @shoppingLabelRequired.
  ///
  /// In es, this message translates to:
  /// **'Escribí qué querés comprar.'**
  String get shoppingLabelRequired;

  /// No description provided for @shoppingEmpty.
  ///
  /// In es, this message translates to:
  /// **'Tu lista está vacía. Agregá productos a mano o sumá los ingredientes de tus recetas.'**
  String get shoppingEmpty;

  /// No description provided for @shoppingPendingSection.
  ///
  /// In es, this message translates to:
  /// **'Para comprar'**
  String get shoppingPendingSection;

  /// No description provided for @shoppingCheckedSection.
  ///
  /// In es, this message translates to:
  /// **'Comprado'**
  String get shoppingCheckedSection;

  /// No description provided for @shoppingClearChecked.
  ///
  /// In es, this message translates to:
  /// **'Quitar comprados'**
  String get shoppingClearChecked;

  /// No description provided for @shoppingClearCheckedConfirm.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{¿Quitar 1 producto comprado de la lista?} other{¿Quitar {count} productos comprados de la lista?}}'**
  String shoppingClearCheckedConfirm(int count);

  /// No description provided for @shoppingRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get shoppingRemove;

  /// No description provided for @shoppingItemRemoved.
  ///
  /// In es, this message translates to:
  /// **'Quitado de la lista.'**
  String get shoppingItemRemoved;

  /// No description provided for @shoppingEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar producto'**
  String get shoppingEditTitle;

  /// No description provided for @shoppingLabelField.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get shoppingLabelField;

  /// No description provided for @shoppingGramsField.
  ///
  /// In es, this message translates to:
  /// **'Cantidad en gramos (opcional)'**
  String get shoppingGramsField;

  /// No description provided for @shoppingGramsInvalid.
  ///
  /// In es, this message translates to:
  /// **'Ingresá una cantidad entre 0,01 y 100.000 g, o dejala vacía.'**
  String get shoppingGramsInvalid;

  /// No description provided for @shoppingGramsValue.
  ///
  /// In es, this message translates to:
  /// **'{grams} g'**
  String shoppingGramsValue(String grams);

  /// No description provided for @shoppingPending.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 cambio sin sincronizar} other{{count} cambios sin sincronizar}}'**
  String shoppingPending(int count);

  /// No description provided for @shoppingOffline.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: ves tu copia local. Tus cambios se guardan y se sincronizan al volver.'**
  String get shoppingOffline;

  /// No description provided for @shoppingNoData.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Abrí la lista con internet al menos una vez, o agregá productos ahora.'**
  String get shoppingNoData;

  /// No description provided for @shoppingDropped.
  ///
  /// In es, this message translates to:
  /// **'Algunos cambios no se pudieron guardar en el servidor y se descartaron.'**
  String get shoppingDropped;

  /// No description provided for @shoppingFromRecipes.
  ///
  /// In es, this message translates to:
  /// **'Sumar recetas'**
  String get shoppingFromRecipes;

  /// No description provided for @shoppingFromRecipesTitle.
  ///
  /// In es, this message translates to:
  /// **'Sumar ingredientes de recetas'**
  String get shoppingFromRecipesTitle;

  /// No description provided for @shoppingFromRecipesHint.
  ///
  /// In es, this message translates to:
  /// **'Elegí cuántas porciones vas a preparar. Sumamos los gramos de cada ingrediente; si ya está en la lista sin comprar, se suman ahí.'**
  String get shoppingFromRecipesHint;

  /// No description provided for @shoppingFromRecipesSubmit.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Elegí al menos una receta} =1{Agregar 1 receta} other{Agregar {count} recetas}}'**
  String shoppingFromRecipesSubmit(int count);

  /// No description provided for @shoppingFromRecipesDone.
  ///
  /// In es, this message translates to:
  /// **'Agregamos los ingredientes a tu lista.'**
  String get shoppingFromRecipesDone;

  /// No description provided for @shoppingNeedsConnection.
  ///
  /// In es, this message translates to:
  /// **'Para sumar recetas necesitás conexión.'**
  String get shoppingNeedsConnection;

  /// No description provided for @shoppingNoRecipes.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tenés recetas.'**
  String get shoppingNoRecipes;

  /// No description provided for @shoppingServings.
  ///
  /// In es, this message translates to:
  /// **'{servings} porciones'**
  String shoppingServings(String servings);

  /// No description provided for @shoppingView.
  ///
  /// In es, this message translates to:
  /// **'Ver lista'**
  String get shoppingView;

  /// No description provided for @recipeAddToShopping.
  ///
  /// In es, this message translates to:
  /// **'Agregar ingredientes a la lista de compras'**
  String get recipeAddToShopping;

  /// No description provided for @errorListFull.
  ///
  /// In es, this message translates to:
  /// **'Tu lista llegó al máximo de 300 productos. Quitá algunos para seguir.'**
  String get errorListFull;

  /// No description provided for @navPlan.
  ///
  /// In es, this message translates to:
  /// **'Plan'**
  String get navPlan;

  /// No description provided for @planTitle.
  ///
  /// In es, this message translates to:
  /// **'Plan semanal'**
  String get planTitle;

  /// No description provided for @planPreviousWeek.
  ///
  /// In es, this message translates to:
  /// **'Semana anterior'**
  String get planPreviousWeek;

  /// No description provided for @planNextWeek.
  ///
  /// In es, this message translates to:
  /// **'Semana siguiente'**
  String get planNextWeek;

  /// No description provided for @planThisWeek.
  ///
  /// In es, this message translates to:
  /// **'Ir a esta semana'**
  String get planThisWeek;

  /// No description provided for @planWeekRange.
  ///
  /// In es, this message translates to:
  /// **'{from} – {to}'**
  String planWeekRange(String from, String to);

  /// No description provided for @planDayKcal.
  ///
  /// In es, this message translates to:
  /// **'{kcal} kcal'**
  String planDayKcal(String kcal);

  /// No description provided for @planDayKcalOfTarget.
  ///
  /// In es, this message translates to:
  /// **'{kcal} de {target} kcal'**
  String planDayKcalOfTarget(String kcal, String target);

  /// No description provided for @planDayIncomplete.
  ///
  /// In es, this message translates to:
  /// **'Algunos alimentos no informan calorías: el total puede ser mayor.'**
  String get planDayIncomplete;

  /// No description provided for @planToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get planToday;

  /// No description provided for @planEmptyDay.
  ///
  /// In es, this message translates to:
  /// **'Nada planificado.'**
  String get planEmptyDay;

  /// No description provided for @planAdd.
  ///
  /// In es, this message translates to:
  /// **'Agregar'**
  String get planAdd;

  /// No description provided for @planAddSemantics.
  ///
  /// In es, this message translates to:
  /// **'Agregar al plan del {date}'**
  String planAddSemantics(String date);

  /// No description provided for @planLog.
  ///
  /// In es, this message translates to:
  /// **'Registrar en el diario'**
  String get planLog;

  /// No description provided for @planLogged.
  ///
  /// In es, this message translates to:
  /// **'Registrado'**
  String get planLogged;

  /// No description provided for @planLoggedMessage.
  ///
  /// In es, this message translates to:
  /// **'Lo registramos en tu diario.'**
  String get planLoggedMessage;

  /// No description provided for @planEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get planEdit;

  /// No description provided for @planRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar del plan'**
  String get planRemove;

  /// No description provided for @planRemoved.
  ///
  /// In es, this message translates to:
  /// **'Quitado del plan.'**
  String get planRemoved;

  /// No description provided for @planActions.
  ///
  /// In es, this message translates to:
  /// **'Acciones de {food}'**
  String planActions(String food);

  /// No description provided for @planEditorNew.
  ///
  /// In es, this message translates to:
  /// **'Planificar comida'**
  String get planEditorNew;

  /// No description provided for @planEditorEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar ítem del plan'**
  String get planEditorEdit;

  /// No description provided for @planMealField.
  ///
  /// In es, this message translates to:
  /// **'Comida'**
  String get planMealField;

  /// No description provided for @planAmountPortion.
  ///
  /// In es, this message translates to:
  /// **'Porción'**
  String get planAmountPortion;

  /// No description provided for @planAmountGrams.
  ///
  /// In es, this message translates to:
  /// **'Gramos'**
  String get planAmountGrams;

  /// No description provided for @planGramsField.
  ///
  /// In es, this message translates to:
  /// **'Cantidad en gramos'**
  String get planGramsField;

  /// No description provided for @planGramsInvalid.
  ///
  /// In es, this message translates to:
  /// **'Ingresá una cantidad entre 0,01 y 5000 g.'**
  String get planGramsInvalid;

  /// No description provided for @planQuantityDecrease.
  ///
  /// In es, this message translates to:
  /// **'Menos'**
  String get planQuantityDecrease;

  /// No description provided for @planQuantityIncrease.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get planQuantityIncrease;

  /// No description provided for @planPortionAmount.
  ///
  /// In es, this message translates to:
  /// **'{quantity} × {portion} ({grams} g)'**
  String planPortionAmount(String quantity, String portion, String grams);

  /// No description provided for @planGramsAmount.
  ///
  /// In es, this message translates to:
  /// **'{grams} g'**
  String planGramsAmount(String grams);

  /// No description provided for @planEntryKcal.
  ///
  /// In es, this message translates to:
  /// **'{kcal} kcal'**
  String planEntryKcal(String kcal);

  /// No description provided for @planToShopping.
  ///
  /// In es, this message translates to:
  /// **'Generar lista de compras'**
  String get planToShopping;

  /// No description provided for @planToShoppingBody.
  ///
  /// In es, this message translates to:
  /// **'Sumamos a tu lista de compras lo que necesitan los ítems de esta semana que todavía no registraste. Las recetas se convierten en sus ingredientes.'**
  String get planToShoppingBody;

  /// No description provided for @planToShoppingConfirm.
  ///
  /// In es, this message translates to:
  /// **'Generar'**
  String get planToShoppingConfirm;

  /// No description provided for @planToShoppingDone.
  ///
  /// In es, this message translates to:
  /// **'Agregamos lo planificado a tu lista de compras.'**
  String get planToShoppingDone;

  /// No description provided for @planCalcNote.
  ///
  /// In es, this message translates to:
  /// **'Cantidades y calorías calculadas en nuestro servidor con los datos actuales de cada alimento. Son estimaciones orientativas.'**
  String get planCalcNote;

  /// No description provided for @errorPlanEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay nada planificado sin registrar en esta semana.'**
  String get errorPlanEmpty;

  /// No description provided for @errorPlanDayFull.
  ///
  /// In es, this message translates to:
  /// **'Ese día ya tiene el máximo de 40 ítems.'**
  String get errorPlanDayFull;

  /// No description provided for @errorDateOutOfRange.
  ///
  /// In es, this message translates to:
  /// **'Esa fecha está fuera del rango permitido: hasta 31 días atrás (y, para el plan, hasta 120 días adelante).'**
  String get errorDateOutOfRange;

  /// No description provided for @habitsTitle.
  ///
  /// In es, this message translates to:
  /// **'Hábitos'**
  String get habitsTitle;

  /// No description provided for @habitsOpen.
  ///
  /// In es, this message translates to:
  /// **'Hábitos de la semana'**
  String get habitsOpen;

  /// No description provided for @habitsOpenSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Metas flexibles, sin rachas que se rompen.'**
  String get habitsOpenSubtitle;

  /// No description provided for @habitsChoose.
  ///
  /// In es, this message translates to:
  /// **'Elegir hábitos'**
  String get habitsChoose;

  /// No description provided for @habitsIntro.
  ///
  /// In es, this message translates to:
  /// **'Elegí pocos hábitos y cuántos días por semana. Cada semana empieza de cero: no hay rachas que se rompen ni días perdidos.'**
  String get habitsIntro;

  /// No description provided for @habitsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no elegiste hábitos.'**
  String get habitsEmpty;

  /// No description provided for @habitLogDay.
  ///
  /// In es, this message translates to:
  /// **'Registrar lo que como'**
  String get habitLogDay;

  /// No description provided for @habitLogDayHint.
  ///
  /// In es, this message translates to:
  /// **'Se marca solo cuando registrás algo en el diario.'**
  String get habitLogDayHint;

  /// No description provided for @habitWater.
  ///
  /// In es, this message translates to:
  /// **'Llegar a mi objetivo de agua'**
  String get habitWater;

  /// No description provided for @habitWaterHint.
  ///
  /// In es, this message translates to:
  /// **'Se marca solo con el agua que registrás.'**
  String get habitWaterHint;

  /// No description provided for @habitFiber.
  ///
  /// In es, this message translates to:
  /// **'Llegar a mi objetivo de fibra'**
  String get habitFiber;

  /// No description provided for @habitFiberHint.
  ///
  /// In es, this message translates to:
  /// **'Se marca solo con tu diario. Si un alimento no informa fibra, ese día queda «sin datos».'**
  String get habitFiberHint;

  /// No description provided for @habitVegetables.
  ///
  /// In es, this message translates to:
  /// **'Comer verduras'**
  String get habitVegetables;

  /// No description provided for @habitVegetablesHint.
  ///
  /// In es, this message translates to:
  /// **'Lo marcás vos tocando el día.'**
  String get habitVegetablesHint;

  /// No description provided for @habitMovement.
  ///
  /// In es, this message translates to:
  /// **'Moverme un rato'**
  String get habitMovement;

  /// No description provided for @habitMovementHint.
  ///
  /// In es, this message translates to:
  /// **'Lo marcás vos tocando el día.'**
  String get habitMovementHint;

  /// No description provided for @habitUnavailable.
  ///
  /// In es, this message translates to:
  /// **'Completá tu perfil para tener este objetivo.'**
  String get habitUnavailable;

  /// No description provided for @habitTargetDays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 día por semana} other{{count} días por semana}}'**
  String habitTargetDays(int count);

  /// No description provided for @habitTargetDecrease.
  ///
  /// In es, this message translates to:
  /// **'Menos días'**
  String get habitTargetDecrease;

  /// No description provided for @habitTargetIncrease.
  ///
  /// In es, this message translates to:
  /// **'Más días'**
  String get habitTargetIncrease;

  /// No description provided for @habitProgress.
  ///
  /// In es, this message translates to:
  /// **'{done} de {target} días'**
  String habitProgress(int done, int target);

  /// No description provided for @habitReached.
  ///
  /// In es, this message translates to:
  /// **'Meta de la semana cumplida. ¡Bien ahí!'**
  String get habitReached;

  /// No description provided for @habitInProgress.
  ///
  /// In es, this message translates to:
  /// **'Cada día que sumás cuenta.'**
  String get habitInProgress;

  /// No description provided for @habitPastWeek.
  ///
  /// In es, this message translates to:
  /// **'Esta semana sumaste {count, plural, =0{ningún día} =1{1 día} other{{count} días}}. La próxima empieza de cero.'**
  String habitPastWeek(int count);

  /// No description provided for @habitFutureWeek.
  ///
  /// In es, this message translates to:
  /// **'La semana todavía no empezó.'**
  String get habitFutureWeek;

  /// No description provided for @habitDayDone.
  ///
  /// In es, this message translates to:
  /// **'{day}: hecho'**
  String habitDayDone(String day);

  /// No description provided for @habitDayNotDone.
  ///
  /// In es, this message translates to:
  /// **'{day}: sin marcar'**
  String habitDayNotDone(String day);

  /// No description provided for @habitDayPending.
  ///
  /// In es, this message translates to:
  /// **'{day}: todavía podés'**
  String habitDayPending(String day);

  /// No description provided for @habitDayNoData.
  ///
  /// In es, this message translates to:
  /// **'{day}: sin datos'**
  String habitDayNoData(String day);

  /// No description provided for @habitDayUpcoming.
  ///
  /// In es, this message translates to:
  /// **'{day}: próximamente'**
  String habitDayUpcoming(String day);

  /// No description provided for @habitDayToggleHint.
  ///
  /// In es, this message translates to:
  /// **'Tocá para marcar o desmarcar'**
  String get habitDayToggleHint;

  /// No description provided for @reminders.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios'**
  String get reminders;

  /// No description provided for @remindersHelp.
  ///
  /// In es, this message translates to:
  /// **'Avisos suaves en este teléfono, sólo si los activás.'**
  String get remindersHelp;

  /// No description provided for @remindersTitle.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios'**
  String get remindersTitle;

  /// No description provided for @remindersIntro.
  ///
  /// In es, this message translates to:
  /// **'Activá sólo los que te sirvan. Se programan en este teléfono, sin enviar datos a ningún servidor, y si ya registraste esa comida o llegaste al agua del día, no te avisamos.'**
  String get remindersIntro;

  /// No description provided for @remindersPrivacy.
  ///
  /// In es, this message translates to:
  /// **'Los avisos no muestran calorías ni otros datos de salud, porque pueden verse con el teléfono bloqueado.'**
  String get remindersPrivacy;

  /// No description provided for @remindersInexact.
  ///
  /// In es, this message translates to:
  /// **'El sistema puede demorar el aviso unos minutos para cuidar la batería.'**
  String get remindersInexact;

  /// No description provided for @remindersPermissionDenied.
  ///
  /// In es, this message translates to:
  /// **'Para recibir recordatorios, permití las notificaciones de Nutri AI en los ajustes del teléfono.'**
  String get remindersPermissionDenied;

  /// No description provided for @remindersPermissionOff.
  ///
  /// In es, this message translates to:
  /// **'Las notificaciones de Nutri AI están desactivadas en el teléfono: los recordatorios no van a aparecer.'**
  String get remindersPermissionOff;

  /// No description provided for @remindersOpenSettings.
  ///
  /// In es, this message translates to:
  /// **'Abrir ajustes'**
  String get remindersOpenSettings;

  /// No description provided for @remindersChannelName.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios'**
  String get remindersChannelName;

  /// No description provided for @reminderBreakfast.
  ///
  /// In es, this message translates to:
  /// **'Desayuno'**
  String get reminderBreakfast;

  /// No description provided for @reminderLunch.
  ///
  /// In es, this message translates to:
  /// **'Almuerzo'**
  String get reminderLunch;

  /// No description provided for @reminderDinner.
  ///
  /// In es, this message translates to:
  /// **'Cena'**
  String get reminderDinner;

  /// No description provided for @reminderWater.
  ///
  /// In es, this message translates to:
  /// **'Agua'**
  String get reminderWater;

  /// No description provided for @reminderHabits.
  ///
  /// In es, this message translates to:
  /// **'Hábitos del día'**
  String get reminderHabits;

  /// No description provided for @reminderAt.
  ///
  /// In es, this message translates to:
  /// **'Todos los días a las {time}'**
  String reminderAt(String time);

  /// No description provided for @reminderChangeTime.
  ///
  /// In es, this message translates to:
  /// **'Cambiar horario de {name}'**
  String reminderChangeTime(String name);

  /// No description provided for @reminderBodyBreakfast.
  ///
  /// In es, this message translates to:
  /// **'Cuando puedas, ¿registramos el desayuno?'**
  String get reminderBodyBreakfast;

  /// No description provided for @reminderBodyLunch.
  ///
  /// In es, this message translates to:
  /// **'Cuando puedas, ¿registramos el almuerzo?'**
  String get reminderBodyLunch;

  /// No description provided for @reminderBodyDinner.
  ///
  /// In es, this message translates to:
  /// **'Cuando puedas, ¿registramos la cena?'**
  String get reminderBodyDinner;

  /// No description provided for @reminderBodyWater.
  ///
  /// In es, this message translates to:
  /// **'¿Un vaso de agua? Podés sumarlo en un toque.'**
  String get reminderBodyWater;

  /// No description provided for @reminderBodyHabits.
  ///
  /// In es, this message translates to:
  /// **'Si querés, marcá tus hábitos de hoy.'**
  String get reminderBodyHabits;

  /// No description provided for @navCoach.
  ///
  /// In es, this message translates to:
  /// **'Coach'**
  String get navCoach;

  /// No description provided for @coachTitle.
  ///
  /// In es, this message translates to:
  /// **'Coach'**
  String get coachTitle;

  /// No description provided for @coachIntro.
  ///
  /// In es, this message translates to:
  /// **'Te ayudo con ideas simples y hábitos a partir de tus registros de los últimos 7 días. No soy un profesional de la salud: no doy diagnósticos, dietas para enfermedades ni cifras de calorías.'**
  String get coachIntro;

  /// No description provided for @coachPrivacy.
  ///
  /// In es, this message translates to:
  /// **'Las conversaciones no se guardan y se borran al cerrar sesión.'**
  String get coachPrivacy;

  /// No description provided for @coachSimulated.
  ///
  /// In es, this message translates to:
  /// **'Modo demo: las respuestas son simuladas, no vienen de un modelo de IA real.'**
  String get coachSimulated;

  /// No description provided for @coachStarterWeek.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo viene mi semana?'**
  String get coachStarterWeek;

  /// No description provided for @coachStarterBreakfast.
  ///
  /// In es, this message translates to:
  /// **'Ideas de desayuno'**
  String get coachStarterBreakfast;

  /// No description provided for @coachStarterDinner.
  ///
  /// In es, this message translates to:
  /// **'Ideas de cena rápida'**
  String get coachStarterDinner;

  /// No description provided for @coachInputHint.
  ///
  /// In es, this message translates to:
  /// **'Escribí tu pregunta'**
  String get coachInputHint;

  /// No description provided for @coachSend.
  ///
  /// In es, this message translates to:
  /// **'Enviar'**
  String get coachSend;

  /// No description provided for @coachTyping.
  ///
  /// In es, this message translates to:
  /// **'El coach está escribiendo…'**
  String get coachTyping;

  /// No description provided for @coachNewChat.
  ///
  /// In es, this message translates to:
  /// **'Nueva conversación'**
  String get coachNewChat;

  /// No description provided for @coachRemaining.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{No te quedan mensajes por hoy} =1{Te queda 1 mensaje hoy} other{Te quedan {count} mensajes hoy}}'**
  String coachRemaining(int count);

  /// No description provided for @coachSafetyTitle.
  ///
  /// In es, this message translates to:
  /// **'Esto es importante'**
  String get coachSafetyTitle;

  /// No description provided for @coachSaveMemory.
  ///
  /// In es, this message translates to:
  /// **'Guardar en la memoria: «{text}»'**
  String coachSaveMemory(String text);

  /// No description provided for @coachMemorySaved.
  ///
  /// In es, this message translates to:
  /// **'Guardado en la memoria del coach'**
  String get coachMemorySaved;

  /// No description provided for @coachDismiss.
  ///
  /// In es, this message translates to:
  /// **'No, gracias'**
  String get coachDismiss;

  /// No description provided for @coachRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get coachRetry;

  /// No description provided for @coachYouSaid.
  ///
  /// In es, this message translates to:
  /// **'Vos: {text}'**
  String coachYouSaid(String text);

  /// No description provided for @coachSaid.
  ///
  /// In es, this message translates to:
  /// **'Coach: {text}'**
  String coachSaid(String text);

  /// No description provided for @memoryTitle.
  ///
  /// In es, this message translates to:
  /// **'Memoria del coach'**
  String get memoryTitle;

  /// No description provided for @memoryIntro.
  ///
  /// In es, this message translates to:
  /// **'Si la activás, el coach recuerda las preferencias que vos elijas (por ejemplo, «soy vegetariana» o «entreno a la mañana») para darte ideas más útiles.'**
  String get memoryIntro;

  /// No description provided for @memorySwitch.
  ///
  /// In es, this message translates to:
  /// **'Recordar mis preferencias'**
  String get memorySwitch;

  /// No description provided for @memoryConsentTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Activar la memoria?'**
  String get memoryConsentTitle;

  /// No description provided for @memoryConsentBody.
  ///
  /// In es, this message translates to:
  /// **'Se guardan en tu cuenta sólo las notas que agregues o aceptes. No guardamos datos de salud (enfermedades, medicación, alergias) ni tus conversaciones. Podés borrar notas cuando quieras y, si desactivás la memoria, se borran todas.'**
  String get memoryConsentBody;

  /// No description provided for @memoryConsentAccept.
  ///
  /// In es, this message translates to:
  /// **'Activar'**
  String get memoryConsentAccept;

  /// No description provided for @memoryDisableTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Desactivar la memoria?'**
  String get memoryDisableTitle;

  /// No description provided for @memoryDisableBody.
  ///
  /// In es, this message translates to:
  /// **'Se borran todas las notas guardadas. No se puede deshacer.'**
  String get memoryDisableBody;

  /// No description provided for @memoryDisableConfirm.
  ///
  /// In es, this message translates to:
  /// **'Desactivar y borrar'**
  String get memoryDisableConfirm;

  /// No description provided for @memoryAddHint.
  ///
  /// In es, this message translates to:
  /// **'Agregá una preferencia'**
  String get memoryAddHint;

  /// No description provided for @memoryAdd.
  ///
  /// In es, this message translates to:
  /// **'Agregar'**
  String get memoryAdd;

  /// No description provided for @memoryEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay notas.'**
  String get memoryEmpty;

  /// No description provided for @memoryDelete.
  ///
  /// In es, this message translates to:
  /// **'Borrar nota'**
  String get memoryDelete;

  /// No description provided for @memoryClearAll.
  ///
  /// In es, this message translates to:
  /// **'Borrar todas las notas'**
  String get memoryClearAll;

  /// No description provided for @memoryClearTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Borrar todas las notas?'**
  String get memoryClearTitle;

  /// No description provided for @memoryClearConfirm.
  ///
  /// In es, this message translates to:
  /// **'Borrar todo'**
  String get memoryClearConfirm;

  /// No description provided for @memoryCount.
  ///
  /// In es, this message translates to:
  /// **'{count} de {max} notas'**
  String memoryCount(int count, int max);

  /// No description provided for @memoryUsage.
  ///
  /// In es, this message translates to:
  /// **'Usaste {used} de {limit} mensajes en las últimas 24 horas.'**
  String memoryUsage(int used, int limit);

  /// No description provided for @errorCoachDailyLimit.
  ///
  /// In es, this message translates to:
  /// **'Llegaste al límite de mensajes del coach por hoy. Podés volver mañana.'**
  String get errorCoachDailyLimit;

  /// No description provided for @errorMemoryDisabled.
  ///
  /// In es, this message translates to:
  /// **'Activá la memoria del coach para guardar notas.'**
  String get errorMemoryDisabled;

  /// No description provided for @errorMemorySensitive.
  ///
  /// In es, this message translates to:
  /// **'No guardamos datos de salud en la memoria del coach. Podés guardar preferencias, como «no me gusta el pescado».'**
  String get errorMemorySensitive;

  /// No description provided for @errorMemoryFull.
  ///
  /// In es, this message translates to:
  /// **'La memoria del coach está llena. Borrá alguna nota para agregar otra.'**
  String get errorMemoryFull;

  /// No description provided for @exportData.
  ///
  /// In es, this message translates to:
  /// **'Exportar mis datos'**
  String get exportData;

  /// No description provided for @exportDataHelp.
  ///
  /// In es, this message translates to:
  /// **'Descargá una copia de todo lo que guardamos sobre vos'**
  String get exportDataHelp;

  /// No description provided for @exportDataTitle.
  ///
  /// In es, this message translates to:
  /// **'Exportar tus datos'**
  String get exportDataTitle;

  /// No description provided for @exportDataBody.
  ///
  /// In es, this message translates to:
  /// **'Vamos a generar un archivo JSON con tu cuenta, perfil, comidas, agua, peso, recetas, planes, hábitos y notas del coach. Incluye datos de salud: guardalo en un lugar seguro y compartilo sólo con quien elijas.'**
  String get exportDataBody;

  /// No description provided for @exportDataConfirm.
  ///
  /// In es, this message translates to:
  /// **'Exportar'**
  String get exportDataConfirm;

  /// No description provided for @exportDataDone.
  ///
  /// In es, this message translates to:
  /// **'Exportación lista'**
  String get exportDataDone;

  /// No description provided for @subscriptionTitle.
  ///
  /// In es, this message translates to:
  /// **'Plan y suscripción'**
  String get subscriptionTitle;

  /// No description provided for @subscriptionHelp.
  ///
  /// In es, this message translates to:
  /// **'Tu plan y los límites diarios de IA'**
  String get subscriptionHelp;

  /// No description provided for @planFree.
  ///
  /// In es, this message translates to:
  /// **'Plan gratuito'**
  String get planFree;

  /// No description provided for @planPremium.
  ///
  /// In es, this message translates to:
  /// **'Premium'**
  String get planPremium;

  /// No description provided for @planRenewsOn.
  ///
  /// In es, this message translates to:
  /// **'Se renueva el {date}'**
  String planRenewsOn(String date);

  /// No description provided for @planEndsOn.
  ///
  /// In es, this message translates to:
  /// **'Activo hasta el {date} (no se renueva)'**
  String planEndsOn(String date);

  /// No description provided for @planEndedOn.
  ///
  /// In es, this message translates to:
  /// **'Premium terminó el {date}'**
  String planEndedOn(String date);

  /// No description provided for @planNoExpiry.
  ///
  /// In es, this message translates to:
  /// **'Sin vencimiento'**
  String get planNoExpiry;

  /// No description provided for @planLimits.
  ///
  /// In es, this message translates to:
  /// **'Por día: {ai} análisis con IA y {coach} mensajes del coach.'**
  String planLimits(int ai, int coach);

  /// No description provided for @premiumIncludes.
  ///
  /// In es, this message translates to:
  /// **'Qué incluye Premium'**
  String get premiumIncludes;

  /// No description provided for @premiumIncludesBody.
  ///
  /// In es, this message translates to:
  /// **'Más análisis de comidas con IA y más mensajes con el coach por día. Registrar comidas, agua y peso, las recetas, el plan, los hábitos y la exportación de tus datos son siempre gratis.'**
  String get premiumIncludesBody;

  /// No description provided for @purchasesUnavailable.
  ///
  /// In es, this message translates to:
  /// **'Las compras no están disponibles en esta versión de la app.'**
  String get purchasesUnavailable;

  /// No description provided for @noOffers.
  ///
  /// In es, this message translates to:
  /// **'No hay planes disponibles en este momento.'**
  String get noOffers;

  /// No description provided for @subscribe.
  ///
  /// In es, this message translates to:
  /// **'Suscribirme'**
  String get subscribe;

  /// No description provided for @restorePurchases.
  ///
  /// In es, this message translates to:
  /// **'Restaurar compras'**
  String get restorePurchases;

  /// No description provided for @manageInStore.
  ///
  /// In es, this message translates to:
  /// **'Podés cancelar o cambiar tu suscripción desde la tienda (App Store o Google Play).'**
  String get manageInStore;

  /// No description provided for @subscriptionSandbox.
  ///
  /// In es, this message translates to:
  /// **'Entorno de prueba: las compras usan cuentas sandbox de la tienda y no se cobran.'**
  String get subscriptionSandbox;

  /// No description provided for @subscriptionActivated.
  ///
  /// In es, this message translates to:
  /// **'¡Listo! Premium está activo.'**
  String get subscriptionActivated;

  /// No description provided for @subscriptionPending.
  ///
  /// In es, this message translates to:
  /// **'La tienda confirmó la operación. Premium puede tardar unos minutos en activarse; volvé a abrir esta pantalla más tarde.'**
  String get subscriptionPending;

  /// No description provided for @subscriptionBillingIssue.
  ///
  /// In es, this message translates to:
  /// **'La tienda no pudo cobrar la renovación. Actualizá tu medio de pago en la tienda para conservar Premium.'**
  String get subscriptionBillingIssue;

  /// No description provided for @subscriptionStoreError.
  ///
  /// In es, this message translates to:
  /// **'La tienda no pudo completar la operación ({code}).'**
  String subscriptionStoreError(String code);

  /// No description provided for @deleteAccountSubscriptionNote.
  ///
  /// In es, this message translates to:
  /// **'Si tenés una suscripción, cancelala en la tienda: eliminar la cuenta no la cancela.'**
  String get deleteAccountSubscriptionNote;

  /// No description provided for @healthImportTitle.
  ///
  /// In es, this message translates to:
  /// **'Importar peso desde Salud'**
  String get healthImportTitle;

  /// No description provided for @healthImportHelp.
  ///
  /// In es, this message translates to:
  /// **'Traé tu peso desde Apple Salud o Health Connect'**
  String get healthImportHelp;

  /// No description provided for @healthStoreApple.
  ///
  /// In es, this message translates to:
  /// **'Apple Salud'**
  String get healthStoreApple;

  /// No description provided for @healthStoreConnect.
  ///
  /// In es, this message translates to:
  /// **'Health Connect'**
  String get healthStoreConnect;

  /// No description provided for @healthImportIntro.
  ///
  /// In es, this message translates to:
  /// **'Podés traer los pesos que ya registraste en {store} para no cargarlos dos veces. Vas a ver la lista y elegir cuáles importar.'**
  String healthImportIntro(String store);

  /// No description provided for @healthImportPrivacy.
  ///
  /// In es, this message translates to:
  /// **'Sólo pedimos permiso para leer tu peso; no leemos otros datos ni escribimos nada. Los valores importados quedan marcados como «de Salud». Podés quitar el permiso cuando quieras desde los ajustes del sistema.'**
  String get healthImportPrivacy;

  /// No description provided for @healthUnsupported.
  ///
  /// In es, this message translates to:
  /// **'Este dispositivo no tiene Apple Salud ni Health Connect disponibles.'**
  String get healthUnsupported;

  /// No description provided for @healthNeedsInstall.
  ///
  /// In es, this message translates to:
  /// **'Para importar necesitás instalar o actualizar Health Connect desde Google Play.'**
  String get healthNeedsInstall;

  /// No description provided for @healthInstall.
  ///
  /// In es, this message translates to:
  /// **'Abrir Google Play'**
  String get healthInstall;

  /// No description provided for @healthRead.
  ///
  /// In es, this message translates to:
  /// **'Leer pesos de los últimos {days} días'**
  String healthRead(int days);

  /// No description provided for @healthPermissionDenied.
  ///
  /// In es, this message translates to:
  /// **'No se otorgó permiso para leer el peso. Podés habilitarlo en Health Connect.'**
  String get healthPermissionDenied;

  /// No description provided for @healthReadError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos leer los datos de Salud. Probá de nuevo.'**
  String get healthReadError;

  /// No description provided for @healthAlreadyInApp.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 día ya coincide con la app.} other{{count} días ya coinciden con la app.}}'**
  String healthAlreadyInApp(int count);

  /// No description provided for @healthOutOfRange.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 valor fuera de rango se omitió.} other{{count} valores fuera de rango se omitieron.}}'**
  String healthOutOfRange(int count);

  /// No description provided for @healthNothingNew.
  ///
  /// In es, this message translates to:
  /// **'No hay pesos nuevos para importar.'**
  String get healthNothingNew;

  /// No description provided for @healthNothingNewApple.
  ///
  /// In es, this message translates to:
  /// **'No hay pesos nuevos para importar. Si no diste permiso, podés habilitarlo en Ajustes › Salud › Acceso a datos.'**
  String get healthNothingNewApple;

  /// No description provided for @healthReplaces.
  ///
  /// In es, this message translates to:
  /// **'Reemplaza {value} cargado en la app'**
  String healthReplaces(String value);

  /// No description provided for @healthImportSelected.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Elegí qué días importar} =1{Importar 1 peso} other{Importar {count} pesos}}'**
  String healthImportSelected(int count);

  /// No description provided for @healthImported.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Importamos 1 peso.} other{Importamos {count} pesos.}}'**
  String healthImported(int count);

  /// No description provided for @healthImportedPartial.
  ///
  /// In es, this message translates to:
  /// **'Importamos {done}; {failed} no se pudieron guardar. Probá de nuevo.'**
  String healthImportedPartial(int done, int failed);

  /// No description provided for @weightFromHealth.
  ///
  /// In es, this message translates to:
  /// **'De Salud'**
  String get weightFromHealth;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
