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
  final Color heroBg;
  final Color heroText;
  final Color heroSubtext;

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
    required this.heroBg,
    required this.heroText,
    required this.heroSubtext,
  });

  static const light = HisoblyPalette(
    canvas: Color(0xFFF6F4EF),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEEEAE1),
    hairline: Color(0xFFE5DFD3),
    ink: Color(0xFF141917),
    inkSecondary: Color(0xFF5D6560),
    inkTertiary: Color(0xFF8C928D),
    brand: Color(0xFF0F4C3A),
    brandSoft: Color(0xFFE6F1EC),
    brandOn: Color(0xFFFDFCF9),
    debt: Color(0xFFB8422B),
    debtSoft: Color(0xFFFCEEEB),
    paid: Color(0xFF0F7A53),
    paidSoft: Color(0xFFE8F6F0),
    brass: Color(0xFF9A6B16),
    brassSoft: Color(0xFFFBF3E2),
    heroBg: Color(0xFF113F31),
    heroText: Color(0xFFF7F4EE),
    heroSubtext: Color(0xFFAEC7BE),
  );

  static const dark = HisoblyPalette(
    canvas: Color(0xFF0E1211),
    surface: Color(0xFF161C1A),
    surfaceMuted: Color(0xFF1F2724),
    hairline: Color(0xFF28322E),
    ink: Color(0xFFF2EFE9),
    inkSecondary: Color(0xFFA0AAA4),
    inkTertiary: Color(0xFF6E7872),
    brand: Color(0xFF3CB98E),
    brandSoft: Color(0xFF163028),
    brandOn: Color(0xFF091410),
    debt: Color(0xFFEE7E66),
    debtSoft: Color(0xFF2F1B17),
    paid: Color(0xFF4CC998),
    paidSoft: Color(0xFF142D23),
    brass: Color(0xFFE3B85B),
    brassSoft: Color(0xFF2E2615),
    heroBg: Color(0xFF152E25),
    heroText: Color(0xFFF6F4EF),
    heroSubtext: Color(0xFF9AC0B1),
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
    Color? heroBg,
    Color? heroText,
    Color? heroSubtext,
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
      heroBg: heroBg ?? this.heroBg,
      heroText: heroText ?? this.heroText,
      heroSubtext: heroSubtext ?? this.heroSubtext,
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
      heroBg: Color.lerp(heroBg, other.heroBg, t)!,
      heroText: Color.lerp(heroText, other.heroText, t)!,
      heroSubtext: Color.lerp(heroSubtext, other.heroSubtext, t)!,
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

    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.brand,
      onPrimary: p.brandOn,
      secondary: p.paid,
      onSecondary: p.brandOn,
      error: p.debt,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.canvas,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.ink,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.hairline,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.ink,
        contentTextStyle: TextStyle(
          color: p.canvas,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.hairline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.brand, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.debt, width: 1.4),
        ),
        hintStyle: TextStyle(color: p.inkTertiary, fontSize: 14.5),
        labelStyle: TextStyle(color: p.inkSecondary, fontSize: 14),
      ),
    );
  }
}
