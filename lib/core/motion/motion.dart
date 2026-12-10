/// Every animation and haptic in the app lives here, so the whole app moves
/// the same way and all of it stops when the system asks for less motion.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/currency.dart';
import '../utils/formatters.dart';
import '../utils/l10n_ext.dart';
import '../widgets/emoji.dart';

// ─── Timings ────────────────────────────────────────────────────────────────

abstract final class Motion {
  /// Numbers count from the old value to the new one.
  static const countUp = Duration(milliseconds: 600);
  static const countUpCurve = Curves.easeOutCubic;

  /// Balance card pop after a save.
  static const pop = Duration(milliseconds: 400);
  static const popScale = 1.18;

  /// Left-right shake on an error.
  static const shake = Duration(milliseconds: 350);

  /// Buttons shrink to this while pressed.
  static const pressScale = 0.97;

  /// A chosen category / tab icon grows to this.
  static const selectedScale = 1.18;

  /// Screens slide up this far while fading in.
  static const enter = Duration(milliseconds: 280);
  static const enterOffset = 10.0;

  /// The balance ring fills.
  static const ring = Duration(milliseconds: 800);

  /// Flying emojis.
  static const burstLife = Duration(milliseconds: 1100);
  static const burstStagger = Duration(milliseconds: 60);
  static const burstRise = 150.0;

  /// A soft spring with a small overshoot.
  static const spring = ElasticOutCurve(0.55);
}

/// True when the system asks for less motion; every animation here then
/// jumps straight to its end.
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// [d], or zero when the system asks for less motion.
// One microsecond, not zero: AnimatedSize trips over a zero duration.
Duration motion(BuildContext context, Duration d) => reduceMotion(context) ? const Duration(microseconds: 1) : d;

/// Light tick for every choice and button.
void tapHaptic() => HapticFeedback.selectionClick();

// ─── Press ──────────────────────────────────────────────────────────────────

/// Shrinks its child to 0.97 while a finger is down and springs back. It only
/// listens to the pointer, so it can wrap any button without taking its taps.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && widget.enabled) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down ? Motion.pressScale : 1,
      duration: motion(context, Duration(milliseconds: _down ? 90 : 420)),
      curve: _down ? Curves.easeOut : Motion.spring,
      child: widget.child,
    ),
  );
}

// ─── Numbers ────────────────────────────────────────────────────────────────

/// Rebuilds [builder] with a number that counts from the old [value] to the
/// new one.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.builder});
  final int value;
  final Widget Function(BuildContext context, int value) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value.toDouble()),
    duration: motion(context, Motion.countUp),
    curve: Motion.countUpCurve,
    builder: (context, v, _) => builder(context, v.round()),
  );
}

/// A money amount that counts to its new value.
class CountUpMoney extends StatelessWidget {
  const CountUpMoney({super.key, required this.minor, required this.currency, required this.style, this.prefix = ''});
  final int minor;
  final AppCurrency currency;
  final TextStyle? style;
  final String prefix;

  @override
  Widget build(BuildContext context) => CountUp(
    value: minor,
    builder: (context, v) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text('$prefix${formatMoney(v, currency, context.l10n)}', style: style),
    ),
  );
}

// ─── Pop and shake ──────────────────────────────────────────────────────────

/// Grows to 1.18 and settles back (400ms) every time [trigger] changes.
class PopOnChange extends StatefulWidget {
  const PopOnChange({super.key, required this.trigger, required this.child, this.scale = Motion.popScale});
  final Object? trigger;
  final Widget child;
  final double scale;

  @override
  State<PopOnChange> createState() => _PopOnChangeState();
}

class _PopOnChangeState extends State<PopOnChange> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Motion.pop);

  @override
  void didUpdateWidget(PopOnChange old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && !reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      final v = _c.value;
      // Up quickly (first third), back with a soft spring.
      final s = v < 0.3 ? Curves.easeOut.transform(v / 0.3) : 1 - Curves.easeOutBack.transform((v - 0.3) / 0.7);
      return Transform.scale(scale: 1 + (widget.scale - 1) * s, child: child);
    },
    child: widget.child,
  );
}

/// Shakes its child left and right (6px, then 3px) when [shake] is called.
class Shaker extends StatefulWidget {
  const Shaker({super.key, required this.child});
  final Widget child;

  @override
  State<Shaker> createState() => ShakerState();
}

class ShakerState extends State<Shaker> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Motion.shake);

  void shake() {
    HapticFeedback.heavyImpact();
    if (!reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// 0 → +6 → −6 → +3 → −3 → 0.
  static double offsetAt(double t) {
    const keys = [0.0, 6.0, -6.0, 3.0, -3.0, 0.0];
    final x = t * (keys.length - 1);
    final i = x.floor().clamp(0, keys.length - 2);
    final f = Curves.easeInOut.transform(x - i);
    return keys[i] + (keys[i + 1] - keys[i]) * f;
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.translate(offset: Offset(offsetAt(_c.value), 0), child: child),
    child: widget.child,
  );
}

/// Shakes whenever [trigger] changes (e.g. a counter bumped on each failed
/// save).
class ShakeOnChange extends StatefulWidget {
  const ShakeOnChange({super.key, required this.trigger, required this.child});
  final Object? trigger;
  final Widget child;

  @override
  State<ShakeOnChange> createState() => _ShakeOnChangeState();
}

class _ShakeOnChangeState extends State<ShakeOnChange> {
  final _key = GlobalKey<ShakerState>();

  @override
  void didUpdateWidget(ShakeOnChange old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _key.currentState?.shake();
  }

  @override
  Widget build(BuildContext context) => Shaker(key: _key, child: widget.child);
}

// ─── Flying emojis ──────────────────────────────────────────────────────────

/// Throws 3–6 copies of [emoji] up from [origin] (global coordinates). Each
/// rises ~150px, drifts left or right, spins a little and fades in 1.1s, the
/// next one 60ms after the last. [small] throws a single little one (quick
/// amount taps).
void showEmojiBurst(BuildContext context, Offset origin, String emoji, {bool small = false}) {
  if (reduceMotion(context)) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  final rnd = math.Random();
  final count = small ? 1 : 3 + rnd.nextInt(4);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: _EmojiBurst(
        origin: origin,
        emoji: emoji,
        count: count,
        small: small,
        seed: rnd.nextInt(1 << 30),
        onDone: () => entry.remove(),
      ),
    ),
  );
  overlay.insert(entry);
}

/// Bursts [emoji] from the middle of the widget that [anchor] belongs to.
void burstFrom(BuildContext anchor, String emoji, {bool small = false}) {
  final box = anchor.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) return;
  showEmojiBurst(anchor, box.localToGlobal(box.size.center(Offset.zero)), emoji, small: small);
}

/// Celebrates a save: emojis fly out of the button behind [key], with a
/// firm tap.
void celebrate(GlobalKey key, String emoji) {
  HapticFeedback.mediumImpact();
  final ctx = key.currentContext;
  if (ctx != null) burstFrom(ctx, emoji);
}

class _EmojiBurst extends StatefulWidget {
  const _EmojiBurst({
    required this.origin,
    required this.emoji,
    required this.count,
    required this.small,
    required this.seed,
    required this.onDone,
  });
  final Offset origin;
  final String emoji;
  final int count;
  final bool small;
  final int seed;
  final VoidCallback onDone;

  @override
  State<_EmojiBurst> createState() => _EmojiBurstState();
}

class _EmojiBurstState extends State<_EmojiBurst> with SingleTickerProviderStateMixin {
  late final int _totalMs = Motion.burstLife.inMilliseconds + Motion.burstStagger.inMilliseconds * (widget.count - 1);
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _totalMs),
  )..forward().whenComplete(widget.onDone);
  late final List<({double drift, double spin, double size, double rise})> _parts;

  @override
  void initState() {
    super.initState();
    final r = math.Random(widget.seed);
    _parts = [
      for (var i = 0; i < widget.count; i++)
        (
          drift: (r.nextBool() ? 1 : -1) * (20 + r.nextDouble() * (widget.small ? 25 : 60)),
          spin: (r.nextDouble() - 0.5) * 1.0,
          size: widget.small ? 20 : 26 + r.nextDouble() * 12,
          rise: Motion.burstRise * (widget.small ? 0.55 : 0.85 + r.nextDouble() * 0.3),
        ),
    ];
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final ms = _c.value * _totalMs;
      return Stack(
        children: [
          for (var i = 0; i < _parts.length; i++)
            Builder(
              builder: (context) {
                final p = _parts[i];
                final t = ((ms - i * Motion.burstStagger.inMilliseconds) / Motion.burstLife.inMilliseconds).clamp(
                  0.0,
                  1.0,
                );
                if (t == 0) return const SizedBox.shrink();
                final up = Curves.easeOutCubic.transform(t);
                final grow = t < 0.18 ? Curves.easeOutBack.transform(t / 0.18) : 1.0;
                return Positioned(
                  left: widget.origin.dx + p.drift * up - p.size / 2,
                  top: widget.origin.dy - p.rise * up - p.size / 2,
                  child: Opacity(
                    opacity: t < 0.55 ? 1 : (1 - (t - 0.55) / 0.45).clamp(0.0, 1.0),
                    child: Transform.rotate(
                      angle: p.spin * t,
                      child: Transform.scale(
                        scale: grow,
                        child: AppEmoji(widget.emoji, size: p.size),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      );
    },
  );
}

// ─── Screens ────────────────────────────────────────────────────────────────

/// Pushed screens slide up 10px while fading in (280ms).
class FadeUpPageTransitionsBuilder extends PageTransitionsBuilder {
  const FadeUpPageTransitionsBuilder();

  @override
  Duration get transitionDuration => Motion.enter;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotion(context)) return child;
    final a = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return AnimatedBuilder(
      animation: a,
      builder: (context, child) => Opacity(
        opacity: a.value,
        child: Transform.translate(offset: Offset(0, Motion.enterOffset * (1 - a.value)), child: child),
      ),
      child: child,
    );
  }
}

// ─── Emojis that move ───────────────────────────────────────────────────────

/// A big emoji for empty screens: it pops in and bobs a couple of times,
/// then rests (an endless loop would keep the phone busy).
class FloatingEmoji extends StatefulWidget {
  const FloatingEmoji(this.emoji, {super.key, this.size = 72});
  final String emoji;
  final double size;

  @override
  State<FloatingEmoji> createState() => _FloatingEmojiState();
}

class _FloatingEmojiState extends State<FloatingEmoji> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.value = 1;
    } else if (_c.isDismissed) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      final v = _c.value;
      final pop = v < 0.3 ? Curves.elasticOut.transform(v / 0.3) : 1.0;
      final bob = v < 0.3 ? 0.0 : math.sin((v - 0.3) / 0.7 * math.pi * 4) * (1 - v);
      return Transform.translate(
        offset: Offset(0, -8 * bob),
        child: Transform.rotate(
          angle: bob * 0.08,
          child: Transform.scale(scale: 0.4 + 0.6 * pop, child: child),
        ),
      );
    },
    child: AppEmoji(widget.emoji, size: widget.size),
  );
}

/// Swaps its emoji with a little jump each time it changes.
class JumpingEmoji extends StatelessWidget {
  const JumpingEmoji(this.emoji, {super.key, this.size = 30});
  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: motion(context, const Duration(milliseconds: 420)),
    switchInCurve: Motion.spring,
    switchOutCurve: Curves.easeIn,
    transitionBuilder: (child, a) => ScaleTransition(
      scale: a,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(a),
        child: child,
      ),
    ),
    child: KeyedSubtree(
      key: ValueKey(emoji),
      child: AppEmoji(emoji, size: size),
    ),
  );
}

// ─── Charts ─────────────────────────────────────────────────────────────────

/// Gives [builder] a value going 0 → 1 once, when the chart first shows (bars
/// grow from the bottom, lines draw themselves). With less motion it is 1.
class GrowIn extends StatelessWidget {
  const GrowIn({super.key, required this.builder, this.duration = const Duration(milliseconds: 750)});
  final Widget Function(BuildContext context, double t) builder;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return builder(context, 1);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => builder(context, t),
    );
  }
}

/// Reveals [child] from left to right as [t] goes 0 → 1 (a line drawing
/// itself).
class RevealX extends StatelessWidget {
  const RevealX({super.key, required this.t, required this.child});
  final double t;
  final Widget child;

  @override
  Widget build(BuildContext context) => t >= 1 ? child : ClipRect(clipper: _RevealClipper(t), child: child);
}

class _RevealClipper extends CustomClipper<Rect> {
  _RevealClipper(this.t);
  final double t;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, -20, size.width * t, size.height + 40);

  @override
  bool shouldReclip(_RevealClipper old) => old.t != t;
}

// ─── Moods ──────────────────────────────────────────────────────────────────

/// How the salary is doing, from the share of it already used.
enum SpendMood {
  great('😄'),
  good('🙂'),
  careful('😬'),
  almostOut('😟'),
  negative('😱');

  const SpendMood(this.emoji);
  final String emoji;

  /// Close to the end (or past it): the ring turns red.
  bool get isDanger => this == almostOut || this == negative;

  static SpendMood of({required double usedRatio, required bool negative}) {
    if (negative) return SpendMood.negative;
    if (usedRatio < 0.5) return SpendMood.great;
    if (usedRatio <= 0.75) return SpendMood.good;
    if (usedRatio <= 0.9) return SpendMood.careful;
    return SpendMood.almostOut;
  }
}

/// Emoji for the size of an amount being typed. Dollars are compared as if
/// converted at 1,300 dinars.
String amountMood(num major, AppCurrency currency) {
  final v = currency == AppCurrency.usd ? major * 1300 : major;
  if (v < 5000) return '🪙';
  if (v <= 25000) return '💵';
  if (v <= 100000) return '💸';
  if (v <= 500000) return '💰';
  if (v <= 2000000) return '🤑';
  return '🤯';
}
