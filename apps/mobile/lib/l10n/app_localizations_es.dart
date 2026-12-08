// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Nutri AI';

  @override
  String get retry => 'Reintentar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get add => 'Agregar';

  @override
  String get done => 'Listo';

  @override
  String get next => 'Siguiente';

  @override
  String get back => 'Atrás';

  @override
  String get undo => 'Deshacer';

  @override
  String get close => 'Cerrar';

  @override
  String get loading => 'Cargando…';

  @override
  String get errorNetwork =>
      'No pudimos conectarnos. Revisá tu conexión e intentá de nuevo.';

  @override
  String get errorSessionExpired => 'Tu sesión expiró. Volvé a ingresar.';

  @override
  String get errorValidation => 'Revisá los datos ingresados.';

  @override
  String get errorNotFound => 'No encontramos lo que buscabas.';

  @override
  String get errorServer =>
      'Tuvimos un problema de nuestro lado. Probá de nuevo en unos minutos.';

  @override
  String get errorUnknown => 'Algo salió mal. Intentá de nuevo.';

  @override
  String get errorInvalidCredentials => 'Email o contraseña incorrectos.';

  @override
  String get errorEmailTaken => 'Ya existe una cuenta con ese email.';

  @override
  String get errorUnderage =>
      'Nutri AI está disponible solo para personas de 18 años o más.';

  @override
  String get welcomeTitle => 'Comé con calma,\nregistrá con claridad';

  @override
  String get welcomeSubtitle =>
      'Tu diario de alimentación y bienestar, sin culpas ni juicios.';

  @override
  String get welcomeCreateAccount => 'Crear cuenta';

  @override
  String get welcomeLogin => 'Ya tengo cuenta';

  @override
  String get wellnessDisclaimer =>
      'Nutri AI es una herramienta de bienestar general. No brinda diagnóstico ni tratamiento y no reemplaza el consejo de profesionales de la salud.';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Contraseña';

  @override
  String get displayNameLabel => 'Nombre (opcional)';

  @override
  String get loginTitle => 'Ingresar';

  @override
  String get loginButton => 'Ingresar';

  @override
  String get registerTitle => 'Crear cuenta';

  @override
  String get registerButton => 'Crear cuenta';

  @override
  String get emailRequired => 'Ingresá tu email';

  @override
  String get emailInvalid => 'Ingresá un email válido';

  @override
  String get passwordRequired => 'Ingresá tu contraseña';

  @override
  String get passwordTooShort =>
      'La contraseña debe tener al menos 10 caracteres';

  @override
  String get confirmAdultLabel => 'Confirmo que tengo 18 años o más';

  @override
  String get confirmAdultRequired =>
      'Necesitás confirmar que tenés 18 años o más';

  @override
  String get acceptTermsLabel =>
      'Acepto los términos y la política de privacidad';

  @override
  String get acceptTermsRequired =>
      'Necesitás aceptar los términos para continuar';

  @override
  String get noAccountCta => '¿No tenés cuenta? Creala';

  @override
  String get haveAccountCta => '¿Ya tenés cuenta? Ingresá';

  @override
  String get showPassword => 'Mostrar contraseña';

  @override
  String get hidePassword => 'Ocultar contraseña';

  @override
  String get onboardingTitle => 'Contanos sobre vos';

  @override
  String onboardingStepOf(String current, String total) {
    return 'Paso $current de $total';
  }

  @override
  String get birthDateTitle => '¿Cuándo naciste?';

  @override
  String get birthDateSelect => 'Elegir fecha';

  @override
  String get birthDateRequired => 'Elegí tu fecha de nacimiento';

  @override
  String get sexTitle => 'Sexo biológico';

  @override
  String get sexHelp => 'Lo usamos solo para estimar tu gasto de energía.';

  @override
  String get sexFemale => 'Femenino';

  @override
  String get sexMale => 'Masculino';

  @override
  String get bodyTitle => 'Altura y peso';

  @override
  String get heightLabel => 'Altura (cm)';

  @override
  String get weightLabel => 'Peso (kg)';

  @override
  String get heightRange => 'Ingresá una altura entre 120 y 230 cm';

  @override
  String get weightRange => 'Ingresá un peso entre 35 y 300 kg';

  @override
  String get activityTitle => '¿Qué tan activo es tu día a día?';

  @override
  String get activitySedentary => 'Sedentario';

  @override
  String get activitySedentaryHelp => 'Poco movimiento, mayormente sentado';

  @override
  String get activityLight => 'Liviano';

  @override
  String get activityLightHelp => 'Caminatas o ejercicio suave 1–3 días';

  @override
  String get activityModerate => 'Moderado';

  @override
  String get activityModerateHelp => 'Ejercicio moderado 3–5 días';

  @override
  String get activityActive => 'Activo';

  @override
  String get activityActiveHelp => 'Ejercicio intenso 6–7 días';

  @override
  String get activityVeryActive => 'Muy activo';

  @override
  String get activityVeryActiveHelp =>
      'Trabajo físico o entrenamiento diario exigente';

  @override
  String get goalTitle => '¿Cuál es tu objetivo?';

  @override
  String get goalLose => 'Bajar de peso';

  @override
  String get goalMaintain => 'Mantener mi peso';

  @override
  String get goalGain => 'Subir de peso';

  @override
  String get rateTitle => 'Ritmo semanal';

  @override
  String get rateNone => 'Sin cambio de peso (0 kg)';

  @override
  String rateKg(String rate) {
    return '$rate kg por semana';
  }

  @override
  String get rateHelp => 'Un ritmo gradual suele ser más fácil de sostener.';

  @override
  String get reviewTitle => 'Revisá tus datos';

  @override
  String get timezoneLabel => 'Zona horaria';

  @override
  String get calculateTargets => 'Calcular mis objetivos';

  @override
  String get resultTitle => 'Tus objetivos diarios';

  @override
  String get resultSubtitle =>
      'Son una referencia orientativa calculada a partir de tus datos.';

  @override
  String get minimumAppliedNote =>
      'Aplicamos un mínimo de energía para cuidarte.';

  @override
  String get start => 'Empezar';

  @override
  String get warningLowBmi =>
      'Por tu peso actual, ajustamos el objetivo a mantener. Cuidarte también es eso.';

  @override
  String get warningRateClamped =>
      'Ajustamos el ritmo semanal a uno más gradual y sostenible.';

  @override
  String get warningEnergyFloor =>
      'Tu objetivo de energía se ajustó a un mínimo recomendado.';

  @override
  String get warningConsultProfessional =>
      'Te sugerimos conversar con un profesional de la salud para que te acompañe en tu objetivo.';

  @override
  String get warningGeneric =>
      'Revisamos tus datos y ajustamos algunos valores.';

  @override
  String get today => 'Hoy';

  @override
  String get yesterday => 'Ayer';

  @override
  String get previousDay => 'Día anterior';

  @override
  String get nextDay => 'Día siguiente';

  @override
  String get goToToday => 'Ir a hoy';

  @override
  String get energy => 'Energía';

  @override
  String get kcalUnit => 'kcal';

  @override
  String consumedOf(String target) {
    return 'de $target kcal';
  }

  @override
  String remainingKcal(String value) {
    return 'Quedan $value kcal';
  }

  @override
  String overTargetKcal(String value) {
    return '$value kcal sobre el objetivo';
  }

  @override
  String get noTarget => 'Sin objetivo definido';

  @override
  String energyRingSemantics(String consumed, String target, String status) {
    return 'Energía consumida: $consumed de $target kilocalorías. $status';
  }

  @override
  String get macrosTitle => 'Nutrientes';

  @override
  String get protein => 'Proteínas';

  @override
  String get carbs => 'Carbohidratos';

  @override
  String get fat => 'Grasas';

  @override
  String get fiber => 'Fibra';

  @override
  String get sugar => 'Azúcares';

  @override
  String get saturatedFat => 'Grasas saturadas';

  @override
  String get sodium => 'Sodio';

  @override
  String macroValue(String value, String target) {
    return '$value / $target g';
  }

  @override
  String macroValueNoTarget(String value) {
    return '$value g';
  }

  @override
  String macroSemantics(String name, String value, String target) {
    return '$name: $value de $target gramos';
  }

  @override
  String get incompleteDataHint =>
      'Algunos alimentos no informan todos sus nutrientes; estos totales podrían ser algo mayores.';

  @override
  String get water => 'Agua';

  @override
  String waterOf(String total, String target) {
    return '$total de $target ml';
  }

  @override
  String waterTotal(String total) {
    return '$total ml';
  }

  @override
  String addWaterAmount(String amount) {
    return '+$amount ml';
  }

  @override
  String addWaterSemantics(String amount) {
    return 'Agregar $amount mililitros de agua';
  }

  @override
  String waterAdded(String amount) {
    return 'Sumaste $amount ml de agua';
  }

  @override
  String get breakfast => 'Desayuno';

  @override
  String get lunch => 'Almuerzo';

  @override
  String get dinner => 'Cena';

  @override
  String get snack => 'Colación';

  @override
  String addFoodToMeal(String meal) {
    return 'Agregar a $meal';
  }

  @override
  String get mealEmpty => 'Todavía no registraste nada.';

  @override
  String get dayEmptyHint =>
      'Tu día está en blanco. Empezá por lo que quieras, sin presión.';

  @override
  String get offlineBanner =>
      'Sin conexión. Mostramos los últimos datos guardados.';

  @override
  String get offlineBannerNoData => 'Sin conexión.';

  @override
  String pendingSync(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros pendientes de sincronizar',
      one: '1 registro pendiente de sincronizar',
    );
    return '$_temp0';
  }

  @override
  String get entryDeleted => 'Registro eliminado';

  @override
  String get entryQueued =>
      'Sin conexión: lo guardamos y se sincroniza al volver.';

  @override
  String entryPortion(String quantity, String portion, String grams) {
    return '$quantity × $portion ($grams g)';
  }

  @override
  String entryGrams(String grams) {
    return '$grams g';
  }

  @override
  String kcalValue(String value) {
    return '$value kcal';
  }

  @override
  String get editEntryHint => 'Tocá para editar, deslizá para eliminar';

  @override
  String get navToday => 'Hoy';

  @override
  String get navWeight => 'Peso';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get searchTitle => 'Buscar alimento';

  @override
  String get searchHint => 'Ej.: manzana, arroz, yogur';

  @override
  String get searchPrompt => 'Escribí al menos 2 letras para buscar.';

  @override
  String searchNoResults(String query) {
    return 'No encontramos resultados para “$query”.';
  }

  @override
  String get demoBadge => 'Demo';

  @override
  String kcalPer100g(String value) {
    return '$value kcal / 100 g';
  }

  @override
  String get createCustomFood => 'Crear alimento propio';

  @override
  String get loadMore => 'Cargar más';

  @override
  String get clearSearch => 'Borrar búsqueda';

  @override
  String get nutrientsPer100g => 'Nutrientes cada 100 g';

  @override
  String get portionLabel => 'Porción';

  @override
  String get gramsOption => 'Gramos';

  @override
  String get quantityLabel => 'Cantidad';

  @override
  String get gramsLabel => 'Gramos';

  @override
  String get mealLabel => 'Comida';

  @override
  String sourceLabel(String source) {
    return 'Fuente: $source';
  }

  @override
  String get addToDiary => 'Agregar al diario';

  @override
  String addedTitle(String meal) {
    return 'Agregado a $meal';
  }

  @override
  String addedNutrients(String grams) {
    return 'Calculado para $grams g';
  }

  @override
  String get decrease => 'Disminuir';

  @override
  String get increase => 'Aumentar';

  @override
  String get demoDataNote =>
      'Datos sintéticos de demostración: no son valores reales de referencia.';

  @override
  String get gramsInvalid => 'Ingresá una cantidad mayor a 0';

  @override
  String get createFoodTitle => 'Nuevo alimento';

  @override
  String get foodNameLabel => 'Nombre';

  @override
  String get brandLabel => 'Marca (opcional)';

  @override
  String get per100gSection => 'Valores cada 100 g';

  @override
  String get optionalUnknownHint =>
      'Dejá vacío lo que no sepas: lo mostraremos como desconocido.';

  @override
  String get energyField => 'Energía (kcal)';

  @override
  String get proteinField => 'Proteínas (g)';

  @override
  String get carbsField => 'Carbohidratos (g)';

  @override
  String get fatField => 'Grasas (g)';

  @override
  String get fiberField => 'Fibra (g)';

  @override
  String get sugarField => 'Azúcares (g)';

  @override
  String get saturatedFatField => 'Grasas saturadas (g)';

  @override
  String get sodiumField => 'Sodio (mg)';

  @override
  String get portionSection => 'Porción habitual (opcional)';

  @override
  String get portionNameField => 'Nombre de la porción';

  @override
  String get portionGramsField => 'Gramos de la porción';

  @override
  String get requiredField => 'Campo obligatorio';

  @override
  String get invalidNumber => 'Ingresá un número válido';

  @override
  String get createFoodButton => 'Guardar alimento';

  @override
  String get editEntryTitle => 'Editar registro';

  @override
  String get saveChanges => 'Guardar cambios';

  @override
  String get weightTitle => 'Peso';

  @override
  String get logTodayWeight => 'Peso de hoy';

  @override
  String get weightSaved => 'Peso guardado';

  @override
  String get recentWeights => 'Registros recientes';

  @override
  String get weightEmpty =>
      'Todavía no registraste tu peso. Cuando quieras, empezá por hoy.';

  @override
  String get weightChartTitle => 'Últimos 30 días';

  @override
  String weightChartSemantics(int count, String min, String max) {
    return 'Gráfico de peso: $count registros, entre $min y $max kg';
  }

  @override
  String weightKgValue(String value) {
    return '$value kg';
  }

  @override
  String get weightNote =>
      'El peso varía día a día; mirá la tendencia, no un número aislado.';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Según el sistema';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageEnglish => 'English';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Según el sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get preferences => 'Preferencias';

  @override
  String get haptics => 'Vibración al agregar';

  @override
  String get hapticsHelp => 'Una vibración suave confirma cada registro.';

  @override
  String get account => 'Cuenta';

  @override
  String get logout => 'Cerrar sesión';

  @override
  String get deleteAccount => 'Eliminar cuenta';

  @override
  String get deleteAccountConfirmTitle => '¿Eliminar tu cuenta?';

  @override
  String get deleteAccountConfirmBody =>
      'Se borrarán tu cuenta y todos tus datos de forma permanente. Esta acción no se puede deshacer.';

  @override
  String get deleteAccountConfirm => 'Eliminar definitivamente';

  @override
  String get about => 'Acerca de';

  @override
  String get aboutBody =>
      'Nutri AI te ayuda a registrar lo que comés y tomás, con información clara y sin juicios. Los objetivos y valores nutricionales son estimaciones orientativas calculadas por nuestro servidor; algunos alimentos no informan todos sus nutrientes y en ese caso los mostramos como desconocidos (—).';

  @override
  String get disclaimerTitle => 'Aviso de bienestar';

  @override
  String signedInAs(String email) {
    return 'Sesión iniciada como $email';
  }

  @override
  String get aiLogTitle => 'Registrar con IA';

  @override
  String get aiLogOpen => 'Registrar con IA';

  @override
  String get aiIntro =>
      'Describí lo que comiste o sacá una foto. La IA sólo sugiere: vos elegís el alimento, ajustás los gramos y confirmás. Las calorías salen de la base de alimentos, no del modelo.';

  @override
  String get aiTextLabel => '¿Qué comiste?';

  @override
  String get aiTextHint => 'Ej.: arroz con pollo y una ensalada';

  @override
  String get aiAnalyze => 'Analizar';

  @override
  String get aiTakePhoto => 'Cámara';

  @override
  String get aiPickPhoto => 'Galería';

  @override
  String get aiAnalyzing => 'Analizando…';

  @override
  String get aiSimulatedTitle => 'Resultado simulado';

  @override
  String get aiSimulatedBody =>
      'No hay un proveedor de IA conectado: estas sugerencias son datos de demostración. Revisalas antes de registrar.';

  @override
  String get aiWarningNoFood =>
      'No detectamos comida. Probá con otra descripción o registrá manualmente.';

  @override
  String get aiWarningHiddenFat =>
      'Puede haber aceite, manteca o salsas que no se ven. Si los usaste, agregalos aparte.';

  @override
  String get aiWarningLowQuality =>
      'La imagen no es muy clara; las sugerencias pueden ser menos precisas.';

  @override
  String get aiConfidenceLow => 'Confianza baja';

  @override
  String get aiConfidenceMedium => 'Confianza media';

  @override
  String get aiConfidenceHigh => 'Confianza alta';

  @override
  String aiRange(String min, String max) {
    return 'Estimado: $min–$max g';
  }

  @override
  String get aiMatchLabel => 'Alimento de la base';

  @override
  String get aiGramsLabel => 'Gramos';

  @override
  String get aiGramsInvalid => 'Ingresá entre 1 y 5000 g';

  @override
  String get aiNoMatch => 'No encontramos este alimento en la base.';

  @override
  String get aiSearchManually => 'Buscar manualmente';

  @override
  String aiInclude(String label) {
    return 'Incluir $label';
  }

  @override
  String aiConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Registrar $count ítems',
      one: 'Registrar 1 ítem',
      zero: 'Elegí al menos un ítem',
    );
    return '$_temp0';
  }

  @override
  String aiLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Registramos $count ítems.',
      one: 'Registramos 1 ítem.',
    );
    return '$_temp0';
  }

  @override
  String aiPartialFailure(int done, int total) {
    return 'Se registraron $done de $total. Revisá los pendientes y volvé a intentar.';
  }

  @override
  String get aiPhotoUnavailable => 'No pudimos abrir la cámara o la galería.';

  @override
  String get errorAiDailyLimit =>
      'Llegaste al límite diario de análisis con IA. Podés seguir registrando manualmente.';

  @override
  String get errorAiUnavailable =>
      'El análisis con IA no está disponible ahora. Registrá la comida manualmente.';

  @override
  String get errorAiTimeout =>
      'El análisis tardó demasiado. Probá de nuevo o registrá manualmente.';

  @override
  String get errorAiRefused => 'Este contenido no se pudo analizar.';

  @override
  String get errorUnsupportedImage =>
      'Formato de imagen no admitido. Usá JPG, PNG o WebP de hasta 5 MB.';

  @override
  String get errorRateLimited =>
      'Demasiados intentos. Esperá un momento y volvé a probar.';

  @override
  String get barcodeOpen => 'Escanear código de barras';

  @override
  String get barcodeTitle => 'Escanear código';

  @override
  String get barcodeHint =>
      'Apuntá la cámara al código de barras del envase. Si no se lee, ingresalo a mano.';

  @override
  String get barcodeCameraSemantics =>
      'Vista de la cámara para escanear códigos de barras';

  @override
  String get barcodeCameraDenied =>
      'Sin permiso de cámara. Podés habilitarlo en los ajustes del teléfono o ingresar el código a mano.';

  @override
  String get barcodeCameraUnavailable =>
      'La cámara no está disponible. Ingresá el código a mano.';

  @override
  String get barcodeTorchOn => 'Encender linterna';

  @override
  String get barcodeTorchOff => 'Apagar linterna';

  @override
  String get barcodeManualLabel => 'Código (8 a 14 dígitos)';

  @override
  String get barcodeManualSubmit => 'Buscar código';

  @override
  String get barcodeInvalidFormat => 'Ingresá entre 8 y 14 dígitos.';

  @override
  String get barcodeInvalidCheckDigit =>
      'El código no es válido. Revisá los números.';

  @override
  String get barcodeLookingUp => 'Buscando producto…';

  @override
  String barcodeCode(String code) {
    return 'Código $code';
  }

  @override
  String get barcodeNotFoundTitle => 'No encontramos este producto';

  @override
  String get barcodeNotFoundBody =>
      'Podés crearlo con los datos de la etiqueta; quedará guardado sólo para vos con este código.';

  @override
  String get barcodeCreateFood => 'Crear alimento con este código';

  @override
  String get barcodeScanAgain => 'Escanear otro';

  @override
  String get barcodeLabel => 'Código de barras';

  @override
  String get barcodeSavedWithFood =>
      'Se guarda con el alimento para encontrarlo la próxima vez.';

  @override
  String get aiVoiceStart => 'Dictar';

  @override
  String get aiVoiceStop => 'Terminar dictado';

  @override
  String get aiVoiceListening =>
      'Escuchando… decí lo que comiste. Tocá ■ para terminar.';

  @override
  String get aiVoicePrivacy =>
      'El dictado usa el reconocimiento de voz de tu teléfono (puede procesarse en servidores de Apple o Google). Nutri AI sólo recibe el texto, que podés revisar antes de analizar.';

  @override
  String get aiVoiceUnavailable =>
      'No pudimos usar el micrófono. Revisá el permiso en los ajustes del teléfono o escribí lo que comiste.';

  @override
  String get aiVoiceError =>
      'El dictado se interrumpió. Probá de nuevo o escribí lo que comiste.';

  @override
  String get recipesOpen => 'Mis recetas';

  @override
  String get recipesTitle => 'Mis recetas';

  @override
  String get recipesEmpty =>
      'Todavía no creaste recetas. Armá una con sus ingredientes y la calculamos por porción.';

  @override
  String get recipeNew => 'Nueva receta';

  @override
  String recipeSummaryLine(int servings, String grams, String kcal) {
    String _temp0 = intl.Intl.pluralLogic(
      servings,
      locale: localeName,
      other: '$servings porciones',
      one: '1 porción',
    );
    return '$_temp0 de $grams g · $kcal kcal por porción';
  }

  @override
  String get recipeEditTitle => 'Editar receta';

  @override
  String get recipeNewTitle => 'Nueva receta';

  @override
  String get recipeNameLabel => 'Nombre de la receta';

  @override
  String get recipeServingsLabel => 'Porciones que rinde';

  @override
  String get recipeServingsDecrease => 'Menos porciones';

  @override
  String get recipeServingsIncrease => 'Más porciones';

  @override
  String get recipeCookedWeightLabel => 'Peso final cocido (opcional, g)';

  @override
  String get recipeCookedWeightHelp =>
      'Si pesás la preparación terminada, el cálculo por porción es más preciso (el agua que se evapora o absorbe cambia el peso).';

  @override
  String get recipeIngredientsSection => 'Ingredientes';

  @override
  String get recipeIngredientsEmpty => 'Agregá al menos un ingrediente.';

  @override
  String get recipeAddIngredient => 'Agregar ingrediente';

  @override
  String recipeRemoveIngredient(String name) {
    return 'Quitar $name';
  }

  @override
  String get recipeIngredientGrams => 'Gramos';

  @override
  String get recipeGramsInvalid => 'Entre 0,01 y 5000 g';

  @override
  String get recipeWeightInvalid => 'Entre 1 y 20000 g';

  @override
  String get recipeSave => 'Guardar receta';

  @override
  String get recipeSaved => 'Receta guardada.';

  @override
  String get recipeDiscardTitle => '¿Descartar cambios?';

  @override
  String get recipeDiscard => 'Descartar';

  @override
  String get ingredientPickerTitle => 'Elegí un ingrediente';

  @override
  String get ingredientPickerHint =>
      'Buscá un alimento (las recetas no pueden ser ingredientes)';

  @override
  String recipeYield(int servings, String grams) {
    String _temp0 = intl.Intl.pluralLogic(
      servings,
      locale: localeName,
      other: '$servings porciones',
      one: '1 porción',
    );
    return 'Rinde $_temp0 de $grams g';
  }

  @override
  String recipeWeights(String raw, String finalWeight) {
    return 'Ingredientes crudos: $raw g · Peso final: $finalWeight g';
  }

  @override
  String get recipeWeightCooked => 'pesado cocido';

  @override
  String get recipeWeightRaw => 'suma de crudos';

  @override
  String recipeIncomplete(String nutrients) {
    return 'Algún ingrediente no informa $nutrients. Lo mostramos como desconocido (—) para no subestimar; podés reemplazar ese ingrediente.';
  }

  @override
  String recipePerPortion(String grams) {
    return 'Por porción ($grams g)';
  }

  @override
  String get recipePer100g => 'Por 100 g';

  @override
  String recipeIngredientLine(String grams, String kcal) {
    return '$grams g · $kcal kcal';
  }

  @override
  String recipeLogQuantity(String quantity) {
    return '$quantity porciones';
  }

  @override
  String recipeLogButton(String meal) {
    return 'Registrar en $meal';
  }

  @override
  String get recipeLogged => 'Registramos tu receta.';

  @override
  String get recipeEdit => 'Editar';

  @override
  String get recipeDelete => 'Eliminar receta';

  @override
  String get recipeDeleteConfirmTitle => '¿Eliminar esta receta?';

  @override
  String get recipeDeleteConfirmBody =>
      'Lo que ya registraste en tu diario se conserva.';

  @override
  String get recipeDeleted => 'Receta eliminada.';

  @override
  String get recipeCalcNote =>
      'Calculado en nuestro servidor con los datos de cada ingrediente. Es una estimación orientativa.';

  @override
  String get errorYieldOutOfRange =>
      'El peso final no es coherente con los ingredientes (debe estar entre 0,1 y 4 veces el peso crudo). Revisalo o dejalo vacío.';

  @override
  String get errorNestedRecipe =>
      'Una receta no puede tener otra receta como ingrediente.';

  @override
  String get errorIngredientNotFound =>
      'Algún ingrediente ya no está disponible. Quitalo y volvé a intentar.';

  @override
  String get errorRecipeTooLarge =>
      'La receta supera los 20 kg de ingredientes.';

  @override
  String get shoppingTitle => 'Lista de compras';

  @override
  String get shoppingAddLabel => 'Agregar algo a la lista';

  @override
  String get shoppingAdd => 'Agregar';

  @override
  String get shoppingLabelRequired => 'Escribí qué querés comprar.';

  @override
  String get shoppingEmpty =>
      'Tu lista está vacía. Agregá productos a mano o sumá los ingredientes de tus recetas.';

  @override
  String get shoppingPendingSection => 'Para comprar';

  @override
  String get shoppingCheckedSection => 'Comprado';

  @override
  String get shoppingClearChecked => 'Quitar comprados';

  @override
  String shoppingClearCheckedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Quitar $count productos comprados de la lista?',
      one: '¿Quitar 1 producto comprado de la lista?',
    );
    return '$_temp0';
  }

  @override
  String get shoppingRemove => 'Quitar';

  @override
  String get shoppingItemRemoved => 'Quitado de la lista.';

  @override
  String get shoppingEditTitle => 'Editar producto';

  @override
  String get shoppingLabelField => 'Producto';

  @override
  String get shoppingGramsField => 'Cantidad en gramos (opcional)';

  @override
  String get shoppingGramsInvalid =>
      'Ingresá una cantidad entre 0,01 y 100.000 g, o dejala vacía.';

  @override
  String shoppingGramsValue(String grams) {
    return '$grams g';
  }

  @override
  String shoppingPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios sin sincronizar',
      one: '1 cambio sin sincronizar',
    );
    return '$_temp0';
  }

  @override
  String get shoppingOffline =>
      'Sin conexión: ves tu copia local. Tus cambios se guardan y se sincronizan al volver.';

  @override
  String get shoppingNoData =>
      'Sin conexión. Abrí la lista con internet al menos una vez, o agregá productos ahora.';

  @override
  String get shoppingDropped =>
      'Algunos cambios no se pudieron guardar en el servidor y se descartaron.';

  @override
  String get shoppingFromRecipes => 'Sumar recetas';

  @override
  String get shoppingFromRecipesTitle => 'Sumar ingredientes de recetas';

  @override
  String get shoppingFromRecipesHint =>
      'Elegí cuántas porciones vas a preparar. Sumamos los gramos de cada ingrediente; si ya está en la lista sin comprar, se suman ahí.';

  @override
  String shoppingFromRecipesSubmit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Agregar $count recetas',
      one: 'Agregar 1 receta',
      zero: 'Elegí al menos una receta',
    );
    return '$_temp0';
  }

  @override
  String get shoppingFromRecipesDone =>
      'Agregamos los ingredientes a tu lista.';

  @override
  String get shoppingNeedsConnection =>
      'Para sumar recetas necesitás conexión.';

  @override
  String get shoppingNoRecipes => 'Todavía no tenés recetas.';

  @override
  String shoppingServings(String servings) {
    return '$servings porciones';
  }

  @override
  String get shoppingView => 'Ver lista';

  @override
  String get recipeAddToShopping =>
      'Agregar ingredientes a la lista de compras';

  @override
  String get errorListFull =>
      'Tu lista llegó al máximo de 300 productos. Quitá algunos para seguir.';

  @override
  String get navPlan => 'Plan';

  @override
  String get planTitle => 'Plan semanal';

  @override
  String get planPreviousWeek => 'Semana anterior';

  @override
  String get planNextWeek => 'Semana siguiente';

  @override
  String get planThisWeek => 'Ir a esta semana';

  @override
  String planWeekRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String planDayKcal(String kcal) {
    return '$kcal kcal';
  }

  @override
  String planDayKcalOfTarget(String kcal, String target) {
    return '$kcal de $target kcal';
  }

  @override
  String get planDayIncomplete =>
      'Algunos alimentos no informan calorías: el total puede ser mayor.';

  @override
  String get planToday => 'Hoy';

  @override
  String get planEmptyDay => 'Nada planificado.';

  @override
  String get planAdd => 'Agregar';

  @override
  String planAddSemantics(String date) {
    return 'Agregar al plan del $date';
  }

  @override
  String get planLog => 'Registrar en el diario';

  @override
  String get planLogged => 'Registrado';

  @override
  String get planLoggedMessage => 'Lo registramos en tu diario.';

  @override
  String get planEdit => 'Editar';

  @override
  String get planRemove => 'Quitar del plan';

  @override
  String get planRemoved => 'Quitado del plan.';

  @override
  String planActions(String food) {
    return 'Acciones de $food';
  }

  @override
  String get planEditorNew => 'Planificar comida';

  @override
  String get planEditorEdit => 'Editar ítem del plan';

  @override
  String get planMealField => 'Comida';

  @override
  String get planAmountPortion => 'Porción';

  @override
  String get planAmountGrams => 'Gramos';

  @override
  String get planGramsField => 'Cantidad en gramos';

  @override
  String get planGramsInvalid => 'Ingresá una cantidad entre 0,01 y 5000 g.';

  @override
  String get planQuantityDecrease => 'Menos';

  @override
  String get planQuantityIncrease => 'Más';

  @override
  String planPortionAmount(String quantity, String portion, String grams) {
    return '$quantity × $portion ($grams g)';
  }

  @override
  String planGramsAmount(String grams) {
    return '$grams g';
  }

  @override
  String planEntryKcal(String kcal) {
    return '$kcal kcal';
  }

  @override
  String get planToShopping => 'Generar lista de compras';

  @override
  String get planToShoppingBody =>
      'Sumamos a tu lista de compras lo que necesitan los ítems de esta semana que todavía no registraste. Las recetas se convierten en sus ingredientes.';

  @override
  String get planToShoppingConfirm => 'Generar';

  @override
  String get planToShoppingDone =>
      'Agregamos lo planificado a tu lista de compras.';

  @override
  String get planCalcNote =>
      'Cantidades y calorías calculadas en nuestro servidor con los datos actuales de cada alimento. Son estimaciones orientativas.';

  @override
  String get errorPlanEmpty =>
      'No hay nada planificado sin registrar en esta semana.';

  @override
  String get errorPlanDayFull => 'Ese día ya tiene el máximo de 40 ítems.';

  @override
  String get errorDateOutOfRange =>
      'Esa fecha está fuera del rango permitido: hasta 31 días atrás (y, para el plan, hasta 120 días adelante).';

  @override
  String get habitsTitle => 'Hábitos';

  @override
  String get habitsOpen => 'Hábitos de la semana';

  @override
  String get habitsOpenSubtitle => 'Metas flexibles, sin rachas que se rompen.';

  @override
  String get habitsChoose => 'Elegir hábitos';

  @override
  String get habitsIntro =>
      'Elegí pocos hábitos y cuántos días por semana. Cada semana empieza de cero: no hay rachas que se rompen ni días perdidos.';

  @override
  String get habitsEmpty => 'Todavía no elegiste hábitos.';

  @override
  String get habitLogDay => 'Registrar lo que como';

  @override
  String get habitLogDayHint =>
      'Se marca solo cuando registrás algo en el diario.';

  @override
  String get habitWater => 'Llegar a mi objetivo de agua';

  @override
  String get habitWaterHint => 'Se marca solo con el agua que registrás.';

  @override
  String get habitFiber => 'Llegar a mi objetivo de fibra';

  @override
  String get habitFiberHint =>
      'Se marca solo con tu diario. Si un alimento no informa fibra, ese día queda «sin datos».';

  @override
  String get habitVegetables => 'Comer verduras';

  @override
  String get habitVegetablesHint => 'Lo marcás vos tocando el día.';

  @override
  String get habitMovement => 'Moverme un rato';

  @override
  String get habitMovementHint => 'Lo marcás vos tocando el día.';

  @override
  String get habitUnavailable => 'Completá tu perfil para tener este objetivo.';

  @override
  String habitTargetDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días por semana',
      one: '1 día por semana',
    );
    return '$_temp0';
  }

  @override
  String get habitTargetDecrease => 'Menos días';

  @override
  String get habitTargetIncrease => 'Más días';

  @override
  String habitProgress(int done, int target) {
    return '$done de $target días';
  }

  @override
  String get habitReached => 'Meta de la semana cumplida. ¡Bien ahí!';

  @override
  String get habitInProgress => 'Cada día que sumás cuenta.';

  @override
  String habitPastWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
      zero: 'ningún día',
    );
    return 'Esta semana sumaste $_temp0. La próxima empieza de cero.';
  }

  @override
  String get habitFutureWeek => 'La semana todavía no empezó.';

  @override
  String habitDayDone(String day) {
    return '$day: hecho';
  }

  @override
  String habitDayNotDone(String day) {
    return '$day: sin marcar';
  }

  @override
  String habitDayPending(String day) {
    return '$day: todavía podés';
  }

  @override
  String habitDayNoData(String day) {
    return '$day: sin datos';
  }

  @override
  String habitDayUpcoming(String day) {
    return '$day: próximamente';
  }

  @override
  String get habitDayToggleHint => 'Tocá para marcar o desmarcar';

  @override
  String get reminders => 'Recordatorios';

  @override
  String get remindersHelp =>
      'Avisos suaves en este teléfono, sólo si los activás.';

  @override
  String get remindersTitle => 'Recordatorios';

  @override
  String get remindersIntro =>
      'Activá sólo los que te sirvan. Se programan en este teléfono, sin enviar datos a ningún servidor, y si ya registraste esa comida o llegaste al agua del día, no te avisamos.';

  @override
  String get remindersPrivacy =>
      'Los avisos no muestran calorías ni otros datos de salud, porque pueden verse con el teléfono bloqueado.';

  @override
  String get remindersInexact =>
      'El sistema puede demorar el aviso unos minutos para cuidar la batería.';

  @override
  String get remindersPermissionDenied =>
      'Para recibir recordatorios, permití las notificaciones de Nutri AI en los ajustes del teléfono.';

  @override
  String get remindersPermissionOff =>
      'Las notificaciones de Nutri AI están desactivadas en el teléfono: los recordatorios no van a aparecer.';

  @override
  String get remindersOpenSettings => 'Abrir ajustes';

  @override
  String get remindersChannelName => 'Recordatorios';

  @override
  String get reminderBreakfast => 'Desayuno';

  @override
  String get reminderLunch => 'Almuerzo';

  @override
  String get reminderDinner => 'Cena';

  @override
  String get reminderWater => 'Agua';

  @override
  String get reminderHabits => 'Hábitos del día';

  @override
  String reminderAt(String time) {
    return 'Todos los días a las $time';
  }

  @override
  String reminderChangeTime(String name) {
    return 'Cambiar horario de $name';
  }

  @override
  String get reminderBodyBreakfast =>
      'Cuando puedas, ¿registramos el desayuno?';

  @override
  String get reminderBodyLunch => 'Cuando puedas, ¿registramos el almuerzo?';

  @override
  String get reminderBodyDinner => 'Cuando puedas, ¿registramos la cena?';

  @override
  String get reminderBodyWater =>
      '¿Un vaso de agua? Podés sumarlo en un toque.';

  @override
  String get reminderBodyHabits => 'Si querés, marcá tus hábitos de hoy.';

  @override
  String get navCoach => 'Coach';

  @override
  String get coachTitle => 'Coach';

  @override
  String get coachIntro =>
      'Te ayudo con ideas simples y hábitos a partir de tus registros de los últimos 7 días. No soy un profesional de la salud: no doy diagnósticos, dietas para enfermedades ni cifras de calorías.';

  @override
  String get coachPrivacy =>
      'Las conversaciones no se guardan y se borran al cerrar sesión.';

  @override
  String get coachSimulated =>
      'Modo demo: las respuestas son simuladas, no vienen de un modelo de IA real.';

  @override
  String get coachStarterWeek => '¿Cómo viene mi semana?';

  @override
  String get coachStarterBreakfast => 'Ideas de desayuno';

  @override
  String get coachStarterDinner => 'Ideas de cena rápida';

  @override
  String get coachInputHint => 'Escribí tu pregunta';

  @override
  String get coachSend => 'Enviar';

  @override
  String get coachTyping => 'El coach está escribiendo…';

  @override
  String get coachNewChat => 'Nueva conversación';

  @override
  String coachRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te quedan $count mensajes hoy',
      one: 'Te queda 1 mensaje hoy',
      zero: 'No te quedan mensajes por hoy',
    );
    return '$_temp0';
  }

  @override
  String get coachSafetyTitle => 'Esto es importante';

  @override
  String coachSaveMemory(String text) {
    return 'Guardar en la memoria: «$text»';
  }

  @override
  String get coachMemorySaved => 'Guardado en la memoria del coach';

  @override
  String get coachDismiss => 'No, gracias';

  @override
  String get coachRetry => 'Reintentar';

  @override
  String coachYouSaid(String text) {
    return 'Vos: $text';
  }

  @override
  String coachSaid(String text) {
    return 'Coach: $text';
  }

  @override
  String get memoryTitle => 'Memoria del coach';

  @override
  String get memoryIntro =>
      'Si la activás, el coach recuerda las preferencias que vos elijas (por ejemplo, «soy vegetariana» o «entreno a la mañana») para darte ideas más útiles.';

  @override
  String get memorySwitch => 'Recordar mis preferencias';

  @override
  String get memoryConsentTitle => '¿Activar la memoria?';

  @override
  String get memoryConsentBody =>
      'Se guardan en tu cuenta sólo las notas que agregues o aceptes. No guardamos datos de salud (enfermedades, medicación, alergias) ni tus conversaciones. Podés borrar notas cuando quieras y, si desactivás la memoria, se borran todas.';

  @override
  String get memoryConsentAccept => 'Activar';

  @override
  String get memoryDisableTitle => '¿Desactivar la memoria?';

  @override
  String get memoryDisableBody =>
      'Se borran todas las notas guardadas. No se puede deshacer.';

  @override
  String get memoryDisableConfirm => 'Desactivar y borrar';

  @override
  String get memoryAddHint => 'Agregá una preferencia';

  @override
  String get memoryAdd => 'Agregar';

  @override
  String get memoryEmpty => 'Todavía no hay notas.';

  @override
  String get memoryDelete => 'Borrar nota';

  @override
  String get memoryClearAll => 'Borrar todas las notas';

  @override
  String get memoryClearTitle => '¿Borrar todas las notas?';

  @override
  String get memoryClearConfirm => 'Borrar todo';

  @override
  String memoryCount(int count, int max) {
    return '$count de $max notas';
  }

  @override
  String memoryUsage(int used, int limit) {
    return 'Usaste $used de $limit mensajes en las últimas 24 horas.';
  }

  @override
  String get errorCoachDailyLimit =>
      'Llegaste al límite de mensajes del coach por hoy. Podés volver mañana.';

  @override
  String get errorMemoryDisabled =>
      'Activá la memoria del coach para guardar notas.';

  @override
  String get errorMemorySensitive =>
      'No guardamos datos de salud en la memoria del coach. Podés guardar preferencias, como «no me gusta el pescado».';

  @override
  String get errorMemoryFull =>
      'La memoria del coach está llena. Borrá alguna nota para agregar otra.';

  @override
  String get exportData => 'Exportar mis datos';

  @override
  String get exportDataHelp =>
      'Descargá una copia de todo lo que guardamos sobre vos';

  @override
  String get exportDataTitle => 'Exportar tus datos';

  @override
  String get exportDataBody =>
      'Vamos a generar un archivo JSON con tu cuenta, perfil, comidas, agua, peso, recetas, planes, hábitos y notas del coach. Incluye datos de salud: guardalo en un lugar seguro y compartilo sólo con quien elijas.';

  @override
  String get exportDataConfirm => 'Exportar';

  @override
  String get exportDataDone => 'Exportación lista';

  @override
  String get subscriptionTitle => 'Plan y suscripción';

  @override
  String get subscriptionHelp => 'Tu plan y los límites diarios de IA';

  @override
  String get planFree => 'Plan gratuito';

  @override
  String get planPremium => 'Premium';

  @override
  String planRenewsOn(String date) {
    return 'Se renueva el $date';
  }

  @override
  String planEndsOn(String date) {
    return 'Activo hasta el $date (no se renueva)';
  }

  @override
  String planEndedOn(String date) {
    return 'Premium terminó el $date';
  }

  @override
  String get planNoExpiry => 'Sin vencimiento';

  @override
  String planLimits(int ai, int coach) {
    return 'Por día: $ai análisis con IA y $coach mensajes del coach.';
  }

  @override
  String get premiumIncludes => 'Qué incluye Premium';

  @override
  String get premiumIncludesBody =>
      'Más análisis de comidas con IA y más mensajes con el coach por día. Registrar comidas, agua y peso, las recetas, el plan, los hábitos y la exportación de tus datos son siempre gratis.';

  @override
  String get purchasesUnavailable =>
      'Las compras no están disponibles en esta versión de la app.';

  @override
  String get noOffers => 'No hay planes disponibles en este momento.';

  @override
  String get subscribe => 'Suscribirme';

  @override
  String get restorePurchases => 'Restaurar compras';

  @override
  String get manageInStore =>
      'Podés cancelar o cambiar tu suscripción desde la tienda (App Store o Google Play).';

  @override
  String get subscriptionSandbox =>
      'Entorno de prueba: las compras usan cuentas sandbox de la tienda y no se cobran.';

  @override
  String get subscriptionActivated => '¡Listo! Premium está activo.';

  @override
  String get subscriptionPending =>
      'La tienda confirmó la operación. Premium puede tardar unos minutos en activarse; volvé a abrir esta pantalla más tarde.';

  @override
  String get subscriptionBillingIssue =>
      'La tienda no pudo cobrar la renovación. Actualizá tu medio de pago en la tienda para conservar Premium.';

  @override
  String subscriptionStoreError(String code) {
    return 'La tienda no pudo completar la operación ($code).';
  }

  @override
  String get deleteAccountSubscriptionNote =>
      'Si tenés una suscripción, cancelala en la tienda: eliminar la cuenta no la cancela.';

  @override
  String get healthImportTitle => 'Importar peso desde Salud';

  @override
  String get healthImportHelp =>
      'Traé tu peso desde Apple Salud o Health Connect';

  @override
  String get healthStoreApple => 'Apple Salud';

  @override
  String get healthStoreConnect => 'Health Connect';

  @override
  String healthImportIntro(String store) {
    return 'Podés traer los pesos que ya registraste en $store para no cargarlos dos veces. Vas a ver la lista y elegir cuáles importar.';
  }

  @override
  String get healthImportPrivacy =>
      'Sólo pedimos permiso para leer tu peso; no leemos otros datos ni escribimos nada. Los valores importados quedan marcados como «de Salud». Podés quitar el permiso cuando quieras desde los ajustes del sistema.';

  @override
  String get healthUnsupported =>
      'Este dispositivo no tiene Apple Salud ni Health Connect disponibles.';

  @override
  String get healthNeedsInstall =>
      'Para importar necesitás instalar o actualizar Health Connect desde Google Play.';

  @override
  String get healthInstall => 'Abrir Google Play';

  @override
  String healthRead(int days) {
    return 'Leer pesos de los últimos $days días';
  }

  @override
  String get healthPermissionDenied =>
      'No se otorgó permiso para leer el peso. Podés habilitarlo en Health Connect.';

  @override
  String get healthReadError =>
      'No pudimos leer los datos de Salud. Probá de nuevo.';

  @override
  String healthAlreadyInApp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días ya coinciden con la app.',
      one: '1 día ya coincide con la app.',
    );
    return '$_temp0';
  }

  @override
  String healthOutOfRange(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count valores fuera de rango se omitieron.',
      one: '1 valor fuera de rango se omitió.',
    );
    return '$_temp0';
  }

  @override
  String get healthNothingNew => 'No hay pesos nuevos para importar.';

  @override
  String get healthNothingNewApple =>
      'No hay pesos nuevos para importar. Si no diste permiso, podés habilitarlo en Ajustes › Salud › Acceso a datos.';

  @override
  String healthReplaces(String value) {
    return 'Reemplaza $value cargado en la app';
  }

  @override
  String healthImportSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importar $count pesos',
      one: 'Importar 1 peso',
      zero: 'Elegí qué días importar',
    );
    return '$_temp0';
  }

  @override
  String healthImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importamos $count pesos.',
      one: 'Importamos 1 peso.',
    );
    return '$_temp0';
  }

  @override
  String healthImportedPartial(int done, int failed) {
    return 'Importamos $done; $failed no se pudieron guardar. Probá de nuevo.';
  }

  @override
  String get weightFromHealth => 'De Salud';
}
