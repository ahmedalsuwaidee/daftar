import 'package:material_ui/material_ui.dart';

import 'emoji.dart';

import '../theme/app_theme.dart';
import '../utils/l10n_ext.dart';
import 'ios.dart';
import 'motion.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.emoji, required this.title, this.subtitle});
  final String emoji;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingEmoji(emoji, size: 72),
          const SizedBox(height: 14),
          Text(title, style: t.titleMedium, textAlign: TextAlign.center),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: t.bodyMedium?.copyWith(color: context.palette.secondaryLabel),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

/// Bold section title (as in Apple's Health/Wallet dashboards).
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(4, 24, 0, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Small rounded square with an emoji on a tinted background.
class EmojiAvatar extends StatelessWidget {
  const EmojiAvatar({super.key, required this.emoji, required this.color, this.size = 44});
  final String emoji;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color.withValues(alpha: 0.16), shape: BoxShape.circle),
    child: AppEmoji(emoji, size: size * 0.58),
  );
}

/// Circle with the person's initial.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar(this.name, {super.key, this.size = 44});
  final String name;
  final double size;

  static const _palette = [
    Color(0xFF00897B),
    Color(0xFF5E35B1),
    Color(0xFFD81B60),
    Color(0xFF3949AB),
    Color(0xFFF4511E),
    Color(0xFF6D4C41),
    Color(0xFF00ACC1),
  ];

  @override
  Widget build(BuildContext context) {
    final color = _palette[name.hashCode.abs() % _palette.length];
    final initial = name.trim().isEmpty ? '?' : name.trim().characters.first;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: color.withValues(alpha: 0.15),
      child: Text(
        initial,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: size * 0.4),
      ),
    );
  }
}

Future<bool> confirmDialog(BuildContext context, {required String message, String? confirmLabel}) =>
    confirmAlert(context, message: message, confirmLabel: confirmLabel);

const kUndoDuration = Duration(seconds: 5);

/// "Saved · Undo" bar that hides itself after five seconds, with a small
/// countdown ring so it's clear it will go away.
void showUndoSnack(BuildContext context, String message, VoidCallback onUndo) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: _UndoContent(message: message),
      behavior: SnackBarBehavior.floating,
      duration: kUndoDuration,
      // An action normally keeps the bar until dismissed; we want it to go.
      persist: false,
      dismissDirection: DismissDirection.horizontal,
      action: SnackBarAction(label: context.l10n.undo, onPressed: onUndo),
    ),
  );
}

class _UndoContent extends StatelessWidget {
  const _UndoContent({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: kUndoDuration,
        builder: (context, v, _) => SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            value: v,
            strokeWidth: 2.4,
            color: Colors.white,
            backgroundColor: Colors.white24,
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis)),
    ],
  );
}

void showInfoSnack(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 2)),
  );
}

/// Opens a bottom sheet that resizes with the keyboard.
Future<T?> showAppSheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  // The sheet rides on top of the keyboard.
  // Not animated: the focused field scrolls into view right after the inset
  // changes, so the sheet must already have its final size by then.
  builder: (ctx) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
    child: child,
  ),
);

/// A big tappable row that opens another page (e.g. investments inside the
/// wallet), so the tab bar can stay short.
class EntryCard extends StatelessWidget {
  const EntryCard({
    super.key,
    required this.emoji,
    required this.color,
    required this.title,
    this.subtitle,
    required this.onTap,
  });
  final String emoji;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: cardDecoration(context, radius: 20),
        child: Row(
          children: [
            EmojiAvatar(emoji: emoji, color: color, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  if (subtitle != null)
                    Text(subtitle!, style: t.bodySmall?.copyWith(color: context.palette.secondaryLabel)),
                ],
              ),
            ),
            const Chevron(),
          ],
        ),
      ),
    );
  }
}
