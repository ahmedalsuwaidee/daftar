import 'package:flutter/foundation.dart';

/// Half-open interval [start, end) used for queries.
@immutable
class DayRange {
  const DayRange(this.start, this.end);

  factory DayRange.day(DateTime d) {
    final s = DateTime(d.year, d.month, d.day);
    return DayRange(s, DateTime(d.year, d.month, d.day + 1));
  }

  factory DayRange.today() => DayRange.day(DateTime.now());

  final DateTime start;
  final DateTime end;

  @override
  bool operator ==(Object other) =>
      other is DayRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
