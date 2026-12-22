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

  /// Research-backed eye-comfort light palette (Mercury / Stripe principles):
  /// warm off-white stone reduces glare vs pure white; muted forest-teal anchors trust;
  /// semantic red/green are reserved strictly for financial status signals.
  static const light = HisoblyPalette(
    canvas: Color(0xFFF6F5F1),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEFEDE7),
    hairline: Color(0xFFE4E1D9),
    ink: Color(0xFF1C2126),
    inkSecondary: Color(0xFF5D6670),
    inkTertiary: Color(0xFF8A929B),
    brand: Color(0xFF165A4C),
    brandHover: Color(0xFF11473C),
    brandSoft: Color(0xFFEAF3F0),
    brandOn: Color(0xFFFFFFFF),
    debt: Color(0xFFB53D34),
    debtSoft: Color(0xFFFBF0EE),
    paid: Color(0xFF1C7A54),
    paidSoft: Color(0xFFECF6F1),
    brass: Color(0xFF946918),
    brassSoft: Color(0xFFFAF3E4),
  );

  /// Research-backed eye-comfort dark palette:
  /// lifted matte slate avoids pitch-black halation; softened ivory ink reduces strain.
  static const dark = HisoblyPalette(
    canvas: Color(0xFF14181E),
    surface: Color(0xFF1C212A),
    surfaceMuted: Color(0xFF252B36),
    hairline: Color(0xFF2E3542),
    ink: Color(0xFFE7EBF0),
    inkSecondary: Color(0xFF9AA4B2),
    inkTertiary: Color(0xFF6F7A89),
    brand: Color(0xFF5BB39E),
    brandHover: Color(0xFF72C2AF),
    brandSoft: Color(0xFF17302B),
    brandOn: Color(0xFF0C1A17),
    debt: Color(0xFFE87C73),
    debtSoft: Color(0xFF332020),
    paid: Color(0xFF5BC495),
    paidSoft: Color(0xFF162E24),
    brass: Color(0xFFE0B861),
    brassSoft: Color(0xFF302817),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          elevation: 0,
          side: BorderSide(color: p.hairline),
          foregroundColor: p.ink,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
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
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: p.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: p.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: p.brand, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: p.debt, width: 1.3),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: p.debt, width: 1.5),
        ),
        hintStyle: TextStyle(color: p.inkTertiary, fontSize: 13.5),
        labelStyle: TextStyle(color: p.inkSecondary, fontSize: 13),
      ),
    );
  }
}
