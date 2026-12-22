import 'package:material_ui/material_ui.dart';

class HisoblyPalette extends ThemeExtension<HisoblyPalette> {
  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color hairline;
  final Color ink;
  final Color inkSecondary;
  final Color inkTertiary;
  final Color brand;
  final Color brandSoft;
  final Color brandOn;
  final Color debt;
  final Color debtSoft;
  final Color paid;
  final Color paidSoft;
  final Color brass;
  final Color brassSoft;

  const HisoblyPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.hairline,
    required this.ink,
    required this.inkSecondary,
    required this.inkTertiary,
    required this.brand,
    required this.brandSoft,
    required this.brandOn,
    required this.debt,
    required this.debtSoft,
    required this.paid,
    required this.paidSoft,
    required this.brass,
    required this.brassSoft,
  });

  /// Classic neutral banking palette (light)
  static const light = HisoblyPalette(
    canvas: Color(0xFFF5F6F8),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEEF0F4),
    hairline: Color(0xFFE2E6EC),
    ink: Color(0xFF111827),
    inkSecondary: Color(0xFF6B7280),
    inkTertiary: Color(0xFF9CA3AF),
    brand: Color(0xFF1B365D),
    brandSoft: Color(0xFFECF1F7),
    brandOn: Color(0xFFFFFFFF),
    debt: Color(0xFFC2352B),
    debtSoft: Color(0xFFFDF2F1),
    paid: Color(0xFF157F3C),
    paidSoft: Color(0xFFEFFAF3),
    brass: Color(0xFF9A6700),
    brassSoft: Color(0xFFFFF8E6),
  );

  /// Classic dark neutral palette
  static const dark = HisoblyPalette(
    canvas: Color(0xFF0D1117),
    surface: Color(0xFF161B22),
    surfaceMuted: Color(0xFF21262D),
    hairline: Color(0xFF30363D),
    ink: Color(0xFFF0F6FC),
    inkSecondary: Color(0xFF8B949E),
    inkTertiary: Color(0xFF6E7681),
    brand: Color(0xFF60A5FA),
    brandSoft: Color(0xFF17253B),
    brandOn: Color(0xFF0A1424),
    debt: Color(0xFFF87171),
    debtSoft: Color(0xFF2D1919),
    paid: Color(0xFF4ADE80),
    paidSoft: Color(0xFF12281C),
    brass: Color(0xFFFBBF24),
    brassSoft: Color(0xFF2C2311),
  );

  @override
  HisoblyPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? hairline,
    Color? ink,
    Color? inkSecondary,
    Color? inkTertiary,
    Color? brand,
    Color? brandSoft,
    Color? brandOn,
    Color? debt,
    Color? debtSoft,
    Color? paid,
    Color? paidSoft,
    Color? brass,
    Color? brassSoft,
  }) {
    return HisoblyPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      hairline: hairline ?? this.hairline,
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkTertiary: inkTertiary ?? this.inkTertiary,
      brand: brand ?? this.brand,
      brandSoft: brandSoft ?? this.brandSoft,
      brandOn: brandOn ?? this.brandOn,
      debt: debt ?? this.debt,
      debtSoft: debtSoft ?? this.debtSoft,
      paid: paid ?? this.paid,
      paidSoft: paidSoft ?? this.paidSoft,
      brass: brass ?? this.brass,
      brassSoft: brassSoft ?? this.brassSoft,
    );
  }

  @override
  HisoblyPalette lerp(ThemeExtension<HisoblyPalette>? other, double t) {
    if (other is! HisoblyPalette) return this;
    return HisoblyPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkTertiary: Color.lerp(inkTertiary, other.inkTertiary, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      brandSoft: Color.lerp(brandSoft, other.brandSoft, t)!,
      brandOn: Color.lerp(brandOn, other.brandOn, t)!,
      debt: Color.lerp(debt, other.debt, t)!,
      debtSoft: Color.lerp(debtSoft, other.debtSoft, t)!,
      paid: Color.lerp(paid, other.paid, t)!,
      paidSoft: Color.lerp(paidSoft, other.paidSoft, t)!,
      brass: Color.lerp(brass, other.brass, t)!,
      brassSoft: Color.lerp(brassSoft, other.brassSoft, t)!,
    );
  }
}

extension HisoblyThemeX on BuildContext {
  HisoblyPalette get palette =>
      Theme.of(this).extension<HisoblyPalette>() ?? HisoblyPalette.light;
}

class HisoblyTheme {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static ThemeData build({required bool dark}) {
    final p = dark ? HisoblyPalette.dark : HisoblyPalette.light;
    final brightness = dark ? Brightness.dark : Brightness.light;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: p.brand,
        onPrimary: p.brandOn,
        secondary: p.paid,
        onSecondary: p.brandOn,
        error: p.debt,
        onError: Colors.white,
        surface: p.surface,
        onSurface: p.ink,
      ),
      scaffoldBackgroundColor: p.canvas,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.ink,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        shape: Border(bottom: BorderSide(color: p.hairline, width: 1)),
      ),
      dividerTheme: DividerThemeData(
        color: p.hairline,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.ink,
        contentTextStyle: TextStyle(color: p.canvas, fontSize: 13, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: p.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: p.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: p.brand, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: p.debt, width: 1.2),
        ),
        hintStyle: TextStyle(color: p.inkTertiary, fontSize: 13.5),
        labelStyle: TextStyle(color: p.inkSecondary, fontSize: 13),
      ),
    );
  }
}
