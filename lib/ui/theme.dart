import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Paleta inspirada en los diseños de referencia: fondo claro, tarjetas
/// blancas, verde profundo como color principal y lima como acento.
class AppColors {
  /// Modo activo. Lo fija la raíz de la app antes de construir el tema.
  static bool dark = false;
  static Color _c(int light, int night) => Color(dark ? night : light);

  static Color get primary => _c(0xFF12855B, 0xFF2BA673);
  static Color get primaryDark => _c(0xFF0B6A47, 0xFF8FD9B3);
  static Color get mint => _c(0xFFE3F3EA, 0xFF173A2B);
  static Color get mintStrong => _c(0xFFCDEBDB, 0xFF1F4A37);
  static const lime = Color(0xFFA6CE39);
  static Color get background => _c(0xFFF5F8F6, 0xFF0D1210);
  static Color get surface => _c(0xFFFFFFFF, 0xFF161D1A);
  static Color get surfaceAlt => _c(0xFFEFF3F1, 0xFF1E2622);
  static Color get border => _c(0xFFE6ECE8, 0xFF28322D);
  static Color get text => _c(0xFF111714, 0xFFEAF0ED);
  static Color get textMuted => _c(0xFF6B7570, 0xFF9AA7A1);
  static Color get danger => _c(0xFFD93838, 0xFFF26B6B);
}

const String kFont = 'Jakarta';

ThemeData buildTheme() {
  final dark = AppColors.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        primaryContainer: AppColors.mint,
        onPrimaryContainer: AppColors.primaryDark,
        secondary: AppColors.lime,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        onSurfaceVariant: AppColors.textMuted,
        surfaceContainerLowest: AppColors.surface,
        surfaceContainerLow: AppColors.surface,
        surfaceContainer: AppColors.background,
        surfaceContainerHigh: AppColors.surfaceAlt,
        surfaceContainerHighest: AppColors.surfaceAlt,
        outline: dark ? const Color(0xFF5E6B65) : const Color(0xFF9AA5A0),
        outlineVariant: AppColors.border,
        error: AppColors.danger,
      );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: kFont);
  final text = base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text);
  final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(100));

  return base.copyWith(
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: AppColors.background,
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
      foregroundColor: Colors.white,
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
        color: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.text),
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
      thumbColor: const WidgetStatePropertyAll(Colors.white),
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
      headerForegroundColor: Colors.white,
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

/// Colores del semáforo.
const Color kGreen = Color(0xFF1E9E5A);
const Color kYellow = Color(0xFFE5A100);
const Color kRed = Color(0xFFE04848);

/// Colores para montos.
Color expenseColor(BuildContext c) => AppColors.danger;
Color incomeColor(BuildContext c) => AppColors.primary;
