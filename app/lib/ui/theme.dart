import 'package:material_ui/material_ui.dart';

/// Royal palette: midnight navy, burnished gold, parchment and crimson.
abstract final class Royal {
  /// Shadow for text drawn straight on a painted background.
  static const textShadow = [
    Shadow(color: Color(0xE6000000), blurRadius: 10),
    Shadow(color: Color(0x99000000), blurRadius: 2, offset: Offset(0, 1)),
  ];

  static const night = Color(0xFF0B1226);
  static const navy = Color(0xFF131D3B);
  static const navyLight = Color(0xFF1C2A52);
  static const gold = Color(0xFFD4AF37);
  static const goldLight = Color(0xFFF1D27A);
  static const goldDark = Color(0xFF9C7A1E);
  static const parchment = Color(0xFFF4EAD5);
  static const muted = Color(0xFFB7B3A6);
  static const crimson = Color(0xFFA32638);
  static const emerald = Color(0xFF1E4B3A);
  static const emeraldLight = Color(0xFF2C6A52);
  static const silver = Color(0xFFC8CDD6);
  static const bronze = Color(0xFFC68A4E);

  static const goldGradient = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [goldLight, gold, goldDark]);

  static const backdrop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [navyLight, navy, night],
    stops: [0, 0.45, 1],
  );

  static const display = 'Poppins';
  static const serif = 'Poppins';
}

const gold = Royal.gold;
const gem = Color(0xFF7FD3F7);

ThemeData buildTheme() {
  final scheme = const ColorScheme.dark(
    primary: Royal.gold,
    onPrimary: Royal.night,
    primaryContainer: Color(0xFF3A3017),
    onPrimaryContainer: Royal.goldLight,
    secondary: Royal.goldLight,
    onSecondary: Royal.night,
    surface: Royal.navy,
    onSurface: Royal.parchment,
    onSurfaceVariant: Royal.muted,
    surfaceContainerHighest: Royal.navyLight,
    surfaceContainerHigh: Color(0xFF18244A),
    surfaceContainer: Royal.navy,
    surfaceContainerLow: Color(0xFF111A35),
    outline: Color(0xFF5B5338),
    outlineVariant: Color(0xFF2E3A60),
    error: Color(0xFFE5737F),
    onError: Royal.night,
  );

  TextStyle display(double size, [FontWeight w = FontWeight.w700]) =>
      TextStyle(fontFamily: Royal.display, fontSize: size, fontWeight: w, color: Royal.parchment, letterSpacing: 0);

  final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: Brightness.dark, fontFamily: 'Poppins');
  final text = base.textTheme
      .apply(bodyColor: Royal.parchment, displayColor: Royal.parchment)
      .copyWith(
        displayLarge: display(56),
        displayMedium: display(46),
        displaySmall: display(36),
        headlineLarge: display(32),
        headlineMedium: display(26),
        headlineSmall: display(22),
        titleLarge: display(19),
        titleMedium: display(15, FontWeight.w600),
      );

  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: display(24, FontWeight.w800).copyWith(color: Royal.goldLight),
      iconTheme: const IconThemeData(color: Royal.goldLight),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Royal.gold,
        foregroundColor: Royal.night,
        disabledBackgroundColor: Royal.gold.withValues(alpha: 0.35),
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: Royal.display, fontWeight: FontWeight.w700, fontSize: 16, letterSpacing: 0.3),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Royal.goldLight,
        side: const BorderSide(color: Royal.gold, width: 1.2),
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, letterSpacing: 0.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: Royal.goldLight)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Royal.night.withValues(alpha: 0.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF3A4570)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF3A4570)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Royal.gold, width: 1.5),
      ),
      labelStyle: const TextStyle(color: Royal.muted),
      floatingLabelStyle: const TextStyle(color: Royal.goldLight),
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      color: Royal.navyLight.withValues(alpha: 0.7),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Royal.gold.withValues(alpha: 0.25)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Royal.night.withValues(alpha: 0.4),
      selectedColor: Royal.gold,
      checkmarkColor: Royal.night,
      side: BorderSide(color: Royal.gold.withValues(alpha: 0.45)),
      labelStyle: const TextStyle(color: Royal.parchment, fontWeight: FontWeight.w600),
      secondaryLabelStyle: const TextStyle(color: Royal.night, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Royal.night : Royal.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Royal.gold : Royal.night),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Royal.gold : const Color(0xFF5B5338)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Royal.gold, linearTrackColor: Color(0xFF2A3354)),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Royal.gold : Colors.transparent),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Royal.night : Royal.parchment),
        side: const WidgetStatePropertyAll(BorderSide(color: Royal.gold)),
        textStyle: const WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w700)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Royal.night,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Royal.gold.withValues(alpha: 0.18),
      height: 72,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? Royal.goldLight : Royal.muted),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) =>
            TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: s.contains(WidgetState.selected) ? Royal.goldLight : Royal.muted),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Royal.navy,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: Royal.gold,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: Color(0x55D4AF37)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Royal.navy,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0x88D4AF37)),
      ),
      titleTextStyle: display(20).copyWith(color: Royal.goldLight),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Royal.navyLight,
      contentTextStyle: TextStyle(color: Royal.parchment),
      behavior: SnackBarBehavior.floating,
    ),
    listTileTheme: const ListTileThemeData(iconColor: Royal.goldLight),
    dividerTheme: DividerThemeData(color: Royal.gold.withValues(alpha: 0.18), thickness: 1),
  );
}

/// The painted kingdom behind every screen, darkened so text stays readable.
class RoyalBackdrop extends StatelessWidget {
  const RoyalBackdrop({super.key, required this.child, this.image = 'assets/images/kingdom_bg.jpg', this.dim = 0.80});

  static const focus = 'assets/images/valley_bg.jpg';
  static const realm = 'assets/images/kingdom_bg.jpg';
  static const treasury = 'assets/images/treasury_bg.jpg';
  static const ranks = 'assets/images/courtyard_bg.jpg';
  final Widget child;
  final String image;

  /// How strongly the navy overlay covers the painting (0 to 1).
  final double dim;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: Royal.night),
      Image.asset(image, fit: BoxFit.cover, alignment: const Alignment(0, -0.2), excludeFromSemantics: true),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Royal.night.withValues(alpha: (dim + 0.08).clamp(0, 1)),
              Royal.navy.withValues(alpha: dim - 0.08),
              Royal.night.withValues(alpha: (dim + 0.12).clamp(0, 1)),
            ],
            stops: const [0, 0.45, 1],
          ),
        ),
      ),
      child,
    ],
  );
}

/// Painted game art for a building, decoration or item, by catalog key.
String artFor(String key) => 'assets/images/art/$key.png';

/// Icons for buildings and decorations, by catalog key.
IconData iconFor(String key) => switch (key) {
  'cottage' => Icons.cottage,
  'farm' => Icons.agriculture,
  'well' => Icons.water_drop,
  'library' => Icons.local_library,
  'market' => Icons.storefront,
  'watchtower' => Icons.fort,
  'keep' => Icons.castle,
  'lantern' => Icons.light,
  'bench' => Icons.chair,
  'garden' => Icons.local_florist,
  'banner' => Icons.flag,
  'fountain' => Icons.water,
  'statue' => Icons.emoji_events,
  _ => Icons.help_outline,
};

String formatMinutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '$h h' : '$h h $m m';
}

String formatClock(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(error.toString())));
}
