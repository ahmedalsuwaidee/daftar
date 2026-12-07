import 'package:material_ui/material_ui.dart';

import '../utils/formatters.dart';
import '../utils/l10n_ext.dart';

bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String relativeDayLabel(BuildContext context, DateTime d) {
  final now = DateTime.now();
  if (isSameDay(d, now)) return context.l10n.today;
  if (isSameDay(d, now.subtract(const Duration(days: 1)))) return context.l10n.yesterday;
  return formatDayMonth(d, context.langCode);
}

/// Tappable chip showing "اليوم" / a date; opens a date picker.
class DateChip extends StatelessWidget {
  const DateChip({super.key, required this.date, required this.onChanged});
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: const Icon(Icons.calendar_today, size: 16),
      label: Text(relativeDayLabel(context, date)),
      onPressed: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2015),
          lastDate: DateTime.now().add(const Duration(days: 366)),
        );
        if (picked != null) {
          onChanged(DateTime(picked.year, picked.month, picked.day, date.hour, date.minute));
        }
      },
    );
  }
}
