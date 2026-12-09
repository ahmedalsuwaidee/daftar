import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/emoji.dart';
import '../../../core/widgets/ios.dart';
import '../data/investment_repository.dart';
import 'investment_sheet.dart';
import 'investment_type_editor.dart';
import 'investment_ui.dart';

/// One type's share in [currency].
class TypeShare {
  const TypeShare(this.type, this.amount, this.quantity);
  final InvestmentTypeRow type;
  final int amount;
  final double quantity;
}

/// Shares per type in the user's order (the types' sortOrder).
List<TypeShare> typeShares(List<InvestmentTypeRow> types, List<InvestmentWithType> items, AppCurrency c) => [
  for (final t in types)
    TypeShare(
      t,
      items.where((i) => i.type.id == t.id && i.investment.currency == c).fold(0, (s, i) => s + i.investment.amount),
      items
          .where((i) => i.type.id == t.id && i.investment.quantity != null)
          .fold(0.0, (s, i) => s + i.investment.quantity!),
    ),
];

String _pct(int part, int total) {
  if (total == 0) return '0%';
  final v = part * 100 / total;
  return '${v.toStringAsFixed(v < 10 && v > 0 ? 1 : 0)}%';
}

/// Donut of how the holdings are split by type. Touch a slice to see it.
/// Slices follow the list order, starting at the top and going clockwise.
class InvestmentDonut extends StatefulWidget {
  const InvestmentDonut({super.key, required this.shares, required this.currency});
  final List<TypeShare> shares;
  final AppCurrency currency;

  @override
  State<InvestmentDonut> createState() => _InvestmentDonutState();
}

class _InvestmentDonutState extends State<InvestmentDonut> {
  String? _touchedId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final slices = widget.shares.where((s) => s.amount > 0).toList();
    final total = slices.fold(0, (s, x) => s + x.amount);
    final selected = slices.where((s) => s.type.id == _touchedId).firstOrNull;

    return SizedBox(
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sectionsSpace: 3,
              centerSpaceRadius: 66,
              startDegreeOffset: -90,
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  if (!event.isInterestedForInteractions) return;
                  final i = response?.touchedSection?.touchedSectionIndex ?? -1;
                  final id = i >= 0 && i < slices.length ? slices[i].type.id : null;
                  if (id != null && id != _touchedId) HapticFeedback.selectionClick();
                  if (id != _touchedId) setState(() => _touchedId = id);
                },
              ),
              sections: [
                for (final s in slices)
                  PieChartSectionData(
                    value: s.amount.toDouble(),
                    color: s.type.colorValue,
                    radius: s.type.id == _touchedId ? 48 : 38,
                    title: '',
                    badgeWidget: s.amount / total >= 0.07 ? AppEmoji(s.type.emoji, size: 22) : null,
                    badgePositionPercentageOffset: 0.55,
                  ),
              ],
            ),
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Column(
              key: ValueKey(_touchedId),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  selected == null ? l10n.total : investmentTypeName(selected.type, l10n),
                  style: t.bodySmall?.copyWith(color: p.secondaryLabel),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  width: 116,
                  child: FittedBox(
                    child: Text(
                      formatMoney(selected?.amount ?? total, widget.currency, l10n),
                      key: const Key('donutCenter'),
                      style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                if (selected != null)
                  Text(
                    _pct(selected.amount, total),
                    style: t.bodySmall?.copyWith(color: selected.type.colorValue, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Every type as a row with its share; drag the handle to reorder, and the
/// donut follows. Tap a row to add to that type, long-press to edit it.
class InvestmentTypeList extends ConsumerStatefulWidget {
  const InvestmentTypeList({super.key, required this.shares, required this.currency, required this.other});
  final List<TypeShare> shares;
  final AppCurrency currency;

  /// Amounts in the other currency, by type id (shown as "+ $…").
  final Map<String, int> other;

  @override
  ConsumerState<InvestmentTypeList> createState() => _InvestmentTypeListState();
}

class _InvestmentTypeListState extends ConsumerState<InvestmentTypeList> {
  /// The order just dropped, shown until the database reports it back.
  List<String>? _pending;

  @override
  void didUpdateWidget(InvestmentTypeList old) {
    super.didUpdateWidget(old);
    final ids = widget.shares.map((s) => s.type.id).toList();
    if (_pending != null && listEquals(ids, _pending)) _pending = null;
  }

  List<TypeShare> get _ordered {
    final pending = _pending;
    if (pending == null) return widget.shares;
    final byId = {for (final s in widget.shares) s.type.id: s};
    return [for (final id in pending) ?byId[id], ...widget.shares.where((s) => !pending.contains(s.type.id))];
  }

  void _onReorder(int from, int to) {
    HapticFeedback.mediumImpact();
    final ids = _ordered.map((s) => s.type.id).toList();
    ids.insert(to, ids.removeAt(from));
    setState(() => _pending = ids);
    ref.read(investmentRepositoryProvider).reorderTypes(ids);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final list = _ordered;
    final total = list.fold(0, (s, x) => s + x.amount);

    return DecoratedBox(
      decoration: cardDecoration(context, radius: 20),
      child: ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        padding: const EdgeInsets.symmetric(vertical: 6),
        itemCount: list.length,
        onReorderItem: _onReorder,
        proxyDecorator: (child, index, animation) => AnimatedBuilder(
          animation: animation,
          builder: (context, child) => Material(
            elevation: 8 * animation.value,
            color: p.card,
            shadowColor: Colors.black26,
            borderRadius: BorderRadius.circular(16),
            child: Transform.scale(scale: 1 + 0.03 * animation.value, child: child),
          ),
          child: child,
        ),
        itemBuilder: (context, i) {
          final s = list[i];
          final ty = s.type;
          final share = total == 0 ? 0.0 : s.amount / total;
          final other = widget.other[ty.id] ?? 0;
          return Pressable(
            key: ValueKey(ty.id),
            scale: 0.98,
            onTap: () => showInvestmentSheet(context, typeId: ty.id),
            onLongPress: () => showInvestmentTypeEditor(context, type: ty),
            child: Padding(
              key: Key('invCard_${ty.builtInKey ?? ty.id}'),
              padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 8),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ty.colorValue.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: AppEmoji(ty.emoji, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                [
                                  investmentTypeName(ty, l10n),
                                  if (s.quantity > 0) '${formatMajor(s.quantity)} ${ty.unit ?? ''}'.trim(),
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              s.amount > 0 || other == 0
                                  ? formatMoney(s.amount, widget.currency, l10n)
                                  : formatMoney(
                                      other,
                                      AppCurrency.values.firstWhere((c) => c != widget.currency),
                                      l10n,
                                    ),
                              style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(end: share),
                                  duration: const Duration(milliseconds: 450),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, v, _) => LinearProgressIndicator(
                                    value: v,
                                    minHeight: 6,
                                    color: ty.colorValue,
                                    backgroundColor: p.fill,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 44,
                              child: Text(
                                s.amount == 0 && other != 0 ? '' : _pct(s.amount, total),
                                textAlign: TextAlign.end,
                                style: t.labelSmall?.copyWith(color: ty.colorValue, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  ReorderableDragStartListener(
                    index: i,
                    child: Padding(
                      key: Key('invDrag_${ty.builtInKey ?? ty.id}'),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                      child: Icon(CupertinoIcons.line_horizontal_3, color: p.tertiaryLabel, size: 22),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
