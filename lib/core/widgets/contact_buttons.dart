import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../utils/contact_launcher.dart';
import '../utils/l10n_ext.dart';
import 'common.dart';
import 'ios.dart';

const _whatsappGreen = Color(0xFF25D366);

/// "Call" and "WhatsApp" buttons for a person with a phone number.
class ContactButtons extends StatelessWidget {
  const ContactButtons({super.key, required this.phone, this.message, this.onDark = false});
  final String phone;

  /// Pre-filled WhatsApp text (e.g. a debt reminder).
  final String? message;

  /// Styled for a colored (gradient) background.
  final bool onDark;

  Future<void> _run(BuildContext context, Future<bool> Function() action) async {
    var ok = false;
    try {
      ok = await action();
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) showInfoSnack(context, context.l10n.cannotOpen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: _Button(
            key: const Key('callButton'),
            icon: CupertinoIcons.phone_fill,
            label: l10n.call,
            color: onDark ? Colors.white : const Color(0xFF0EA5E9),
            onDark: onDark,
            onTap: () => _run(context, () => callPhone(phone)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Button(
            key: const Key('whatsappButton'),
            icon: CupertinoIcons.chat_bubble_text_fill,
            label: l10n.whatsapp,
            color: onDark ? Colors.white : _whatsappGreen,
            onDark: onDark,
            onTap: () => _run(context, () => openWhatsApp(phone, message: message)),
          ),
        ),
      ],
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onDark,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final bool onDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    scale: 0.94,
    child: Container(
      height: 44,
      decoration: BoxDecoration(
        color: onDark ? Colors.white.withValues(alpha: 0.18) : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}

/// Compact round "call" and "WhatsApp" icons, for the end of a list row.
class ContactIconButtons extends StatelessWidget {
  const ContactIconButtons({super.key, required this.phone, required this.id});
  final String phone;

  /// Used in the keys: `quickCall_<id>`, `quickWhatsapp_<id>`.
  final String id;

  Future<void> _run(BuildContext context, Future<bool> Function() action) async {
    var ok = false;
    try {
      ok = await action();
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) showInfoSnack(context, context.l10n.cannotOpen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Round(
          key: Key('quickCall_$id'),
          tooltip: l10n.call,
          icon: CupertinoIcons.phone_fill,
          color: const Color(0xFF0EA5E9),
          onTap: () => _run(context, () => callPhone(phone)),
        ),
        const SizedBox(width: 6),
        _Round(
          key: Key('quickWhatsapp_$id'),
          tooltip: l10n.whatsapp,
          icon: CupertinoIcons.chat_bubble_text_fill,
          color: _whatsappGreen,
          onTap: () => _run(context, () => openWhatsApp(phone)),
        ),
      ],
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({super.key, required this.tooltip, required this.icon, required this.color, required this.onTap});
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Pressable(
      onTap: onTap,
      scale: 0.85,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
        child: Icon(icon, color: color, size: 18),
      ),
    ),
  );
}
