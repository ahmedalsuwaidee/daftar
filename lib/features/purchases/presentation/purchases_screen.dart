import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/contact_buttons.dart';
import '../../../core/widgets/ios.dart';
import '../../people/data/people_repository.dart';
import '../../people/presentation/person_sheet.dart';
import '../application/purchase_providers.dart';
import 'purchase_person_screen.dart';

/// Purchases made for other people — separate from salary and expenses.
class PurchasesScreen extends ConsumerWidget {
  const PurchasesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final people = ref.watch(peopleProvider(PersonGroup.purchase)).value ?? const <PersonRow>[];
    final summary = ref.watch(purchaseSummaryProvider);
    final grand = <AppCurrency, int>{};
    for (final s in summary.values) {
      s.totals.forEach((c, v) => grand[c] = (grand[c] ?? 0) + v);
    }
    final t = Theme.of(context).textTheme;

    Future<void> addPerson() async {
      final p = await showPersonSheet(context, group: PersonGroup.purchase);
      if (p != null && context.mounted) {
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PurchasePersonScreen(personId: p.id)));
      }
    }

    return LargeTitlePage(
      title: l10n.navPurchases,
      trailing: NavIconButton(icon: CupertinoIcons.person_add, onTap: addPerson, tooltip: l10n.addPerson),
      bottomPadding: 96,
      floatingActionButton: FloatingPill(
        key: const Key('addPurchasePerson'),
        icon: CupertinoIcons.person_add,
        label: l10n.addPerson,
        onTap: addPerson,
      ),
      slivers: [
        PageBody(
          children: [
            if (people.isNotEmpty)
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const IconBadge(CupertinoIcons.bag_fill, color: AppColors.pink, size: 44),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.totalPurchases,
                            style: t.bodyMedium?.copyWith(color: context.palette.secondaryLabel),
                          ),
                          if (grand.isEmpty)
                            Text(
                              formatMoney(0, AppCurrency.iqd, l10n),
                              style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          for (final e in grand.entries)
                            Text(
                              formatMoney(e.value, e.key, l10n),
                              style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (people.isNotEmpty) SectionHeader(l10n.people),
            if (people.isEmpty)
              AppCard(
                child: EmptyState(emoji: '🛍️', title: l10n.noPeopleYet, subtitle: l10n.noPurchasesHint),
              )
            else
              InsetSection(
                children: [
                  for (final p in people)
                    SwipeRow(
                      id: p.id,
                      onTap: () =>
                          Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => PurchasePersonScreen(personId: p.id))),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: RowContent(
                                leading: InitialAvatar(p.name, size: 38),
                                title: p.name,
                                subtitle: l10n.purchasesCount(summary[p.id]?.count ?? 0),
                                trailing: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    for (final e in (summary[p.id]?.totals ?? const <AppCurrency, int>{}).entries)
                                      MoneyText(formatMoney(e.value, e.key, l10n)),
                                  ],
                                ),
                              ),
                            ),
                            if (p.phone?.trim().isNotEmpty ?? false) ...[
                              const SizedBox(width: 8),
                              ContactIconButtons(phone: p.phone!.trim(), id: p.id),
                            ] else
                              const Chevron(),
                          ],
                        ),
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
