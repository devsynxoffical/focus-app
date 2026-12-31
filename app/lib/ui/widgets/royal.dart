import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The app's emblem: a crowned heraldic shield with a castle.
class Crest extends StatelessWidget {
  const Crest({super.key, this.size = 120, this.icon = Icons.castle, this.letter});
  final double size;
  final IconData icon;

  /// Shows a letter instead of the icon (profile avatar).
  final String? letter;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size * 1.18,
    child: CustomPaint(
      painter: _CrestPainter(),
      child: Padding(
        padding: EdgeInsets.only(top: size * 0.36, bottom: size * 0.2),
        child: Center(
          child: letter != null
              ? Text(
                  letter!,
                  style: TextStyle(fontFamily: Royal.display, fontWeight: FontWeight.w700, fontSize: size * 0.34, color: Royal.goldLight),
                )
              : ShaderMask(
                  shaderCallback: (r) => Royal.goldGradient.createShader(r),
                  child: Icon(icon, size: size * 0.42, color: Colors.white),
                ),
        ),
      ),
    ),
  );
}

class _CrestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final crownH = w * 0.22;

    // Crown.
    final crown = Path()
      ..moveTo(w * 0.24, crownH)
      ..lineTo(w * 0.20, crownH * 0.25)
      ..lineTo(w * 0.36, crownH * 0.6)
      ..lineTo(w * 0.50, 0)
      ..lineTo(w * 0.64, crownH * 0.6)
      ..lineTo(w * 0.80, crownH * 0.25)
      ..lineTo(w * 0.76, crownH)
      ..close();
    final goldFill = Paint()..shader = Royal.goldGradient.createShader(Offset.zero & s);
    canvas.drawPath(crown, goldFill);
    final jewel = Paint()..color = Royal.crimson;
    canvas.drawCircle(Offset(w * 0.5, crownH * 0.62), w * 0.025, jewel);

    // Shield.
    final top = crownH + w * 0.04;
    Path shield(double inset) {
      final l = inset, r = w - inset, t = top + inset;
      final b = h - inset * 1.4;
      return Path()
        ..moveTo(l, t + w * 0.06)
        ..quadraticBezierTo(w * 0.5, t - w * 0.05, r, t + w * 0.06)
        ..lineTo(r, t + (b - t) * 0.5)
        ..quadraticBezierTo(r, b - (b - t) * 0.12, w * 0.5, b)
        ..quadraticBezierTo(l, b - (b - t) * 0.12, l, t + (b - t) * 0.5)
        ..close();
    }

    canvas.drawShadow(shield(w * 0.04), Colors.black, 8, false);
    canvas.drawPath(shield(w * 0.04), goldFill);
    canvas.drawPath(
      shield(w * 0.09),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Royal.navyLight, Royal.night],
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      shield(w * 0.12),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, w * 0.008)
        ..color = Royal.gold.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(_CrestPainter oldDelegate) => false;
}

/// A thin gold rule with a diamond in the middle.
class OrnamentDivider extends StatelessWidget {
  const OrnamentDivider({super.key, this.width = 180});
  final double width;

  @override
  Widget build(BuildContext context) {
    Widget line(bool left) => Expanded(
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: left ? [Colors.transparent, Royal.gold] : [Royal.gold, Colors.transparent]),
        ),
      ),
    );
    return SizedBox(
      width: width,
      child: Row(
        children: [
          line(true),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(width: 7, height: 7, color: Royal.gold),
            ),
          ),
          line(false),
        ],
      ),
    );
  }
}

/// A panel with a gold frame, used for grouped content.
class RoyalPanel extends StatelessWidget {
  const RoyalPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.highlight = false});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Royal.navyLight.withValues(alpha: 0.9), Royal.night.withValues(alpha: 0.85)],
      ),
      border: Border.all(
        color: Royal.gold.withValues(alpha: highlight ? 0.9 : 0.3),
        width: highlight ? 1.4 : 1,
      ),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8)),
        if (highlight) BoxShadow(color: Royal.gold.withValues(alpha: 0.18), blurRadius: 24),
      ],
    ),
    child: child,
  );
}

/// Small caps heading in gold with letter spacing.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontFamily: Royal.display,
      fontWeight: FontWeight.w600,
      fontSize: 13,
      letterSpacing: 2.2,
      color: Royal.goldLight,
    ),
  );
}

/// The gold coin, from the game art.
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(artFor('coin'), width: size, height: size, excludeFromSemantics: true);
}

class GemIcon extends StatelessWidget {
  const GemIcon({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(artFor('gem'), width: size, height: size, excludeFromSemantics: true);
}

/// A piece of game art (building, chest, tree...) by catalog key.
class Art extends StatelessWidget {
  const Art(this.keyName, {super.key, this.size = 48, this.dim = false});
  final String keyName;
  final double size;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(artFor(keyName), width: size, height: size, fit: BoxFit.contain, excludeFromSemantics: true);
    return dim
        ? Opacity(
            opacity: 0.35,
            child: ColorFiltered(colorFilter: const ColorFilter.mode(Colors.grey, BlendMode.saturation), child: img),
          )
        : img;
  }
}
