import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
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
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navPurchases)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('addPurchasePerson'),
        heroTag: 'addPurchasePerson',
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(l10n.addPerson),
        onPressed: () async {
          final p = await showPersonSheet(context, group: PersonGroup.purchase);
          if (p != null && context.mounted) {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PurchasePersonScreen(personId: p.id)));
          }
        },
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          if (people.isNotEmpty)
            Card(
              color: scheme.tertiaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const Text('🛍️', style: TextStyle(fontSize: 34)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.totalPurchases, style: TextStyle(color: scheme.onTertiaryContainer)),
                          if (grand.isEmpty)
                            Text(
                              formatMoney(0, AppCurrency.iqd, l10n),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: scheme.onTertiaryContainer,
                              ),
                            ),
                          for (final e in grand.entries)
                            Text(
                              formatMoney(e.value, e.key, l10n),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: scheme.onTertiaryContainer,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (people.isNotEmpty) SectionHeader(l10n.people),
          if (people.isEmpty) EmptyState(emoji: '🛍️', title: l10n.noPeopleYet, subtitle: l10n.noPurchasesHint),
          for (final p in people)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 6, 16, 6),
                  leading: InitialAvatar(p.name),
                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(l10n.purchasesCount(summary[p.id]?.count ?? 0)),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final e in (summary[p.id]?.totals ?? const <AppCurrency, int>{}).entries)
                        Text(
                          formatMoney(e.value, e.key, l10n),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                    ],
                  ),
                  onTap: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => PurchasePersonScreen(personId: p.id))),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
