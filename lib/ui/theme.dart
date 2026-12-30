import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Paleta neutra: tinta sobre blanco (o al revés en modo oscuro). El color lo
/// ponen las tarjetas, cuentas y categorías del usuario; fuera de eso solo hay
/// azul para lo que entra o va al día, y rojo para deudas y atrasos.
class AppColors {
  /// Modo activo. Lo fija la raíz de la app antes de construir el tema.
  static bool dark = false;
  static Color _c(int light, int night) => Color(dark ? night : light);

  static Color get primary => _c(0xFF18181B, 0xFFF4F4F5);
  static Color get onPrimary => _c(0xFFFFFFFF, 0xFF18181B);

  /// Fondo suave para íconos y elementos elegidos.
  static Color get tint => _c(0xFFEBEBEE, 0xFF2C2C31);
  static Color get background => _c(0xFFF5F5F6, 0xFF0C0C0E);
  static Color get surface => _c(0xFFFFFFFF, 0xFF18181B);
  static Color get surfaceAlt => _c(0xFFECECEE, 0xFF27272B);
  static Color get border => _c(0xFFE3E3E6, 0xFF2E2E33);
  static Color get text => _c(0xFF131316, 0xFFF4F4F5);
  static Color get textMuted => _c(0xFF66666E, 0xFFA3A3AB);
  static Color get income => _c(0xFF1F57D6, 0xFF84AAFF);
  static Color get danger => _c(0xFFD12F2F, 0xFFFF7A75);

  /// Color elegido por el usuario usado como ícono o barra sobre una
  /// superficie: en modo oscuro aclara los tonos que no se verían.
  static Color onSurface(Color c) =>
      dark && c.computeLuminance() < 0.12 ? Color.lerp(c, const Color(0xFFFFFFFF), 0.45)! : c;
}

const String kFont = 'Jakarta';

ThemeData buildTheme() {
  final dark = AppColors.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: dark ? Brightness.dark : Brightness.light,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.tint,
        onPrimaryContainer: AppColors.primary,
        secondary: AppColors.primary,
        onSecondary: AppColors.onPrimary,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        onSurfaceVariant: AppColors.textMuted,
        surfaceContainerLowest: AppColors.surface,
        surfaceContainerLow: AppColors.surface,
        surfaceContainer: AppColors.background,
        surfaceContainerHigh: AppColors.surfaceAlt,
        surfaceContainerHighest: AppColors.surfaceAlt,
        outline: dark ? const Color(0xFF62626A) : const Color(0xFF9C9CA4),
        outlineVariant: AppColors.border,
        error: AppColors.danger,
      );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: kFont);
  final text = base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text);
  final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(100));

  return base.copyWith(
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: AppColors.background,
    // Transición nativa de Android, con vista previa al deslizar para volver.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: PredictiveBackPageTransitionsBuilder()},
    ),
    textTheme: text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: kFont, fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text),
      iconTheme: IconThemeData(color: AppColors.text),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
    ),
    // Botones de ícono circulares con borde suave (atrás, ajustes...).
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        side: BorderSide(color: AppColors.border),
        disabledBackgroundColor: AppColors.surface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: AppColors.border),
      ),
    ),
    dividerTheme: DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      labelStyle: TextStyle(color: AppColors.textMuted),
      floatingLabelStyle: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.danger),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: pill,
        minimumSize: const Size(64, 50),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        textStyle: const TextStyle(fontFamily: kFont, fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: pill,
        minimumSize: const Size(64, 50),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        side: BorderSide(color: AppColors.border),
        textStyle: const TextStyle(fontFamily: kFont, fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontFamily: kFont, fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.onPrimary,
      elevation: 4,
      shape: StadiumBorder(),
    ),
    chipTheme: ChipThemeData(
      shape: pill,
      side: BorderSide(color: AppColors.border),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      labelStyle: TextStyle(
        fontFamily: kFont,
        fontWeight: FontWeight.w600,
        color: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.onPrimary : AppColors.text),
      ),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16),
      titleTextStyle: TextStyle(fontFamily: kFont, fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.text),
      subtitleTextStyle: TextStyle(fontFamily: kFont, fontSize: 13, color: AppColors.textMuted),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.surfaceAlt,
      ),
      thumbColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.onPrimary : AppColors.textMuted,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? AppColors.surfaceAlt : AppColors.text,
      contentTextStyle: const TextStyle(fontFamily: kFont, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: AppColors.primary),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: AppColors.primary,
      headerForegroundColor: AppColors.onPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

/// Sombra suave para tarjetas destacadas y la barra de navegación.
List<BoxShadow> get kSoftShadow => [
  BoxShadow(
    color: AppColors.dark ? const Color(0x66000000) : const Color(0x14000000),
    blurRadius: 24,
    offset: const Offset(0, 8),
  ),
];

/// Colores del semáforo: al día, por vencer y vencido.
const Color kOk = Color(0xFF3D7BF0);
const Color kYellow = Color(0xFFE5A100);
const Color kRed = Color(0xFFE04848);

/// Colores para montos.
/// El gasto es lo habitual y va en el color del texto; destaca lo que entra.
Color expenseColor(BuildContext c) => AppColors.text;
Color incomeColor(BuildContext c) => AppColors.income;
