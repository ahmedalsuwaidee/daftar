import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/emoji.dart';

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
            _BalanceHero(person: person, balance: balance),
            const SizedBox(height: 8),
            SectionHeader(l10n.whatToRecord),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.05,
              children: [
                for (final type in [DebtType.lent, DebtType.borrowed, DebtType.theyRepaid, DebtType.iRepaid])
                  Pressable(
                    key: Key('debt_${type.name}'),
                    scale: 0.95,
                    onTap: () => showDebtEntrySheet(context, person: person, type: type),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: cardDecoration(context, radius: 18),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: debtTypeColor(type).withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: AppEmoji(debtTypeEmoji(type), size: 22),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  debtTypeLabel(type, l10n),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w700, color: debtTypeColor(type)),
                                ),
                                Text(
                                  debtTypeDesc(type, l10n),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.labelSmall?.copyWith(color: p.secondaryLabel),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            SectionHeader(l10n.history),
            if (entries.isEmpty)
              AppCard(
                child: EmptyState(emoji: '📒', title: l10n.noEntries, subtitle: l10n.noEntriesHint),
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
                        leading: Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: debtTypeColor(r.type).withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: AppEmoji(debtTypeEmoji(r.type), size: 22),
                        ),
                        title: debtTypeLabel(r.type, l10n),
                        subtitle: [
                          formatFullDate(r.date, context.langCode),
                          ?debtSourceLabel(r, l10n),
                          ?r.note,
                        ].join(' · '),
                        trailing: MoneyText(
                          formatMoney(r.amount, r.currency, l10n, sign: r.type.sign > 0 ? '+' : '-'),
                          color: debtTypeColor(r.type),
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

/// Colored card with what's owed, plus call / WhatsApp.
class _BalanceHero extends StatelessWidget {
  const _BalanceHero({required this.person, required this.balance});
  final PersonRow person;
  final Map<AppCurrency, int> balance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final owesMe = balance.values.any((v) => v > 0);
    final iOwe = balance.values.any((v) => v < 0);
    final colors = balance.isEmpty
        ? const [Color(0xFF475569), Color(0xFF334155)]
        : owesMe && !iOwe
        ? const [Color(0xFF10B981), Color(0xFF047857)]
        : iOwe && !owesMe
        ? const [Color(0xFFF43F5E), Color(0xFFBE123C)]
        : AppColors.heroGradient;
    final phone = person.phone?.trim();
    final owed = balance.entries.where((e) => e.value > 0).map((e) => formatMoney(e.value, e.key, l10n)).join(' + ');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: colors,
        ),
        boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white.withValues(alpha: 0.22),
                child: Text(
                  person.name.trim().isEmpty ? '?' : person.name.trim().characters.first,
                  style: t.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      balance.isEmpty
                          ? l10n.settled
                          : owesMe && !iOwe
                          ? l10n.owesYou
                          : iOwe && !owesMe
                          ? l10n.youOwe
                          : l10n.netDebts,
                      style: t.bodyMedium?.copyWith(color: Colors.white70),
                    ),
                    if (balance.isEmpty)
                      Row(
                        children: [
                          const Icon(CupertinoIcons.checkmark_seal_fill, color: Colors.white, size: 22),
                          const SizedBox(width: 6),
                          Text(
                            l10n.settled,
                            style: t.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    for (final e in balance.entries)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          formatMoney(e.value.abs(), e.key, l10n, sign: balance.length > 1 && e.value < 0 ? '-' : ''),
                          key: Key('balance_${e.key.code}'),
                          style: t.displaySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (phone != null && phone.isNotEmpty) ...[
            Text(
              phone,
              textDirection: TextDirection.ltr,
              style: t.bodySmall?.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: 8),
            ContactButtons(
              phone: phone,
              onDark: true,
              message: owed.isEmpty ? null : l10n.debtReminder(person.name, owed),
            ),
          ] else
            Pressable(
              key: const Key('addPhoneButton'),
              onTap: () => showPersonSheet(context, group: PersonGroup.debt, existing: person),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(CupertinoIcons.phone_badge_plus, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.addPhone,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelLarge?.copyWith(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
