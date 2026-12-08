import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/tables.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../../settings/data/settings_repository.dart';
import '../data/investment_repository.dart';
import 'investment_sheet.dart';
import 'investment_type_editor.dart';
import 'investment_ui.dart';

/// Gold, silver and other holdings: total, a card per type and the history.
class InvestmentsTab extends ConsumerWidget {
  const InvestmentsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final items = ref.watch(allInvestmentsProvider).value ?? const <InvestmentWithType>[];
    final types = ref.watch(investmentTypesProvider).value ?? const [];
    final currency = ref.watch(settingsProvider.select((s) => s.defaultCurrency));
    final other = AppCurrency.values.firstWhere((c) => c != currency);

    int total(AppCurrency c, [String? typeId]) => items
        .where((i) => i.investment.currency == c && (typeId == null || i.type.id == typeId))
        .fold(0, (s, i) => s + i.investment.amount);
    double qty(String typeId) => items
        .where((i) => i.type.id == typeId && i.investment.quantity != null)
        .fold(0.0, (s, i) => s + i.investment.quantity!);

    // Types with holdings first, then the rest (so they can be added to).
    final used = {for (final i in items) i.type.id};
    final cards = [...types.where((x) => used.contains(x.id)), ...types.where((x) => !used.contains(x.id))];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.totalInvested, style: t.bodyMedium?.copyWith(color: Colors.white70)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        formatMoney(total(currency), currency, l10n),
                        key: const Key('investTotal'),
                        style: t.displaySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (total(other) != 0)
                      Text(
                        '+ ${formatMoney(total(other), other, l10n)}',
                        style: t.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              const Text('📈', style: TextStyle(fontSize: 44)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('addInvestmentButton'),
          onPressed: () => showInvestmentSheet(context),
          icon: const Icon(CupertinoIcons.add, size: 20),
          label: Text(l10n.addInvestment),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            backgroundColor: AppColors.invest,
            foregroundColor: Colors.black87,
          ),
        ),
        SectionHeader(
          l10n.byType,
          trailing: TextButton.icon(
            key: const Key('addInvestmentType'),
            onPressed: () => showInvestmentTypeEditor(context),
            icon: const Icon(CupertinoIcons.add_circled, size: 18),
            label: Text(l10n.addInvestmentType),
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.55,
          children: [
            for (final ty in cards)
              Pressable(
                key: Key('invCard_${ty.builtInKey ?? ty.id}'),
                scale: 0.95,
                onTap: () => showInvestmentSheet(context, typeId: ty.id),
                onLongPress: () => showInvestmentTypeEditor(context, type: ty),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: cardDecoration(context, radius: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: ty.colorValue.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Text(ty.emoji, style: const TextStyle(fontSize: 18)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              investmentTypeName(ty, l10n),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      if (used.contains(ty.id)) ...[
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            total(currency, ty.id) != 0 || total(other, ty.id) == 0
                                ? formatMoney(total(currency, ty.id), currency, l10n)
                                : formatMoney(total(other, ty.id), other, l10n),
                            style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          [
                            if (total(other, ty.id) != 0 && total(currency, ty.id) != 0)
                              '+ ${formatMoney(total(other, ty.id), other, l10n)}',
                            if (qty(ty.id) > 0) '${formatMajor(qty(ty.id))} ${ty.unit ?? ''}'.trim(),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(color: ty.colorValue, fontWeight: FontWeight.w600),
                        ),
                      ] else
                        Row(
                          children: [
                            Icon(CupertinoIcons.add_circled, size: 16, color: p.tertiaryLabel),
                            const SizedBox(width: 4),
                            Text(l10n.confirmAdd, style: t.bodySmall?.copyWith(color: p.tertiaryLabel)),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        SectionHeader(l10n.records),
        if (items.isEmpty)
          AppCard(
            child: EmptyState(emoji: '🥇', title: l10n.noInvestments, subtitle: l10n.noInvestmentsHint),
          )
        else
          InsetSection(
            children: [
              for (final i in items)
                SwipeRow(
                  id: i.investment.id,
                  onTap: () => showInvestmentSheet(context, existing: i.investment),
                  onEdit: () => showInvestmentSheet(context, existing: i.investment),
                  onDelete: () {
                    final repo = ref.read(investmentRepositoryProvider);
                    repo.delete(i.investment.id);
                    showUndoSnack(context, l10n.deleted, () => repo.restore(i.investment));
                  },
                  child: RowContent(
                    leading: Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i.type.colorValue.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Text(i.type.emoji, style: const TextStyle(fontSize: 21)),
                    ),
                    title: [
                      investmentTypeName(i.type, l10n),
                      if (i.investment.quantity != null)
                        '${formatMajor(i.investment.quantity!)} ${i.type.unit ?? ''}'.trim(),
                    ].join(' · '),
                    subtitle: [
                      formatFullDate(i.investment.date, context.langCode),
                      switch (i.investment.source) {
                        FundSource.vault => l10n.fromVault,
                        FundSource.salary => l10n.fromSalary,
                        FundSource.none => null,
                      },
                      i.investment.note,
                    ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
                    trailing: MoneyText(formatMoney(i.investment.amount, i.investment.currency, l10n)),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
