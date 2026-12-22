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
  final Color brandHover;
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
    required this.brandHover,
    required this.brandSoft,
    required this.brandOn,
    required this.debt,
    required this.debtSoft,
    required this.paid,
    required this.paidSoft,
    required this.brass,
    required this.brassSoft,
  });

  /// Classic soothing porcelain & steel-navy palette (easy on the eyes)
  static const light = HisoblyPalette(
    canvas: Color(0xFFF3F4F6),
    surface: Color(0xFFFCFDFE),
    surfaceMuted: Color(0xFFECEFF3),
    hairline: Color(0xFFDDE2E8),
    ink: Color(0xFF1F2933),
    inkSecondary: Color(0xFF5E6A77),
    inkTertiary: Color(0xFF8C96A2),
    brand: Color(0xFF2B4C7E),
    brandHover: Color(0xFF233E68),
    brandSoft: Color(0xFFEDF2F8),
    brandOn: Color(0xFFFFFFFF),
    debt: Color(0xFFB63E34),
    debtSoft: Color(0xFFFBEEEC),
    paid: Color(0xFF1F7A52),
    paidSoft: Color(0xFFEAF5EF),
    brass: Color(0xFF9A6D1F),
    brassSoft: Color(0xFFFAF3E3),
  );

  /// Classic calm slate dark mode (no harsh pure-black glare)
  static const dark = HisoblyPalette(
    canvas: Color(0xFF11151B),
    surface: Color(0xFF1A2029),
    surfaceMuted: Color(0xFF242B36),
    hairline: Color(0xFF2E3744),
    ink: Color(0xFFE6EAF0),
    inkSecondary: Color(0xFF9AA5B4),
    inkTertiary: Color(0xFF6E7A89),
    brand: Color(0xFF6B9AD4),
    brandHover: Color(0xFF82ACE0),
    brandSoft: Color(0xFF1D2C40),
    brandOn: Color(0xFF0E1621),
    debt: Color(0xFFEA786E),
    debtSoft: Color(0xFF331F1E),
    paid: Color(0xFF52C18B),
    paidSoft: Color(0xFF162C22),
    brass: Color(0xFFE3BA61),
    brassSoft: Color(0xFF312816),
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
    Color? brandHover,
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
      brandHover: brandHover ?? this.brandHover,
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
      brandHover: Color.lerp(brandHover, other.brandHover, t)!,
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
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor: p.brand,
          foregroundColor: p.brandOn,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          elevation: 0,
          side: BorderSide(color: p.hairline),
          foregroundColor: p.ink,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: p.hairline),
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
          borderSide: BorderSide(color: p.debt, width: 1.3),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: p.debt, width: 1.5),
        ),
        hintStyle: TextStyle(color: p.inkTertiary, fontSize: 13.5),
        labelStyle: TextStyle(color: p.inkSecondary, fontSize: 13),
      ),
    );
  }
}
