import 'package:material_ui/material_ui.dart';

const _seed = Color(0xFF1F7A6D);
const gold = Color(0xFFE2A93B);

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), textStyle: const TextStyle(fontWeight: FontWeight.w600)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52))),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    cardTheme: const CardThemeData(margin: EdgeInsets.zero),
  );
}

/// Icons for buildings and decorations, by catalog key.
IconData iconFor(String key) => switch (key) {
      'cottage' => Icons.cottage,
      'farm' => Icons.agriculture,
      'well' => Icons.water_drop,
      'library' => Icons.local_library,
      'market' => Icons.storefront,
      'watchtower' => Icons.visibility,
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
  return m == 0 ? '$h h' : '$h h $m min';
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
