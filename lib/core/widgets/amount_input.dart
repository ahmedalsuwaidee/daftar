import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/currency.dart';
import '../theme/app_theme.dart';
import '../utils/amount_formatter.dart';
import '../utils/amount_words.dart';
import '../utils/digits.dart';
import '../utils/formatters.dart';
import '../utils/l10n_ext.dart';
import 'ios.dart';

/// Big centered amount (Apple Pay style) with live thousands separators and
/// quick-amount chips that ADD to the current value on every tap.
class AmountInput extends StatefulWidget {
  const AmountInput({
    super.key,
    required this.controller,
    required this.currency,
    this.autofocus = false,
    this.onChanged,
    this.showQuickAmounts = true,
    this.errorText,
  });

  final TextEditingController controller;
  final AppCurrency currency;
  final bool autofocus;
  final bool showQuickAmounts;

  /// Called after typing or a quick-amount tap.
  final VoidCallback? onChanged;
  final String? errorText;

  @override
  State<AmountInput> createState() => _AmountInputState();
}

class _AmountInputState extends State<AmountInput> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  late final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween<double>(begin: 1, end: 1.08).chain(CurveTween(curve: Curves.easeOut)), weight: 40),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.08, end: 1).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 60,
    ),
  ]).animate(_pulse);

  /// The last quick amount added, shown briefly as "+250".
  num? _lastAdded;
  int _addCount = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(AmountInput old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    _pulse.dispose();
    super.dispose();
  }

  void _onText() => setState(() {});

  AmountInputFormatter get _formatter => AmountInputFormatter(decimals: widget.currency.decimals);

  void _add(num a) {
    HapticFeedback.lightImpact();
    final current = parseAmount(widget.controller.text, widget.currency) ?? 0;
    final next = widget.currency.toMajor(current) + a;
    final text = AmountInputFormatter.group(_formatter.normalize(formatMajor(next)));
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {
      _lastAdded = a;
      _addCount++;
    });
    _pulse.forward(from: 0);
    widget.onChanged?.call();
  }

  void _clear() {
    HapticFeedback.selectionClick();
    widget.controller.clear();
    setState(() => _lastAdded = null);
    widget.onChanged?.call();
  }

  String _chipLabel(num a) => widget.currency == AppCurrency.usd ? '+\$${formatMajor(a)}' : '+${formatMajor(a)}';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final hasText = widget.controller.text.isNotEmpty;
    final error = widget.errorText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: error != null ? AppColors.expense : Colors.transparent, width: 1.2),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const SizedBox(width: 32),
                  Expanded(
                    child: ScaleTransition(
                      scale: _scale,
                      child: TextField(
                        key: const Key('amountField'),
                        controller: widget.controller,
                        autofocus: widget.autofocus,
                        textAlign: TextAlign.center,
                        // Digits always read left-to-right, even in Arabic.
                        textDirection: TextDirection.ltr,
                        keyboardType: TextInputType.numberWithOptions(decimal: widget.currency.decimals > 0),
                        inputFormatters: [_formatter],
                        scrollPadding: kFieldScrollPadding,
                        onChanged: (_) {
                          if (_lastAdded != null) setState(() => _lastAdded = null);
                          widget.onChanged?.call();
                        },
                        style: t.displayLarge?.copyWith(
                          fontSize: 44,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        decoration: InputDecoration(
                          isCollapsed: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          hintText: '0',
                          hintStyle: t.displayLarge?.copyWith(fontSize: 44, color: p.tertiaryLabel),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 32,
                    child: AnimatedOpacity(
                      opacity: hasText ? 1 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: IgnorePointer(
                        ignoring: !hasText,
                        child: Pressable(
                          key: const Key('clearAmount'),
                          onTap: _clear,
                          scale: 0.85,
                          child: Icon(CupertinoIcons.xmark_circle_fill, color: p.tertiaryLabel, size: 24),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 20,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (c, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a),
                      child: c,
                    ),
                  ),
                  child: error != null
                      ? Text(
                          error,
                          key: const ValueKey('err'),
                          style: t.bodySmall?.copyWith(color: AppColors.expense),
                        )
                      : _lastAdded != null
                      ? Text(
                          _chipLabel(_lastAdded!),
                          key: ValueKey('add$_addCount'),
                          textDirection: TextDirection.ltr,
                          style: t.bodySmall?.copyWith(color: AppColors.income, fontWeight: FontWeight.w700),
                        )
                      : Text(
                          currencyName(widget.currency, l10n),
                          key: const ValueKey('cur'),
                          style: t.bodySmall?.copyWith(color: p.secondaryLabel),
                        ),
                ),
              ),
            ],
          ),
        ),
        AmountWords(minor: parseAmount(widget.controller.text, widget.currency) ?? 0, currency: widget.currency),
        if (widget.showQuickAmounts) ...[
          const SizedBox(height: 10),
          QuickAmountGrid(
            amounts: widget.currency.quickAmounts,
            itemBuilder: (context, a) => Pressable(
              key: Key('quick_$a'),
              onTap: () => _add(a),
              haptic: false,
              scale: 0.9,
              child: Container(
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(20)),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _chipLabel(a),
                    textDirection: TextDirection.ltr,
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: p.accent),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Amounts laid out in two equal rows, smallest first (reading order).
class QuickAmountGrid extends StatelessWidget {
  const QuickAmountGrid({super.key, required this.amounts, required this.itemBuilder, this.gap = 8});

  final List<num> amounts;
  final Widget Function(BuildContext context, num amount) itemBuilder;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final sorted = [...amounts]..sort();
    final perRow = (sorted.length / 2).ceil();
    final rows = [sorted.take(perRow).toList(), sorted.skip(perRow).toList()];
    return Column(
      children: [
        for (var r = 0; r < rows.length; r++)
          if (rows[r].isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: r == 0 ? 0 : gap),
              child: Row(
                children: [
                  for (var i = 0; i < perRow; i++) ...[
                    if (i > 0) SizedBox(width: gap),
                    Expanded(child: i < rows[r].length ? itemBuilder(context, rows[r][i]) : const SizedBox.shrink()),
                  ],
                ],
              ),
            ),
      ],
    );
  }
}

/// The amount written in words under the field, updated with every keystroke
/// with a soft fade/slide, so a missing or extra zero is easy to spot.
class AmountWords extends StatelessWidget {
  const AmountWords({super.key, required this.minor, required this.currency});
  final int minor;
  final AppCurrency currency;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final words = amountInWords(minor, currency, context.langCode);
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: words.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeIn,
                layoutBuilder: (cur, prev) => Stack(alignment: Alignment.center, children: [...prev, ?cur]),
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(a),
                    child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(a), child: child),
                  ),
                ),
                child: Container(
                  key: ValueKey(words),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [p.accent.withValues(alpha: 0.10), AppColors.pink.withValues(alpha: 0.08)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    words,
                    key: const Key('amountWords'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: p.accent, fontWeight: FontWeight.w600, height: 1.35),
                  ),
                ),
              ),
            ),
    );
  }
}
