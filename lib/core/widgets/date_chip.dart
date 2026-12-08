import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode, CupertinoIcons, showCupertinoModalPopup;
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/l10n_ext.dart';
import 'ios.dart';

bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String relativeDayLabel(BuildContext context, DateTime d) {
  final now = DateTime.now();
  if (isSameDay(d, now)) return context.l10n.today;
  if (isSameDay(d, now.subtract(const Duration(days: 1)))) return context.l10n.yesterday;
  return formatDayMonth(d, context.langCode);
}

/// Pill showing "اليوم" / a date; opens an iOS wheel date picker.
class DateChip extends StatelessWidget {
  const DateChip({super.key, required this.date, required this.onChanged});
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    final p = context.palette;
    var picked = date;
    final ok = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (ctx) => Container(
        height: 300,
        decoration: BoxDecoration(
          color: p.cardRaised,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.l10n.cancel)),
                  TextButton(
                    key: const Key('dateDone'),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(ctx.l10n.confirm, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              Expanded(
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: date,
                  minimumDate: DateTime(2015),
                  maximumDate: DateTime.now().add(const Duration(days: 366)),
                  onDateTimeChanged: (d) => picked = d,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok ?? false) onChanged(DateTime(picked.year, picked.month, picked.day, date.hour, date.minute));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: () => _pick(context),
      scale: 0.92,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: p.fill, borderRadius: BorderRadius.circular(18)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.calendar, size: 17, color: p.accent),
            const SizedBox(width: 6),
            Text(
              relativeDayLabel(context, date),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: p.accent, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
