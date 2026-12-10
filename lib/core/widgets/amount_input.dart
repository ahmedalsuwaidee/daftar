import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../models/currency.dart';
import '../motion/motion.dart';
import '../theme/app_theme.dart';
import '../utils/amount_formatter.dart';
import '../utils/amount_words.dart';
import '../utils/formatters.dart';
import '../utils/l10n_ext.dart';
import 'amount_field.dart';
import 'emoji.dart';
import 'ios.dart';

/// Big amount field with a mood emoji that grows with the amount, the
/// amount in words underneath, and quick amounts that ADD to it.
class AmountInput extends StatefulWidget {
  const AmountInput({
    super.key,
    required this.controller,
    required this.currency,
    this.autofocus = false,
    this.onChanged,
    this.showQuickAmounts = true,
    this.errorText,
    this.focusNode,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.fieldKey = const Key('amountField'),
    this.below,
  });

  final TextEditingController controller;
  final AppCurrency currency;
  final bool autofocus;
  final bool showQuickAmounts;

  /// Called after typing or a quick-amount tap.
  final VoidCallback? onChanged;

  /// Shown under the field with a ⚠️; the field shakes when it appears.
  final String? errorText;
  final FocusNode? focusNode;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Key fieldKey;

  /// Extra line under the words (e.g. what is left after this expense).
  final Widget? below;

  @override
  State<AmountInput> createState() => _AmountInputState();
}

class _AmountInputState extends State<AmountInput> {
  final _shaker = GlobalKey<ShakerState>();
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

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
    if (old.errorText == null && widget.errorText != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _shaker.currentState?.shake());
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    _own?.dispose();
    super.dispose();
  }

  void _onText() => setState(() {});

  void _add(BuildContext chip, num a) {
    tapHaptic();
    final current = parseAmount(widget.controller.text, widget.currency) ?? 0;
    final next = widget.currency.toMajor(current) + a;
    final f = AmountInputFormatter(decimals: widget.currency.decimals);
    final text = AmountInputFormatter.group(f.normalize(formatMajor(next)));
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    burstFrom(chip, amountMood(next, widget.currency), small: true);
    setState(() {
      _lastAdded = a;
      _addCount++;
    });
    widget.onChanged?.call();
  }

  void _clear() {
    tapHaptic();
    widget.controller.clear();
    setState(() => _lastAdded = null);
    // Ready to type straight away.
    _focus.requestFocus();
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
    final minor = parseAmount(widget.controller.text, widget.currency) ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Shaker(
          key: _shaker,
          child: AnimatedContainer(
            duration: motion(context, const Duration(milliseconds: 200)),
            padding: const EdgeInsetsDirectional.fromSTEB(8, 12, 14, 10),
            decoration: cardDecoration(context).copyWith(
              border: Border.all(
                color: error != null ? AppColors.expense : p.separator,
                width: error != null ? 1.4 : 0.8,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 44,
                      height: 48,
                      child: Center(
                        child: JumpingEmoji(
                          amountMood(widget.currency.toMajor(minor), widget.currency),
                          key: const Key('amountMood'),
                          size: 30,
                        ),
                      ),
                    ),
                    Expanded(
                      child: AmountField(
                        fieldKey: widget.fieldKey,
                        controller: widget.controller,
                        currency: widget.currency,
                        focusNode: _focus,
                        autofocus: widget.autofocus,
                        textInputAction: widget.textInputAction,
                        onSubmitted: widget.onSubmitted,
                        onChanged: (_) {
                          if (_lastAdded != null) setState(() => _lastAdded = null);
                          widget.onChanged?.call();
                        },
                        style: t.displayLarge?.copyWith(fontSize: 40, fontWeight: FontWeight.w700),
                        hintStyle: t.displayLarge?.copyWith(fontSize: 40, color: p.tertiaryLabel),
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      child: AnimatedOpacity(
                        opacity: hasText ? 1 : 0,
                        duration: motion(context, const Duration(milliseconds: 180)),
                        child: IgnorePointer(
                          ignoring: !hasText,
                          child: Pressable(
                            key: const Key('clearAmount'),
                            onTap: _clear,
                            child: SizedBox(
                              width: 40,
                              height: 48,
                              child: Icon(CupertinoIcons.xmark_circle_fill, color: p.tertiaryLabel, size: 24),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: 22,
                  child: AnimatedSwitcher(
                    duration: motion(context, const Duration(milliseconds: 200)),
                    transitionBuilder: (c, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a),
                        child: c,
                      ),
                    ),
                    child: error != null
                        ? WarnText(error, key: const ValueKey('err'))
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
        ),
        AmountWords(minor: minor, currency: widget.currency),
        ?widget.below,
        if (widget.showQuickAmounts) ...[
          const SizedBox(height: 10),
          QuickAmountGrid(
            amounts: widget.currency.quickAmounts,
            itemBuilder: (context, a) =>
                QuickAmountChip(key: Key('quick_$a'), label: _chipLabel(a), onTap: (chip) => _add(chip, a)),
          ),
        ],
      ],
    );
  }
}

/// A "+5,000" button: big enough for a thumb (48px).
class QuickAmountChip extends StatelessWidget {
  const QuickAmountChip({super.key, required this.label, required this.onTap});
  final String label;

  /// Gets the chip's own context, so a little emoji can fly out of it.
  final void Function(BuildContext chip) onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      haptic: false,
      onTap: () => onTap(context),
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: cardDecoration(context),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700, color: p.accent),
          ),
        ),
      ),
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

/// A warning line that starts with ⚠️ (drawn as an image, like every emoji).
class WarnText extends StatelessWidget {
  const WarnText(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        emojiSpan('⚠️', 15),
        TextSpan(text: ' $text'),
      ],
    ),
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.expense, fontWeight: FontWeight.w600),
  );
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
      duration: motion(context, const Duration(milliseconds: 220)),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: words.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AnimatedSwitcher(
                duration: motion(context, const Duration(milliseconds: 260)),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeIn,
                layoutBuilder: (cur, prev) => Stack(alignment: Alignment.center, children: [...prev, ?cur]),
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                child: Container(
                  key: ValueKey(words),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: 0.08),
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
