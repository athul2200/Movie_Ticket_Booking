import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:booking/core/constants/app_constants.dart';

class ThemeController extends ChangeNotifier {
  ThemeController._();

  static final ThemeController instance = ThemeController._();
  static const _preferenceKey = 'movix_theme_mode';

  ThemeMode _mode = ThemeMode.light;
  ThemeMode get mode => _mode;

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    _mode = preferences.getString(_preferenceKey) == 'dark'
        ? ThemeMode.dark
        : ThemeMode.light;
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _preferenceKey,
      mode == ThemeMode.dark ? 'dark' : 'light',
    );
  }
}

@immutable
class MovixPalette extends ThemeExtension<MovixPalette> {
  final Color background;
  final Color secondaryBackground;
  final Color surface;
  final Color card;
  final Color input;
  final Color inputBorder;
  final Color accent;
  final Color accentStrong;
  final Color onAccent;
  final Color accentSoft;
  final Color onAccentSoft;
  final Color accentOnMedia;
  final Color textPrimary;
  final Color textSecondary;
  final Color textHint;
  final Color inputHint;
  final Color divider;
  final Color navInactive;

  const MovixPalette({
    required this.background,
    required this.secondaryBackground,
    required this.surface,
    required this.card,
    required this.input,
    required this.inputBorder,
    required this.accent,
    required this.accentStrong,
    required this.onAccent,
    required this.accentSoft,
    required this.onAccentSoft,
    required this.accentOnMedia,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.inputHint,
    required this.divider,
    required this.navInactive,
  });

  static const light = MovixPalette(
    background: Color(0xFFF7F7F8),
    secondaryBackground: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    card: Color(0xFFF0F1F3),
    input: Color(0xFFFFFFFF),
    inputBorder: Color(0xFF5FA8A0),
    accent: Color(0xFF0F766E),
    accentStrong: Color(0xFF115E59),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFD8F3EF),
    onAccentSoft: Color(0xFF134E4A),
    accentOnMedia: Color(0xFF5EEAD4),
    textPrimary: Color(0xFF171717),
    textSecondary: Color(0xFF50545B),
    textHint: Color(0xFF666B73),
    inputHint: Color(0xFF666B73),
    divider: Color(0xFFD5D7DB),
    navInactive: Color(0xFF60656D),
  );

  static const dark = MovixPalette(
    background: Color(0xFF000000),
    secondaryBackground: Color(0xFF0D0D0D),
    surface: Color(0xFF1E1E1E),
    card: Color(0xFF2C2C2C),
    input: Color(0xFF050505),
    inputBorder: Color(0xFF286B65),
    accent: Color(0xFF2DD4BF),
    accentStrong: Color(0xFF5EEAD4),
    onAccent: Color(0xFF062A28),
    accentSoft: Color(0xFF123D3A),
    onAccentSoft: Color(0xFFA7F3E9),
    accentOnMedia: Color(0xFF5EEAD4),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFBDBDBD),
    textHint: Color(0xFF757575),
    inputHint: Color(0xFFC6AD65),
    divider: Color(0xFF424242),
    navInactive: Color(0xFF757575),
  );

  @override
  MovixPalette copyWith({
    Color? background,
    Color? secondaryBackground,
    Color? surface,
    Color? card,
    Color? input,
    Color? inputBorder,
    Color? accent,
    Color? accentStrong,
    Color? onAccent,
    Color? accentSoft,
    Color? onAccentSoft,
    Color? accentOnMedia,
    Color? textPrimary,
    Color? textSecondary,
    Color? textHint,
    Color? inputHint,
    Color? divider,
    Color? navInactive,
  }) => MovixPalette(
    background: background ?? this.background,
    secondaryBackground: secondaryBackground ?? this.secondaryBackground,
    surface: surface ?? this.surface,
    card: card ?? this.card,
    input: input ?? this.input,
    inputBorder: inputBorder ?? this.inputBorder,
    accent: accent ?? this.accent,
    accentStrong: accentStrong ?? this.accentStrong,
    onAccent: onAccent ?? this.onAccent,
    accentSoft: accentSoft ?? this.accentSoft,
    onAccentSoft: onAccentSoft ?? this.onAccentSoft,
    accentOnMedia: accentOnMedia ?? this.accentOnMedia,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textHint: textHint ?? this.textHint,
    inputHint: inputHint ?? this.inputHint,
    divider: divider ?? this.divider,
    navInactive: navInactive ?? this.navInactive,
  );

  @override
  MovixPalette lerp(ThemeExtension<MovixPalette>? other, double t) {
    if (other is! MovixPalette) return this;
    return MovixPalette(
      background: Color.lerp(background, other.background, t)!,
      secondaryBackground: Color.lerp(secondaryBackground, other.secondaryBackground, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      card: Color.lerp(card, other.card, t)!,
      input: Color.lerp(input, other.input, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentStrong: Color.lerp(accentStrong, other.accentStrong, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      onAccentSoft: Color.lerp(onAccentSoft, other.onAccentSoft, t)!,
      accentOnMedia: Color.lerp(accentOnMedia, other.accentOnMedia, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textHint: Color.lerp(textHint, other.textHint, t)!,
      inputHint: Color.lerp(inputHint, other.inputHint, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      navInactive: Color.lerp(navInactive, other.navInactive, t)!,
    );
  }
}

extension MovixPaletteContext on BuildContext {
  MovixPalette get movixPalette => Theme.of(this).extension<MovixPalette>()!;
}

/// ============================================================
/// App Theme — Colors, Typography & ThemeData
/// All values extracted from Figma design
/// ============================================================

class AppColors {
  // ── Primary brand colour — Golden Yellow ─────────────────────────
  static const Color primary     = Color(0xFFFFC107); // #FFC107 Golden Yellow
  static const Color primaryDark = Color(0xFFFBC02D); // Darker gold
  static const Color highlightGold = Color(0xFFFFD740); // #FFD740 Bright Gold (hover/focus)

  // ── Backgrounds ──────────────────────────────────────────────────
  static const Color background          = Color(0xFF000000); // Primary black
  static const Color secondaryBackground = Color(0xFF0D0D0D); // Auth screen bg
  static const Color surface             = Color(0xFF1E1E1E); // Cards / Owner panels
  static const Color cardBackground      = Color(0xFF2C2C2C);

  // ── Auth input field colours ──────────────────────────────────────
  static const Color inputBg     = Color(0xFF050505); // Input fill
  static const Color inputBorder = Color(0xFF8C7535); // Muted Gold border
  static const Color placeholder = Color(0xFFC6AD65); // Warm Gold hint text

  // ── Text colours ─────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFBDBDBD);
  static const Color textWhite     = Color(0xFFFFFFFF);
  static const Color textBlack     = Color(0xFF000000);
  static const Color textOnYellow  = Color(0xFF000000);
  static const Color textOnWhite   = Color(0xFF000000);
  static const Color textOnDark    = Color(0xFFFFFFFF);
  static const Color textHint      = Color(0xFF757575);

  /// Returns the contrasting text colour for a given background.
  static Color textOn(Color background) {
    return background.computeLuminance() > 0.45 ? textBlack : textWhite;
  }

  // ── Accent colours ───────────────────────────────────────────────
  static const Color starYellow  = Color(0xFFFFD700);
  static const Color greenAccent = Color(0xFF4CAF50);

  // ── UI element colours ───────────────────────────────────────────
  static const Color divider       = Color(0xFF424242);
  static const Color chipOutline   = Color(0xFF424242);
  static const Color chipSelectedBg = Color(0xFFFFC107);
  static const Color shadowColor   = Color(0x1A000000);

  // ── Genre tag colours ────────────────────────────────────────────
  static const Color genreTagBg   = Color(0xCC2A2A2A);
  static const Color genreTagText = Color(0xFFFFC107);

  // ── Bottom nav ───────────────────────────────────────────────────
  static const Color navInactive = Color(0xFF757575);
  static const Color navActive   = Color(0xFFFFC107);
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: MovixPalette.light.accent,
        brightness: Brightness.light,
        primary: MovixPalette.light.accent,
        onPrimary: MovixPalette.light.onAccent,
        surface: MovixPalette.light.surface,
        onSurface: MovixPalette.light.textPrimary,
      ),
      scaffoldBackgroundColor: MovixPalette.light.background,
      extensions: const [MovixPalette.light],
      appBarTheme: AppBarTheme(
        backgroundColor: MovixPalette.light.background,
        foregroundColor: MovixPalette.light.textPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: MovixPalette.light.accent,
        ),
      ),
      textTheme: GoogleFonts.poppinsTextTheme().copyWith(
        // Hero title on banner
        headlineLarge: GoogleFonts.poppins(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: MovixPalette.light.textPrimary,
        ),
        // Section headers
        headlineMedium: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: MovixPalette.light.textPrimary,
        ),
        // Card titles / subtitles
        titleMedium: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: MovixPalette.light.textPrimary,
        ),
        titleSmall: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: MovixPalette.light.textPrimary,
        ),
        // Body text
        bodyLarge: GoogleFonts.poppins(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: MovixPalette.light.textPrimary,
        ),
        bodyMedium: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: MovixPalette.light.textSecondary,
        ),
        bodySmall: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          color: MovixPalette.light.textSecondary,
        ),
        // Labels (chips, badges)
        labelLarge: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: MovixPalette.light.textPrimary,
        ),
        labelMedium: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: MovixPalette.light.textSecondary,
        ),
        labelSmall: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: MovixPalette.light.textSecondary,
        ),
      ),
      // ── Input fields (auth screens inherit this automatically) ───
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: MovixPalette.light.input,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: MovixPalette.light.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: MovixPalette.light.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: MovixPalette.light.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        hintStyle: GoogleFonts.poppins(
          color: MovixPalette.light.inputHint,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: GoogleFonts.poppins(
          color: MovixPalette.light.textSecondary,
          fontSize: 14,
        ),
        errorStyle: GoogleFonts.poppins(
          color: Colors.redAccent,
          fontSize: 11,
        ),
      ),
      // ── Elevated buttons (gold with black text) ───────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MovixPalette.light.accent,
          foregroundColor: MovixPalette.light.onAccent,
          disabledBackgroundColor: MovixPalette.light.inputBorder,
          disabledForegroundColor: MovixPalette.light.onAccent,
          elevation: 0,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      // ── Bottom navigation ─────────────────────────────────────────
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: MovixPalette.light.background,
        selectedItemColor: MovixPalette.light.accent,
        unselectedItemColor: MovixPalette.light.navInactive,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
      ),
    );
  }

  static ThemeData get darkTheme => _darkTheme;

  // Keep the Dark Theme's typography scale identical to Light Theme while
  // applying dark-mode text colors. Owner screens rely on these inherited
  // styles for headings, form labels, and control text.
  static TextTheme get _darkTextTheme {
    final lightTextTheme = lightTheme.textTheme;
    return lightTextTheme
        .apply(
          bodyColor: AppColors.textPrimary,
          displayColor: AppColors.textPrimary,
        )
        .copyWith(
          bodyMedium: lightTextTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
          bodySmall: lightTextTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
          ),
          labelMedium: lightTextTheme.labelMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
          labelSmall: lightTextTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        );
  }

  static final ThemeData _darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: MovixPalette.dark.accent,
      brightness: Brightness.dark,
      primary: MovixPalette.dark.accent,
      onPrimary: MovixPalette.dark.onAccent,
      surface: AppColors.background,
      onSurface: AppColors.textPrimary,
    ),
    scaffoldBackgroundColor: AppColors.background,
    extensions: const [MovixPalette.dark],
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.poppins(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: MovixPalette.dark.accent,
      ),
    ),
    textTheme: _darkTextTheme,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: MovixPalette.dark.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: MovixPalette.dark.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: MovixPalette.dark.accent, width: 1.5),
      ),
      hintStyle: GoogleFonts.poppins(color: AppColors.placeholder, fontSize: 14),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
      backgroundColor: MovixPalette.dark.accent,
      foregroundColor: MovixPalette.dark.onAccent,
      disabledBackgroundColor: MovixPalette.dark.inputBorder,
      disabledForegroundColor: MovixPalette.dark.onAccent,
        elevation: 0,
        minimumSize: const Size(double.infinity, 50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        textStyle: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: MovixPalette.dark.background,
      selectedItemColor: MovixPalette.dark.accent,
      unselectedItemColor: MovixPalette.dark.navInactive,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
  );
}
