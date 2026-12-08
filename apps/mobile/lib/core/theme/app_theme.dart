import 'package:material_ui/material_ui.dart';

/// Semantic colors for nutrition visuals. Exceeding a target uses
/// [exceeded] (a calm neutral) — never an alarming red.
@immutable
class NutritionColors extends ThemeExtension<NutritionColors> {
  const NutritionColors({
    required this.energy,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.water,
    required this.exceeded,
    required this.track,
  });

  final Color energy;
  final Color protein;
  final Color carbs;
  final Color fat;
  final Color fiber;
  final Color water;
  final Color exceeded;
  final Color track;

  static const light = NutritionColors(
    energy: Color(0xFFC9691F),
    protein: Color(0xFF2F7D8C),
    carbs: Color(0xFFC9691F),
    fat: Color(0xFF8E5B8A),
    fiber: Color(0xFF5E7F2A),
    water: Color(0xFF2F6FA8),
    exceeded: Color(0xFF77736C),
    track: Color(0xFFEAE5DC),
  );

  static const dark = NutritionColors(
    energy: Color(0xFFF6B477),
    protein: Color(0xFF7CC6D3),
    carbs: Color(0xFFF6B477),
    fat: Color(0xFFD3A3CF),
    fiber: Color(0xFFA9C97A),
    water: Color(0xFF8DBDEB),
    exceeded: Color(0xFFA8A49C),
    track: Color(0xFF34383A),
  );

  @override
  NutritionColors copyWith({
    Color? energy,
    Color? protein,
    Color? carbs,
    Color? fat,
    Color? fiber,
    Color? water,
    Color? exceeded,
    Color? track,
  }) => NutritionColors(
    energy: energy ?? this.energy,
    protein: protein ?? this.protein,
    carbs: carbs ?? this.carbs,
    fat: fat ?? this.fat,
    fiber: fiber ?? this.fiber,
    water: water ?? this.water,
    exceeded: exceeded ?? this.exceeded,
    track: track ?? this.track,
  );

  @override
  NutritionColors lerp(NutritionColors? other, double t) {
    if (other == null) return this;
    return NutritionColors(
      energy: Color.lerp(energy, other.energy, t)!,
      protein: Color.lerp(protein, other.protein, t)!,
      carbs: Color.lerp(carbs, other.carbs, t)!,
      fat: Color.lerp(fat, other.fat, t)!,
      fiber: Color.lerp(fiber, other.fiber, t)!,
      water: Color.lerp(water, other.water, t)!,
      exceeded: Color.lerp(exceeded, other.exceeded, t)!,
      track: Color.lerp(track, other.track, t)!,
    );
  }
}

extension NutritionColorsX on BuildContext {
  NutritionColors get nutritionColors =>
      Theme.of(this).extension<NutritionColors>() ?? NutritionColors.light;
}

class AppTheme {
  const AppTheme._();

  static const pine = Color(0xFF1F6F5C);

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: pine,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFCDEBE1),
    onPrimaryContainer: Color(0xFF00382C),
    secondary: Color(0xFFA35418),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFFDCC2),
    onSecondaryContainer: Color(0xFF3A1D00),
    tertiary: Color(0xFF4F6354),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFD2E8D5),
    onTertiaryContainer: Color(0xFF0D1F14),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF9DEDC),
    onErrorContainer: Color(0xFF410E0B),
    surface: Color(0xFFFAF8F5),
    onSurface: Color(0xFF1C1B19),
    onSurfaceVariant: Color(0xFF4D4943),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF5F2EE),
    surfaceContainer: Color(0xFFF0ECE6),
    surfaceContainerHigh: Color(0xFFEAE6DF),
    surfaceContainerHighest: Color(0xFFE4DFD8),
    outline: Color(0xFF7A766F),
    outlineVariant: Color(0xFFD6D1C8),
    inverseSurface: Color(0xFF31302D),
    onInverseSurface: Color(0xFFF4F0EA),
    inversePrimary: Color(0xFF7FD3BC),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF7FD3BC),
    onPrimary: Color(0xFF00382C),
    primaryContainer: Color(0xFF0E5141),
    onPrimaryContainer: Color(0xFFCDEBE1),
    secondary: Color(0xFFF6B477),
    onSecondary: Color(0xFF4A2800),
    secondaryContainer: Color(0xFF6A3B0B),
    onSecondaryContainer: Color(0xFFFFDCC2),
    tertiary: Color(0xFFB6CCB9),
    onTertiary: Color(0xFF223527),
    tertiaryContainer: Color(0xFF384B3D),
    onTertiaryContainer: Color(0xFFD2E8D5),
    error: Color(0xFFF2B8B5),
    onError: Color(0xFF601410),
    errorContainer: Color(0xFF8C1D18),
    onErrorContainer: Color(0xFFF9DEDC),
    surface: Color(0xFF121413),
    onSurface: Color(0xFFE5E2DD),
    onSurfaceVariant: Color(0xFFC9C5BD),
    surfaceContainerLowest: Color(0xFF0D0F0E),
    surfaceContainerLow: Color(0xFF1A1C1B),
    surfaceContainer: Color(0xFF1D201F),
    surfaceContainerHigh: Color(0xFF282B29),
    surfaceContainerHighest: Color(0xFF333634),
    outline: Color(0xFF8F8B84),
    outlineVariant: Color(0xFF45433F),
    inverseSurface: Color(0xFFE5E2DD),
    onInverseSurface: Color(0xFF31302D),
    inversePrimary: pine,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );

  static ThemeData light() => _build(_lightScheme, NutritionColors.light);

  static ThemeData dark() => _build(_darkScheme, NutritionColors.dark);

  static ThemeData _build(ColorScheme scheme, NutritionColors nutrition) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: scheme.brightness,
    );
    final text = base.textTheme.copyWith(
      displaySmall: base.textTheme.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [nutrition],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: rounded,
          textStyle: text.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: rounded,
          textStyle: text.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: rounded,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    );
  }
}
