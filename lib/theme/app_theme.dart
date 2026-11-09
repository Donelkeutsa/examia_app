import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Palette ExamIA : bleu franc sur blanc (identité "app scolaire"),
/// définie à la main plutôt qu'avec ColorScheme.fromSeed() qui donne
/// des tons trop grisés en Material 3.
class AppColors {
  static const Color primaryBlue = Color(0xFF1957C2);
  static const Color primaryBlueDark = Color(0xFF0F3D8A);
  static const Color lightBlueSurface = Color(0xFFEAF1FC);
  static const Color background = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF1A1D23);
  static const Color textMuted = Color(0xFF5C6470);

  static const Color darkBackground = Color(0xFF0E1116);
  static const Color darkSurface = Color(0xFF171A21);
  static const Color darkAccent = Color(0xFF5B8DEF);
}

/// Espacements (multiples de 4) : une seule source pour tous les
/// écrans, au lieu de valeurs choisies au cas par cas.
class Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Marge horizontale de tous les contenus d'écran.
  static const double page = 16;
}

class Radii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double pill = 999;
}

/// Couleurs de statut (succès / avertissement) absentes du ColorScheme
/// Material : exposées par une extension de thème pour ne plus écrire
/// Colors.green / Colors.red en dur dans les écrans.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;

  const StatusColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
  });

  static const light = StatusColors(
    success: Color(0xFF1E7B45),
    onSuccess: Colors.white,
    successContainer: Color(0xFFE3F4EA),
    onSuccessContainer: Color(0xFF0E4A28),
    warning: Color(0xFFB45309),
    warningContainer: Color(0xFFFFF1DC),
    onWarningContainer: Color(0xFF6B3200),
  );

  static const dark = StatusColors(
    success: Color(0xFF6FD39A),
    onSuccess: Color(0xFF00391C),
    successContainer: Color(0xFF123A25),
    onSuccessContainer: Color(0xFFB8F0CD),
    warning: Color(0xFFF5B25A),
    warningContainer: Color(0xFF3F2A0C),
    onWarningContainer: Color(0xFFFFDDB0),
  );

  static StatusColors of(BuildContext context) =>
      Theme.of(context).extension<StatusColors>() ?? light;

  @override
  StatusColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? warningContainer,
    Color? onWarningContainer,
  }) {
    return StatusColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
    );
  }

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
    );
  }
}

class AppTheme {
  static const _textTheme = TextTheme(
    headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
    titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    bodyLarge: TextStyle(fontSize: 16, height: 1.4),
    bodyMedium: TextStyle(fontSize: 14, height: 1.4),
    bodySmall: TextStyle(fontSize: 12.5, height: 1.35),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
  );

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
    required Color scaffold,
    required Color card,
    required Color cardBorder,
    required Color fieldFill,
    required Color muted,
    required StatusColors status,
  }) {
    final text = _textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      textTheme: text.copyWith(
        bodySmall: text.bodySmall?.copyWith(color: muted),
      ),
      extensions: [status],
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(color: cardBorder),
        ),
        margin: const EdgeInsets.symmetric(horizontal: Space.page, vertical: 6),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.xs,
        ),
        iconColor: scheme.primary,
        titleTextStyle: text.titleSmall?.copyWith(color: scheme.onSurface),
        subtitleTextStyle: text.bodySmall?.copyWith(color: muted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: BorderSide(color: scheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          textStyle: text.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fieldFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        side: BorderSide.none,
        labelStyle: text.labelMedium,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
        height: 68,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      dividerTheme: DividerThemeData(color: cardBorder, space: 1),
    );
  }

  static final ThemeData light = _build(
    brightness: Brightness.light,
    scaffold: AppColors.background,
    card: Colors.white,
    cardBorder: const Color(0xFFE5E9EF),
    fieldFill: AppColors.lightBlueSurface,
    muted: AppColors.textMuted,
    status: StatusColors.light,
    scheme: const ColorScheme.light(
      primary: AppColors.primaryBlue,
      onPrimary: Colors.white,
      primaryContainer: AppColors.lightBlueSurface,
      onPrimaryContainer: AppColors.primaryBlueDark,
      secondary: AppColors.primaryBlueDark,
      onSecondary: Colors.white,
      tertiary: Color(0xFFB45309),
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFFFFF1DC),
      onTertiaryContainer: Color(0xFF6B3200),
      surface: AppColors.background,
      onSurface: AppColors.textDark,
      onSurfaceVariant: AppColors.textMuted,
      surfaceContainerHighest: Color(0xFFF1F4F8),
      error: Color(0xFFBA1A1A),
      onError: Colors.white,
      errorContainer: Color(0xFFFDE7E7),
      onErrorContainer: Color(0xFF690005),
      outline: Color(0xFFD7DCE3),
    ),
  );

  static final ThemeData dark = _build(
    brightness: Brightness.dark,
    scaffold: AppColors.darkBackground,
    card: AppColors.darkSurface,
    cardBorder: const Color(0xFF262B33),
    fieldFill: const Color(0xFF1E2A3F),
    muted: const Color(0xFFA3ACB9),
    status: StatusColors.dark,
    scheme: const ColorScheme.dark(
      primary: AppColors.darkAccent,
      onPrimary: Color(0xFF06214F),
      primaryContainer: Color(0xFF1E2A3F),
      onPrimaryContainer: Color(0xFFBFD3FF),
      secondary: AppColors.darkAccent,
      onSecondary: Color(0xFF06214F),
      tertiary: Color(0xFFF5B25A),
      onTertiary: Color(0xFF3F2A0C),
      tertiaryContainer: Color(0xFF3F2A0C),
      onTertiaryContainer: Color(0xFFFFDDB0),
      surface: AppColors.darkSurface,
      onSurface: Color(0xFFE8ECF2),
      onSurfaceVariant: Color(0xFFA3ACB9),
      surfaceContainerHighest: Color(0xFF232833),
      error: Color(0xFFFFB4AB),
      onError: Color(0xFF690005),
      errorContainer: Color(0xFF4A1414),
      onErrorContainer: Color(0xFFFFDAD6),
      outline: Color(0xFF3A404B),
    ),
  );
}

/// Mode clair/sombre, mémorisé d'un lancement à l'autre dans le
/// stockage sécurisé déjà utilisé pour le jeton (pas de dépendance en
/// plus). Appeler [chargerThemeMode] avant runApp().
final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier(
  ThemeMode.light,
);

const _cleTheme = "theme_mode";
const _stockage = FlutterSecureStorage();

Future<void> chargerThemeMode() async {
  try {
    final v = await _stockage.read(key: _cleTheme);
    if (v == "dark") themeModeNotifier.value = ThemeMode.dark;
  } catch (_) {
    // Lecture impossible : on garde le mode clair.
  }
  themeModeNotifier.addListener(() async {
    try {
      await _stockage.write(
        key: _cleTheme,
        value: themeModeNotifier.value == ThemeMode.dark ? "dark" : "light",
      );
    } catch (_) {}
  });
}
