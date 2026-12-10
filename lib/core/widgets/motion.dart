import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/currency.dart';
import '../utils/formatters.dart';
import '../utils/l10n_ext.dart';
import 'emoji.dart';

/// True when the system asks for less motion; every animation here then
/// jumps straight to its end.
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// [d], or zero when the system asks for less motion.
Duration motion(BuildContext context, Duration d) => reduceMotion(context) ? Duration.zero : d;

/// A money amount that counts to its new value (600ms) instead of jumping.
class CountUpMoney extends StatelessWidget {
  const CountUpMoney({super.key, required this.minor, required this.currency, required this.style, this.prefix = ''});
  final int minor;
  final AppCurrency currency;
  final TextStyle? style;
  final String prefix;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: minor.toDouble()),
    duration: motion(context, const Duration(milliseconds: 600)),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text('$prefix${formatMoney(v.round(), currency, context.l10n)}', style: style),
    ),
  );
}

/// Plays a short "pop" (grow then settle) every time [trigger] changes.
class PopOnChange extends StatefulWidget {
  const PopOnChange({super.key, required this.trigger, required this.child, this.amount = 0.06});
  final Object? trigger;
  final Widget child;
  final double amount;

  @override
  State<PopOnChange> createState() => _PopOnChangeState();
}

class _PopOnChangeState extends State<PopOnChange> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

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
      // Up fast, back with a little spring.
      final v = _c.value;
      final s = v < 0.35 ? Curves.easeOut.transform(v / 0.35) : 1 - Curves.elasticOut.transform((v - 0.35) / 0.65);
      return Transform.scale(scale: 1 + widget.amount * s, child: child);
    },
    child: widget.child,
  );
}

/// Shakes its child left and right when [shake] is called on its state.
class Shaker extends StatefulWidget {
  const Shaker({super.key, required this.child});
  final Widget child;

  @override
  State<Shaker> createState() => ShakerState();
}

class ShakerState extends State<Shaker> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 460));

  void shake() {
    HapticFeedback.heavyImpact();
    HapticFeedback.vibrate();
    if (!reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) =>
        Transform.translate(offset: Offset(math.sin(_c.value * math.pi * 6) * 12 * (1 - _c.value), 0), child: child),
    child: widget.child,
  );
}

/// Throws 3–6 copies of [emoji] up from [origin] (global coordinates); they
/// fly, spin a little and fade out.
void showEmojiBurst(BuildContext context, Offset origin, String emoji) {
  if (reduceMotion(context)) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  final rnd = math.Random();
  final count = 3 + rnd.nextInt(4);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: _EmojiBurst(
        origin: origin,
        emoji: emoji,
        count: count,
        seed: rnd.nextInt(1 << 30),
        onDone: () => entry.remove(),
      ),
    ),
  );
  overlay.insert(entry);
}

class _EmojiBurst extends StatefulWidget {
  const _EmojiBurst({
    required this.origin,
    required this.emoji,
    required this.count,
    required this.seed,
    required this.onDone,
  });
  final Offset origin;
  final String emoji;
  final int count;
  final int seed;
  final VoidCallback onDone;

  @override
  State<_EmojiBurst> createState() => _EmojiBurstState();
}

class _EmojiBurstState extends State<_EmojiBurst> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 950))
    ..forward().whenComplete(widget.onDone);
  late final List<({double dx, double dy, double spin, double size, double delay})> _parts;

  @override
  void initState() {
    super.initState();
    final r = math.Random(widget.seed);
    _parts = [
      for (var i = 0; i < widget.count; i++)
        (
          dx: (r.nextDouble() - 0.5) * 150,
          dy: 110 + r.nextDouble() * 90,
          spin: (r.nextDouble() - 0.5) * 1.2,
          size: 24 + r.nextDouble() * 14,
          delay: r.nextDouble() * 0.15,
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
    builder: (context, _) => Stack(
      children: [
        for (final p in _parts)
          Builder(
            builder: (context) {
              final t = ((_c.value - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
              final up = Curves.easeOutCubic.transform(t);
              final scale = t < 0.25 ? Curves.easeOutBack.transform(t / 0.25) : 1.0;
              return Positioned(
                left: widget.origin.dx + p.dx * up - p.size / 2,
                top: widget.origin.dy - p.dy * up + 60 * t * t - p.size / 2,
                child: Opacity(
                  opacity: (1 - Curves.easeIn.transform(t)).clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: p.spin * t,
                    child: Transform.scale(
                      scale: scale,
                      child: AppEmoji(widget.emoji, size: p.size),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    ),
  );
}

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

/// Smiley for how much of the salary is used: calm when little is used,
/// worried near the end, exploding when it went past it.
String spendMood({required double usedRatio, required bool negative}) {
  if (negative) return '🤯';
  if (usedRatio < 0.5) return '😄';
  if (usedRatio <= 0.75) return '🙂';
  if (usedRatio <= 0.9) return '😬';
  return '😱';
}

/// Emoji for the size of an amount being typed (in major units of IQD;
/// USD amounts are scaled to a similar feel).
String amountMood(num major, AppCurrency currency) {
  final v = currency == AppCurrency.usd ? major * 1500 : major;
  if (v <= 0) return '🪙';
  if (v < 5000) return '🪙';
  if (v < 25000) return '💵';
  if (v < 100000) return '💸';
  if (v < 500000) return '💰';
  if (v < 2000000) return '🤑';
  return '🤯';
}

/// Swaps its emoji with a jump when it changes.
class JumpingEmoji extends StatelessWidget {
  const JumpingEmoji(this.emoji, {super.key, this.size = 30});
  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: motion(context, const Duration(milliseconds: 380)),
    switchInCurve: Curves.elasticOut,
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

/// Rebuilds [builder] with a number that counts to [value] (600ms).
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.builder});
  final int value;
  final Widget Function(BuildContext context, int value) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value.toDouble()),
    duration: motion(context, const Duration(milliseconds: 600)),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => builder(context, v.round()),
  );
}
