import 'package:material_ui/material_ui.dart';

export 'app_sheet.dart';

import 'emoji.dart';

import '../theme/app_theme.dart';
import '../utils/l10n_ext.dart';
import 'ios.dart';
import '../motion/motion.dart';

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

const kUndoDuration = Duration(seconds: 6);

/// "Saved 🍔 · Undo" bar that hides itself after six seconds, with a small
/// countdown ring so it's clear it will go away. Without [onUndo] it is a
/// plain "saved" note.
void showUndoSnack(BuildContext context, String message, VoidCallback? onUndo, {String? emoji}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: _UndoContent(message: message, emoji: emoji, countdown: onUndo != null),
      behavior: SnackBarBehavior.floating,
      duration: onUndo != null ? kUndoDuration : const Duration(milliseconds: 2500),
      // An action normally keeps the bar until dismissed; we want it to go.
      persist: false,
      dismissDirection: DismissDirection.horizontal,
      action: onUndo == null ? null : SnackBarAction(label: context.l10n.undo, onPressed: onUndo),
    ),
  );
}

/// The friendly note after something is saved, ending with its emoji.
void showSavedSnack(BuildContext context, String message, String emoji, {VoidCallback? onUndo}) =>
    showUndoSnack(context, message, onUndo, emoji: emoji);

class _UndoContent extends StatelessWidget {
  const _UndoContent({required this.message, this.emoji, this.countdown = true});
  final String message;
  final String? emoji;
  final bool countdown;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (countdown) ...[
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
      ],
      Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: message),
              if (emoji != null) ...[const TextSpan(text: ' '), emojiSpan(emoji!, 20)],
            ],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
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
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: cardDecoration(context),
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
