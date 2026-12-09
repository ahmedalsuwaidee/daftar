import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/emoji.dart';
import '../../../core/widgets/ios.dart';

/// A round emoji + label used to pick a category. Every tap gives a light
/// vibration and a springy bounce with a small wiggle of the emoji.
class CategoryTile extends StatefulWidget {
  const CategoryTile({
    super.key,
    required this.emoji,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<CategoryTile> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));

  // 1 → 1.22 → 0.94 → 1: a quick pop that settles like a spring.
  late final _pop = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.22).chain(CurveTween(curve: Curves.easeOut)), weight: 28),
    TweenSequenceItem(tween: Tween(begin: 1.22, end: 0.94).chain(CurveTween(curve: Curves.easeInOut)), weight: 32),
    TweenSequenceItem(tween: Tween(begin: 0.94, end: 1.0).chain(CurveTween(curve: Curves.easeOutBack)), weight: 40),
  ]).animate(_c);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _tap() {
    HapticFeedback.lightImpact();
    _c.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final selected = widget.selected;
    final color = widget.color;
    return Pressable(
      onTap: _tap,
      haptic: false,
      scale: 0.88,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: selected ? 1.12 : 1,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, child) => Transform.scale(
                scale: _pop.value,
                // A small left-right wiggle that fades out.
                child: Transform.rotate(angle: math.sin(_c.value * math.pi * 4) * 0.12 * (1 - _c.value), child: child),
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: selected ? 0.28 : 0.14),
                  border: Border.all(color: selected ? color : Colors.transparent, width: 2),
                ),
                child: AppEmoji(widget.emoji, size: 23, color: widget.emoji == '+' ? color : null),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.labelMedium?.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? color : null,
            ),
          ),
        ],
      ),
    );
  }
}
