import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../debts/application/debt_providers.dart';
import '../../investments/data/investment_repository.dart';

/// Cash effect of a debt entry on my money: lending or repaying takes money
/// out (negative), borrowing or being repaid brings money in (positive).
int debtCashEffect(DebtRow r) => -r.type.sign * r.amount;

/// One movement of money in or out of the savings box or a month's salary,
/// caused by a debt entry or an investment.
class FundFlow {
  const FundFlow(this.source, this.currency, this.amount, this.date, {this.debt, this.investment});
  final FundSource source;
  final AppCurrency currency;

  /// Positive = money in, negative = money out.
  final int amount;
  final DateTime date;

  /// What caused it (exactly one is set).
  final DebtRow? debt;
  final InvestmentWithType? investment;
}

/// Every debt / investment flow linked to the savings box or the salary.
final fundFlowsProvider = Provider<List<FundFlow>>((ref) {
  final debts = ref.watch(allDebtsProvider).value ?? const <DebtRow>[];
  final investments = ref.watch(allInvestmentsProvider).value ?? const <InvestmentWithType>[];
  return [
    for (final d in debts)
      if (d.source != FundSource.none) FundFlow(d.source, d.currency, debtCashEffect(d), d.date, debt: d),
    for (final i in investments)
      if (i.investment.source != FundSource.none)
        FundFlow(i.investment.source, i.investment.currency, -i.investment.amount, i.investment.date, investment: i),
  ];
});
