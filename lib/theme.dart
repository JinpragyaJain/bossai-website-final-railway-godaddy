import 'package:material_ui/material_ui.dart';

/// Light theme tokens.
///
/// White and soft off-white grounds, navy and charcoal type, electric blue
/// and cyan as the accents, magenta used sparingly. No purple-to-blue
/// gradients, no neon glows, no frosted glass.
class C {
  C._();

  static const Color bg = Color(0xFFFFFFFF); // page
  static const Color bg2 = Color(0xFFF2F6FC); // alternate bands (soft icy blue)
  static const Color bg3 = Color(0xFFEEF3F9); // tinted panels
  static const Color card = Color(0xFFFFFFFF);
  static const Color line = Color(0xFFE3E8EF);
  static const Color lineStrong = Color(0xFFCBD5E1);

  static const Color navy = Color(0xFF172B4D); // headings
  static const Color ink = Color(0xFF2A3550); // body copy (slate)
  static const Color muted = Color(0xFF56627A); // secondary copy

  static const Color blue = Color(0xFF1F6FEB); // electric blue, primary
  static const Color blueDark = Color(0xFF1558C0); // hover / pressed
  static const Color cyan = Color(0xFF0891B2); // cyan accent, readable on white
  static const Color cyanSoft = Color(0xFF06B6D4); // cyan for shapes, not text
  static const Color magenta = Color(0xFFC2367A); // sparing accent
  // Dark sections: Home (hero), Offshore GCC Model, footer.
  static const Color heroBg = Color(0xFF10172F);
  static const Color gccTop = Color(0xFF11152F);
  static const Color gccBottom = Color(0xFF17132D);
  static const Color footerBg = Color(0xFF0B1024);
  static const Color onDark = Colors.white;
  static const Color onDarkSoft = Color(0xFFB4B9DC); // descriptions on dark
  static const Color err = Color(0xFFC62828);
  static const Color ok = Color(0xFF0F7B5F);

  /// Shadows: soft, low and faintly blue.
  static List<BoxShadow> shadow([double lift = 1.0]) => <BoxShadow>[
        BoxShadow(color: const Color(0x141F6FEB), blurRadius: 22 * lift, offset: Offset(0, 8 * lift)),
        const BoxShadow(color: Color(0x0A0B1B33), blurRadius: 2, offset: Offset(0, 1)),
      ];

  /// Colour with a new opacity (0 to 1).
  static Color a(Color c, double o) => c.withValues(alpha: o);
}

bool isWide(BuildContext c) => MediaQuery.of(c).size.width >= 1000;
bool isPhone(BuildContext c) => MediaQuery.of(c).size.width < 640;
double pick(BuildContext c, double wide, double narrow) => isWide(c) ? wide : narrow;

/// True when the visitor's system asks for reduced motion. Every looping or
/// entrance animation on the site checks this.
bool reduceMotion(BuildContext c) => MediaQuery.maybeOf(c)?.disableAnimations ?? false;

/// Plus Jakarta Sans for headings.
TextStyle headStyle(
  double size, {
  FontWeight weight = FontWeight.w700,
  Color color = C.navy,
  double height = 1.15,
}) {
  return TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: -size * 0.02,
  );
}

/// Inter for body copy.
TextStyle bodyStyle(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = C.ink,
  double height = 1.6,
  double? spacing,
}) {
  return TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: spacing,
  );
}

ThemeData appTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: C.bg,
    colorScheme: const ColorScheme.light(
      primary: C.blue,
      secondary: C.cyan,
      surface: C.card,
      error: C.err,
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: C.blue, selectionColor: C.a(C.blue, 0.2)),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.navy,
      contentTextStyle: bodyStyle(14.5, color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
