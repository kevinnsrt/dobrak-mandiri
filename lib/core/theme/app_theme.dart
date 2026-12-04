import 'package:flutter/material.dart';

/// Token warna terverifikasi WCAG AA untuk tema terang & gelap PT. Dobrak Mandiri.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.canvasBg,
    required this.cardBg,
    required this.subtleBg,
    required this.ink,
    required this.mutedInk,
    required this.borderSubtle,
    required this.hairline,
    required this.brand,
    required this.brandText,
    required this.brandTint,
    required this.onBrand,
    required this.onBrandMuted,
    required this.warning,
    required this.warningBg,
    required this.danger,
    required this.dangerBg,
  });

  final Color canvasBg;
  final Color cardBg;
  final Color subtleBg;
  final Color ink;
  final Color mutedInk;
  final Color borderSubtle;
  final Color hairline;
  final Color brand;
  final Color brandText;
  final Color brandTint;
  final Color onBrand;
  final Color onBrandMuted;
  final Color warning;
  final Color warningBg;
  final Color danger;
  final Color dangerBg;

  static const AppPalette light = AppPalette(
    canvasBg: Color(0xFFF6F6F2),
    cardBg: Color(0xFFFFFFFF),
    subtleBg: Color(0xFFECECE6),
    ink: Color(0xFF161B18),
    mutedInk: Color(0xFF525C56),
    borderSubtle: Color(0xFF768079),
    hairline: Color(0xFFDCDFD9),
    brand: Color(0xFF1E5631),
    brandText: Color(0xFF1E5631),
    brandTint: Color(0xFFEAF3EC),
    onBrand: Color(0xFFFFFFFF),
    onBrandMuted: Color(0xFFE6F2EA),
    warning: Color(0xFF9A3412),
    warningBg: Color(0xFFFFF3EB),
    danger: Color(0xFFB91C1C),
    dangerBg: Color(0xFFFEF2F2),
  );

  static const AppPalette dark = AppPalette(
    canvasBg: Color(0xFF111613),
    cardBg: Color(0xFF19201C),
    subtleBg: Color(0xFF232C27),
    ink: Color(0xFFEEF2EE),
    mutedInk: Color(0xFFA9B4AD),
    borderSubtle: Color(0xFF7C8780),
    hairline: Color(0xFF2E3832),
    brand: Color(0xFF206B3E),
    brandText: Color(0xFF7CD8A0),
    brandTint: Color(0xFF1A3324),
    onBrand: Color(0xFFFFFFFF),
    onBrandMuted: Color(0xFFE6F2EA),
    warning: Color(0xFFFDBA74),
    warningBg: Color(0xFF382315),
    danger: Color(0xFFFCA5A5),
    dangerBg: Color(0xFF3B1A1A),
  );

  @override
  AppPalette copyWith({
    Color? canvasBg,
    Color? cardBg,
    Color? subtleBg,
    Color? ink,
    Color? mutedInk,
    Color? borderSubtle,
    Color? hairline,
    Color? brand,
    Color? brandText,
    Color? brandTint,
    Color? onBrand,
    Color? onBrandMuted,
    Color? warning,
    Color? warningBg,
    Color? danger,
    Color? dangerBg,
  }) {
    return AppPalette(
      canvasBg: canvasBg ?? this.canvasBg,
      cardBg: cardBg ?? this.cardBg,
      subtleBg: subtleBg ?? this.subtleBg,
      ink: ink ?? this.ink,
      mutedInk: mutedInk ?? this.mutedInk,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      hairline: hairline ?? this.hairline,
      brand: brand ?? this.brand,
      brandText: brandText ?? this.brandText,
      brandTint: brandTint ?? this.brandTint,
      onBrand: onBrand ?? this.onBrand,
      onBrandMuted: onBrandMuted ?? this.onBrandMuted,
      warning: warning ?? this.warning,
      warningBg: warningBg ?? this.warningBg,
      danger: danger ?? this.danger,
      dangerBg: dangerBg ?? this.dangerBg,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      canvasBg: Color.lerp(canvasBg, other.canvasBg, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      subtleBg: Color.lerp(subtleBg, other.subtleBg, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      brandText: Color.lerp(brandText, other.brandText, t)!,
      brandTint: Color.lerp(brandTint, other.brandTint, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      onBrandMuted: Color.lerp(onBrandMuted, other.onBrandMuted, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}

/// Sistem tema Retail Modern (Terang & Gelap) yang lega, tenang, & aksesibel WCAG AA.
class AppTheme {
  AppTheme._();

  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;

  static const Color primaryGreen = Color(0xFF1E5631);
  static const Color darkGreen = Color(0xFF143D22);
  static const Color lightGreenBg = Color(0xFFEAF3EC);
  static const Color surfaceBg = Color(0xFFF6F6F2);
  static const Color mutedText = Color(0xFF525C56);
  static const Color onPrimaryMuted = Color(0xFFE6F2EA);
  static const Color warningOrange = Color(0xFF9A3412);
  static const Color warningBg = Color(0xFFFFF3EB);
  static const Color dangerRed = Color(0xFFB91C1C);
  static const Color dangerBg = Color(0xFFFEF2F2);

  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static Duration motionDuration(
    BuildContext context, {
    Duration normal = const Duration(milliseconds: 180),
  }) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : normal;
  }

  static ThemeData get lightTheme =>
      _buildTheme(AppPalette.light, Brightness.light);

  static ThemeData get darkTheme =>
      _buildTheme(AppPalette.dark, Brightness.dark);

  static ThemeData _buildTheme(AppPalette p, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: p.brand,
      onPrimary: p.onBrand,
      primaryContainer: p.brandTint,
      onPrimaryContainer: p.brandText,
      secondary: p.warning,
      onSecondary: isDark ? const Color(0xFF1F1308) : Colors.white,
      secondaryContainer: p.warningBg,
      onSecondaryContainer: p.warning,
      error: p.danger,
      onError: isDark ? const Color(0xFF2B0B0B) : Colors.white,
      errorContainer: p.dangerBg,
      onErrorContainer: p.danger,
      surface: p.cardBg,
      onSurface: p.ink,
      onSurfaceVariant: p.mutedInk,
      outline: p.borderSubtle,
      outlineVariant: p.hairline,
    );

    final baseTextTheme = ThemeData(brightness: brightness).textTheme;
    final textTheme = baseTextTheme.copyWith(
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        color: p.ink,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        color: p.ink,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        color: p.ink,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(color: p.ink, height: 1.4),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(color: p.ink, height: 1.4),
      bodySmall:
          baseTextTheme.bodySmall?.copyWith(color: p.mutedInk, height: 1.35),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.canvasBg,
      textTheme: textTheme,
      focusColor: p.brandText.withValues(alpha: 0.16),
      hoverColor: p.brandText.withValues(alpha: 0.06),
      extensions: <ThemeExtension<dynamic>>[p],
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: p.cardBg,
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: IconThemeData(color: p.ink),
        shape: Border(bottom: BorderSide(color: p.hairline, width: 1)),
      ),
      cardTheme: CardThemeData(
        color: p.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: BorderSide(color: p.hairline, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: BorderSide(color: p.hairline, width: 1),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.cardBg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusLg)),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.hairline, thickness: 1),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: p.ink,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return p.subtleBg;
            }
            return p.brand;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return p.mutedInk;
            }
            return p.onBrand;
          }),
          elevation: const WidgetStatePropertyAll(0),
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
          shape: WidgetStateProperty.resolveWith((states) {
            final focused = states.contains(WidgetState.focused);
            return RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusMd),
              side: focused
                  ? BorderSide(color: p.brandText, width: 2)
                  : BorderSide.none,
            );
          }),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return p.mutedInk;
            return p.brandText;
          }),
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return BorderSide(color: p.brandText, width: 2);
            }
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(color: p.hairline, width: 1);
            }
            return BorderSide(color: p.borderSubtle, width: 1.2);
          }),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusMd),
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.brandText,
          minimumSize: const Size(48, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.subtleBg,
        selectedColor: p.brand,
        disabledColor: p.subtleBg,
        labelStyle: TextStyle(color: p.ink, fontSize: 13),
        secondaryLabelStyle: TextStyle(
          color: p.onBrand,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(color: p.borderSubtle, width: 1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSm),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.subtleBg,
        labelStyle: TextStyle(color: p.mutedInk),
        hintStyle: TextStyle(color: p.mutedInk),
        helperStyle: TextStyle(color: p.mutedInk, fontSize: 12),
        errorStyle: TextStyle(color: p.danger, fontWeight: FontWeight.w600),
        prefixIconColor: p.mutedInk,
        suffixIconColor: p.mutedInk,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: p.borderSubtle, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: p.borderSubtle, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: p.brandText, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: p.danger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: p.danger, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.cardBg,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.brandTint,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? p.brandText : p.mutedInk,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? p.brandText : p.mutedInk,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.cardBg,
        indicatorColor: p.brandTint,
        selectedIconTheme: IconThemeData(color: p.brandText),
        unselectedIconTheme: IconThemeData(color: p.mutedInk),
        selectedLabelTextStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: p.brandText,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: p.mutedInk,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: p.hairline, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.ink,
        contentTextStyle: TextStyle(color: p.cardBg),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
      ),
    );
  }
}
