import 'package:flutter/foundation.dart';

/// A calendar month, used for filtering and month navigation.
@immutable
class YearMonth implements Comparable<YearMonth> {
  const YearMonth(this.year, this.month);

  factory YearMonth.fromDate(DateTime d) => YearMonth(d.year, d.month);

  factory YearMonth.now() => YearMonth.fromDate(DateTime.now());

  final int year;
  final int month;

  /// Inclusive start of the month (local time).
  DateTime get start => DateTime(year, month);

  /// Exclusive end of the month (start of next month).
  DateTime get end => DateTime(year, month + 1);

  int get daysInMonth => DateTime(year, month + 1, 0).day;

  YearMonth get next => YearMonth.fromDate(DateTime(year, month + 1));
  YearMonth get previous => YearMonth.fromDate(DateTime(year, month - 1));

  bool contains(DateTime d) => !d.isBefore(start) && d.isBefore(end);

  @override
  int compareTo(YearMonth other) =>
      year != other.year ? year.compareTo(other.year) : month.compareTo(other.month);

  @override
  bool operator ==(Object other) =>
      other is YearMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}';
}
