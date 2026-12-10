import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/amount_formatter.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/amount_input.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/currency_selector.dart';
import '../../../core/widgets/ios.dart';
import '../../../core/widgets/motion.dart';
import '../../categories/presentation/category_editor_sheet.dart';
import '../../categories/presentation/category_ui.dart';
import '../../settings/data/settings_repository.dart';
import '../application/expense_providers.dart';
import '../data/expense_repository.dart';
import 'category_tile.dart';

/// Add an expense right on the home screen: type the amount (or tap quick
/// amounts), then tap a category. It is saved at once, with "undo".
class QuickExpensePanel extends ConsumerStatefulWidget {
  const QuickExpensePanel({super.key, this.onSaved});

  /// Called after each saved expense (the balance card pops).
  final ValueChanged<ExpenseRow>? onSaved;

  @override
  ConsumerState<QuickExpensePanel> createState() => _QuickExpensePanelState();
}

class _QuickExpensePanelState extends ConsumerState<QuickExpensePanel> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _focus = FocusNode();
  final _shaker = GlobalKey<ShakerState>();
  AppCurrency? _currency;
  bool _showNote = false;
  bool _error = false;
  bool _saving = false;

  /// The category just tapped, highlighted for a moment.
  String? _flash;
  int _added = 0;
  num? _lastAdded;

  AppCurrency get _cur => _currency ?? ref.read(settingsProvider).defaultCurrency;
  AmountInputFormatter get _formatter => AmountInputFormatter(decimals: _cur.decimals);

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _addQuick(num a) {
    HapticFeedback.lightImpact();
    final current = parseAmount(_amount.text, _cur) ?? 0;
    final text = AmountInputFormatter.group(_formatter.normalize(formatMajor(_cur.toMajor(current) + a)));
    _amount.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {
      _error = false;
      _lastAdded = a;
      _added++;
    });
  }

  void _clear() {
    HapticFeedback.selectionClick();
    _amount.clear();
    setState(() => _lastAdded = null);
  }

  Future<void> _onCategory(String categoryId, String emoji, GlobalKey tileKey) async {
    final amount = parseAmount(_amount.text, _cur);
    if (amount == null || amount <= 0) {
      setState(() => _error = true);
      _shaker.currentState?.shake();
      return;
    }
    if (_saving) return;
    _saving = true;
    final l10n = context.l10n;
    final messengerContext = context;
    // Emojis fly out of the tapped category.
    final box = tileKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      showEmojiBurst(context, box.localToGlobal(box.size.center(Offset.zero)), emoji);
    }
    HapticFeedback.mediumImpact();
    setState(() => _flash = categoryId);
    final repo = ref.read(expenseRepositoryProvider);
    final row = await repo.add(amount: amount, currency: _cur, categoryId: categoryId, note: _note.text.trim());
    _saving = false;
    if (!mounted) return;
    _amount.clear();
    _note.clear();
    _focus.unfocus();
    setState(() {
      _showNote = false;
      _lastAdded = null;
    });
    widget.onSaved?.call(row);
    showUndoSnack(
      // ignore: use_build_context_synchronously
      messengerContext,
      '${l10n.expenseSaved} · ${formatMoney(row.amount, row.currency, l10n)}',
      () => repo.delete(row.id),
    );
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted && _flash == categoryId) setState(() => _flash = null);
    });
  }

  String _chip(num a) => _cur == AppCurrency.usd ? '+\$${formatMajor(a)}' : '+${formatMajor(a)}';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final AppCurrency fallback = ref.watch(settingsProvider.select((s) => s.defaultCurrency));
    final cur = _currency ?? fallback;
    final minor = parseAmount(_amount.text, cur) ?? 0;
    final hasText = _amount.text.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The amount, with a mood emoji that grows with it.
        Shaker(
          key: _shaker,
          child: AnimatedContainer(
            duration: motion(context, const Duration(milliseconds: 200)),
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 10, 10),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _error ? AppColors.expense : Colors.transparent, width: 1.5),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: JumpingEmoji(
                          amountMood(cur.toMajor(minor), cur),
                          key: const Key('amountMood'),
                          size: 32,
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        key: const Key('homeAmount'),
                        controller: _amount,
                        focusNode: _focus,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.ltr,
                        keyboardType: TextInputType.numberWithOptions(decimal: cur.decimals > 0),
                        textInputAction: TextInputAction.done,
                        inputFormatters: [_formatter],
                        // Keep the quick amounts and categories in view above the keyboard.
                        scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 300),
                        onChanged: (_) => setState(() {
                          _error = false;
                          _lastAdded = null;
                        }),
                        style: t.displayLarge?.copyWith(
                          fontSize: 46,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        decoration: InputDecoration(
                          isCollapsed: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          hintText: '0',
                          hintStyle: t.displayLarge?.copyWith(fontSize: 46, color: p.tertiaryLabel),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 44,
                      child: AnimatedOpacity(
                        opacity: hasText ? 1 : 0,
                        duration: motion(context, const Duration(milliseconds: 180)),
                        child: IgnorePointer(
                          ignoring: !hasText,
                          child: Pressable(
                            key: const Key('homeClear'),
                            onTap: _clear,
                            scale: 0.85,
                            child: Icon(CupertinoIcons.xmark_circle_fill, color: p.tertiaryLabel, size: 26),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    SizedBox(
                      width: 96,
                      child: CurrencySelector(
                        dense: true,
                        value: cur,
                        onChanged: (c) => setState(() {
                          _currency = c;
                          _amount.clear();
                          _lastAdded = null;
                        }),
                      ),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: motion(context, const Duration(milliseconds: 220)),
                        transitionBuilder: (c, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween(begin: const Offset(0, 0.5), end: Offset.zero).animate(a),
                            child: c,
                          ),
                        ),
                        child: Text(
                          _error
                              ? l10n.enterAmountFirst
                              : _lastAdded != null
                              ? _chip(_lastAdded!)
                              : l10n.typeAmountThenCategory,
                          key: ValueKey(
                            _error
                                ? 'e'
                                : _lastAdded != null
                                ? 'a$_added'
                                : 'h',
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(
                            color: _error
                                ? AppColors.expense
                                : _lastAdded != null
                                ? AppColors.income
                                : p.secondaryLabel,
                            fontWeight: _error || _lastAdded != null ? FontWeight.w700 : null,
                          ),
                        ),
                      ),
                    ),
                    Pressable(
                      key: const Key('toggleNote'),
                      onTap: () => setState(() => _showNote = !_showNote),
                      scale: 0.9,
                      child: Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: _showNote || _note.text.isNotEmpty ? p.accent.withValues(alpha: 0.14) : p.fill,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(CupertinoIcons.text_bubble, size: 16, color: p.accent),
                            const SizedBox(width: 4),
                            Text(l10n.addNote, style: t.labelMedium?.copyWith(color: p.accent)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: motion(context, const Duration(milliseconds: 220)),
                  curve: Curves.easeOutCubic,
                  child: _showNote
                      ? Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: TextField(
                            key: const Key('homeNote'),
                            controller: _note,
                            autofocus: true,
                            maxLength: 120,
                            inputFormatters: const [EnglishDigitsFormatter()],
                            scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 260),
                            textInputAction: TextInputAction.done,
                            decoration: InputDecoration(hintText: l10n.noteOptional, counterText: ''),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
        AmountWords(minor: minor, currency: cur),
        const SizedBox(height: 12),
        QuickAmountGrid(
          amounts: cur.quickAmounts,
          itemBuilder: (context, a) => Pressable(
            key: Key('homeQuick_$a'),
            onTap: () => _addQuick(a),
            haptic: false,
            scale: 0.88,
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: cardDecoration(context, radius: 23),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _chip(a),
                  textDirection: TextDirection.ltr,
                  style: t.bodyLarge?.copyWith(color: p.accent, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _CategoryGrid(flash: _flash, onTap: _onCategory),
      ],
    );
  }
}

class _CategoryGrid extends ConsumerStatefulWidget {
  const _CategoryGrid({required this.flash, required this.onTap});
  final String? flash;
  final Future<void> Function(String id, String emoji, GlobalKey tileKey) onTap;

  @override
  ConsumerState<_CategoryGrid> createState() => _CategoryGridState();
}

class _CategoryGridState extends ConsumerState<_CategoryGrid> {
  final _keys = <String, GlobalKey>{};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final cats = ref.watch(categoriesByUsageProvider);
    if (cats.isEmpty) return const SizedBox(height: 90);
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
      decoration: cardDecoration(context, radius: 22),
      child: GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 6,
        crossAxisSpacing: 2,
        childAspectRatio: 0.92,
        children: [
          for (final c in cats)
            KeyedSubtree(
              key: _keys.putIfAbsent(c.id, GlobalKey.new),
              child: CategoryTile(
                key: Key('homeCat_${c.builtInKey ?? c.id}'),
                emoji: c.emoji,
                label: categoryName(c, l10n),
                color: c.colorValue,
                selected: widget.flash == c.id,
                size: 54,
                onTap: () => widget.onTap(c.id, c.emoji, _keys[c.id]!),
              ),
            ),
          CategoryTile(
            key: const Key('homeAddCategory'),
            emoji: '+',
            label: l10n.addCategory,
            color: p.secondaryLabel,
            selected: false,
            size: 54,
            onTap: () => showCategoryEditor(context),
          ),
        ],
      ),
    );
  }
}
