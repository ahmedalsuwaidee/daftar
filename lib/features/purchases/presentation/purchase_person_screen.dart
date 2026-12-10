import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/money_math.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/contact_buttons.dart';
import '../../../core/widgets/ios.dart';
import '../../people/data/people_repository.dart';
import '../../people/presentation/person_sheet.dart';
import '../application/purchase_providers.dart';
import '../data/purchase_repository.dart';
import 'purchase_sheet.dart';

class PurchasePersonScreen extends ConsumerWidget {
  const PurchasePersonScreen({super.key, required this.personId});
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final person = ref.watch(personProvider(personId)).value;
    final items = ref.watch(personPurchasesProvider(personId)).value ?? const <PurchaseRow>[];
    if (person == null) return const Scaffold();
    final totals = sumByCurrency<PurchaseRow>(items, (r) => r.currency, (r) => r.amount);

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
              () => showPersonSheet(context, group: PersonGroup.purchase, existing: person),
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
      bottomPadding: 96,
      floatingActionButton: FloatingPill(
        key: const Key('addPurchase'),
        icon: CupertinoIcons.cart_badge_plus,
        label: l10n.addPurchase,
        onTap: () => showPurchaseSheet(context, personId: personId),
      ),
      slivers: [
        PageBody(
          children: [
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      InitialAvatar(person.name, size: 56),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.purchasesCount(items.length),
                              style: t.bodyMedium?.copyWith(color: context.palette.secondaryLabel),
                            ),
                            for (final e in totals.entries)
                              Text(formatMoney(e.value, e.key, l10n), style: t.headlineSmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (person.phone?.trim().isNotEmpty ?? false) ...[
                    const SizedBox(height: 14),
                    ContactButtons(phone: person.phone!.trim()),
                  ],
                ],
              ),
            ),
            SectionHeader(l10n.history),
            if (items.isEmpty)
              AppCard(
                child: EmptyState(emoji: '🛒', title: l10n.noEntries, subtitle: l10n.noEntriesHint),
              )
            else
              InsetSection(
                children: [
                  for (final r in items)
                    SwipeRow(
                      id: r.id,
                      onTap: () => showPurchaseSheet(context, personId: personId, existing: r),
                      onEdit: () => showPurchaseSheet(context, personId: personId, existing: r),
                      onDelete: () {
                        final repo = ref.read(purchaseRepositoryProvider);
                        repo.delete(r.id);
                        showUndoSnack(context, l10n.deleted, () => repo.restore(r), emoji: '🗑️');
                      },
                      child: RowContent(
                        leading: const EmojiAvatar(emoji: '🛍️', color: AppColors.pink, size: 38),
                        title: r.item,
                        subtitle: [formatFullDate(r.date, context.langCode), ?r.note].join(' · '),
                        trailing: MoneyText(formatMoney(r.amount, r.currency, l10n)),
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
