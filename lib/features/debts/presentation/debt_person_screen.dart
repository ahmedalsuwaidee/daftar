import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../../people/data/people_repository.dart';
import '../../people/presentation/person_sheet.dart';
import '../application/debt_providers.dart';
import '../data/debt_repository.dart';
import 'debt_entry_sheet.dart';
import 'debt_ui.dart';

class DebtPersonScreen extends ConsumerWidget {
  const DebtPersonScreen({super.key, required this.personId});
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final person = ref.watch(personProvider(personId)).value;
    final entries = ref.watch(personDebtsProvider(personId)).value ?? const <DebtRow>[];
    if (person == null) return const Scaffold();
    final balance = netBalance(entries);

    final p = context.palette;
    final t = Theme.of(context).textTheme;

    return LargeTitlePage(
      title: person.name,
      trailing: NavIconButton(
        key: const Key('personMenu'),
        icon: CupertinoIcons.ellipsis,
        tooltip: l10n.more,
        onTap: () => showActionSheet(
          context,
          title: person.name,
          actions: [
            SheetAction(
              l10n.editPerson,
              () => showPersonSheet(context, group: PersonGroup.debt, existing: person),
              icon: CupertinoIcons.pencil,
            ),
            SheetAction(
              l10n.deletePerson,
              () async {
                if (await confirmAlert(context, message: l10n.deletePersonConfirm)) {
                  await ref.read(peopleRepositoryProvider).delete(personId);
                  if (context.mounted) Navigator.pop(context);
                }
              },
              icon: CupertinoIcons.trash,
              destructive: true,
            ),
          ],
        ),
      ),
      slivers: [
        PageBody(
          children: [
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  InitialAvatar(person.name, size: 64),
                  if (person.phone != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      person.phone!,
                      textDirection: TextDirection.ltr,
                      style: t.bodyMedium?.copyWith(color: p.secondaryLabel),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (balance.isEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(CupertinoIcons.checkmark_seal_fill, color: AppColors.income),
                        const SizedBox(width: 6),
                        Text(l10n.settled, style: t.titleLarge?.copyWith(color: AppColors.income)),
                      ],
                    ),
                  for (final e in balance.entries) ...[
                    Text(
                      e.value > 0 ? l10n.owesYou : l10n.youOwe,
                      style: t.bodyMedium?.copyWith(color: p.secondaryLabel),
                    ),
                    Text(
                      formatMoney(e.value.abs(), e.key, l10n),
                      key: Key('balance_${e.key.code}'),
                      style: t.displaySmall?.copyWith(color: e.value > 0 ? AppColors.income : AppColors.expense),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 3,
              children: [
                for (final type in DebtType.values)
                  AppCard(
                    key: Key('debt_${type.name}'),
                    padding: EdgeInsets.zero,
                    onTap: () => showDebtEntrySheet(context, person: person, type: type),
                    child: Center(
                      child: Text(
                        '${debtTypeEmoji(type)}  ${debtTypeLabel(type, l10n)}',
                        style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: debtTypeColor(type)),
                      ),
                    ),
                  ),
              ],
            ),
            SectionHeader(l10n.history),
            if (entries.isEmpty)
              AppCard(
                child: EmptyState(emoji: '📒', title: l10n.noEntries),
              )
            else
              InsetSection(
                children: [
                  for (final r in entries)
                    SwipeRow(
                      id: r.id,
                      onTap: () => showDebtEntrySheet(context, person: person, type: r.type, existing: r),
                      onEdit: () => showDebtEntrySheet(context, person: person, type: r.type, existing: r),
                      onDelete: () {
                        final repo = ref.read(debtRepositoryProvider);
                        repo.delete(r.id);
                        showUndoSnack(context, l10n.deleted, () => repo.restore(r));
                      },
                      child: RowContent(
                        leading: EmojiAvatar(emoji: debtTypeEmoji(r.type), color: debtTypeColor(r.type), size: 38),
                        title: debtTypeLabel(r.type, l10n),
                        subtitle: [formatFullDate(r.date, context.langCode), ?r.note].join(' · '),
                        trailing: MoneyText(formatMoney(r.amount, r.currency, l10n), color: debtTypeColor(r.type)),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
