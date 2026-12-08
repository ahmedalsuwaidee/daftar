import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActionSheet,
        CupertinoActionSheetAction,
        CupertinoAlertDialog,
        CupertinoDialogAction,
        CupertinoSliverNavigationBar,
        CupertinoSliverRefreshControl,
        CupertinoSlidingSegmentedControl,
        showCupertinoDialog,
        showCupertinoModalPopup;
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/l10n_ext.dart';

export 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSliverRefreshControl;

/// Shrinks slightly while pressed, like UIKit buttons and cards.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.96,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _set(false);
              HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: _down ? 0.85 : 1,
          duration: const Duration(milliseconds: 140),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Rounded card with a very soft shadow in light mode.
BoxDecoration cardDecoration(BuildContext context, {Color? color, double radius = 20}) {
  final light = Theme.of(context).brightness == Brightness.light;
  return BoxDecoration(
    color: color ?? context.palette.card,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: light ? const [BoxShadow(color: Color(0x0D0F172A), blurRadius: 18, offset: Offset(0, 6))] : null,
  );
}

/// A white rounded card on the grouped background.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: cardDecoration(context, color: color),
      child: Padding(padding: padding, child: child),
    );
    return onTap == null ? card : Pressable(onTap: onTap, scale: 0.98, child: card);
  }
}

/// iOS "inset grouped" section: optional small header, rows separated by
/// hairlines that start after the leading icon, optional footer.
class InsetSection extends StatelessWidget {
  const InsetSection({super.key, this.header, this.footer, required this.children, this.headerTrailing});
  final String? header;
  final Widget? headerTrailing;
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i != children.length - 1) {
        rows.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 62),
            child: Container(height: 0.5, color: p.separator),
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null || headerTrailing != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 8, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(header ?? '', style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
                ),
                ?headerTrailing,
              ],
            ),
          ),
        DecoratedBox(
          decoration: cardDecoration(context),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 0),
            child: Text(footer!, style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
          ),
      ],
    );
  }
}

/// A settings-style row with a colored icon square.
class SectionRow extends StatelessWidget {
  const SectionRow({
    super.key,
    this.icon,
    this.iconColor,
    this.leading,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.chevron = true,
    this.destructive = false,
  });

  final IconData? icon;
  final Color? iconColor;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chevron;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final lead = leading ?? (icon != null ? IconBadge(icon!, color: iconColor ?? p.accent) : null);
    return _Highlight(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
          child: Row(
            children: [
              if (lead != null) ...[lead, const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: t.bodyLarge?.copyWith(color: destructive ? AppColors.expense : null),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: t.bodySmall?.copyWith(color: p.secondaryLabel),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 8),
                Text(value!, style: t.bodyLarge?.copyWith(color: p.secondaryLabel)),
              ],
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              if (chevron && onTap != null) ...[const SizedBox(width: 6), const Chevron()],
            ],
          ),
        ),
      ),
    );
  }
}

/// Grey highlight while pressed (table-view cell behavior).
class _Highlight extends StatefulWidget {
  const _Highlight({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  State<_Highlight> createState() => _HighlightState();
}

class _HighlightState extends State<_Highlight> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap!();
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: _down ? 0 : 250),
        color: _down ? context.palette.fill : Colors.transparent,
        child: widget.child,
      ),
    );
  }
}

class Chevron extends StatelessWidget {
  const Chevron({super.key});

  @override
  Widget build(BuildContext context) => Icon(
    Icons.arrow_forward_ios_rounded,
    size: 14,
    color: context.palette.tertiaryLabel,
    textDirection: Directionality.of(context),
  );
}

/// White glyph on a rounded colored square (iOS Settings icon).
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, required this.color, this.size = 30});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * 0.24)),
    child: Icon(icon, color: Colors.white, size: size * 0.62),
  );
}

/// Scaffold with an iOS large title that collapses into a blurred bar.
class LargeTitlePage extends StatelessWidget {
  const LargeTitlePage({
    super.key,
    required this.title,
    required this.slivers,
    this.trailing,
    this.leading,
    this.floatingActionButton,
    this.onRefresh,
    this.bottomPadding = 32,
  });

  final String title;
  final List<Widget> slivers;
  final Widget? trailing;
  final Widget? leading;
  final Widget? floatingActionButton;
  final Future<void> Function()? onRefresh;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.groupedBg,
      floatingActionButton: floatingActionButton,
      body: CustomScrollView(
        slivers: [
          CupertinoSliverNavigationBar(
            largeTitle: Text(title),
            leading: leading,
            trailing: trailing,
            transitionBetweenRoutes: false,
            // Opaque where blur is not used (cheaper to draw while scrolling).
            backgroundColor: kUseBlur ? p.groupedBg.withValues(alpha: 0.82) : p.groupedBg,
            border: Border(bottom: BorderSide(color: p.separator, width: 0)),
            stretch: true,
          ),
          if (onRefresh != null) CupertinoSliverRefreshControl(onRefresh: onRefresh),
          ...slivers,
          SliverPadding(padding: EdgeInsets.only(bottom: bottomPadding + MediaQuery.paddingOf(context).bottom)),
        ],
      ),
    );
  }
}

/// Horizontal padding used by every page.
const kPagePadding = EdgeInsets.symmetric(horizontal: 16);

/// Wraps box widgets as one padded sliver list.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 0)});
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: padding,
    sliver: SliverList.list(children: children),
  );
}

/// A small round nav-bar button (e.g. "+" or "…").
class NavIconButton extends StatelessWidget {
  const NavIconButton({super.key, required this.icon, required this.onTap, this.tooltip, this.filled = false});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final btn = Pressable(
      onTap: onTap,
      scale: 0.88,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(color: filled ? p.accent : p.fill, shape: BoxShape.circle),
        child: Icon(icon, size: 20, color: filled ? Colors.white : p.accent),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// iOS sliding segmented control.
class Segmented<T extends Object> extends StatelessWidget {
  const Segmented({super.key, required this.value, required this.items, required this.onChanged});
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return CupertinoSlidingSegmentedControl<T>(
      groupValue: value,
      backgroundColor: p.fill,
      thumbColor: Theme.of(context).brightness == Brightness.light ? Colors.white : p.cardRaised,
      padding: const EdgeInsets.all(2),
      onValueChanged: (v) {
        if (v == null) return;
        HapticFeedback.selectionClick();
        onChanged(v);
      },
      children: {
        for (final e in items.entries)
          e.key: Padding(
            key: ValueKey('seg_${e.key}'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Text(e.value, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600), maxLines: 1),
          ),
      },
    );
  }
}

/// One choice in an action sheet.
class SheetAction {
  const SheetAction(this.label, this.onTap, {this.destructive = false, this.icon, this.key});
  final String label;
  final VoidCallback onTap;
  final bool destructive;
  final IconData? icon;
  final Key? key;
}

/// iOS action sheet sliding up from the bottom.
Future<void> showActionSheet(
  BuildContext context, {
  String? title,
  String? message,
  required List<SheetAction> actions,
}) {
  HapticFeedback.mediumImpact();
  final t = Theme.of(context).textTheme;
  final p = context.palette;
  return showCupertinoModalPopup<void>(
    context: context,
    builder: (ctx) => CupertinoActionSheet(
      title: title == null
          ? null
          : Text(
              title,
              style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600, color: p.secondaryLabel),
            ),
      message: message == null ? null : Text(message, style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
      actions: [
        for (final a in actions)
          CupertinoActionSheetAction(
            key: a.key,
            isDestructiveAction: a.destructive,
            onPressed: () {
              Navigator.pop(ctx);
              a.onTap();
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (a.icon != null) ...[
                  Icon(a.icon, size: 20, color: a.destructive ? AppColors.expense : p.accent),
                  const SizedBox(width: 8),
                ],
                Text(
                  a.label,
                  style: t.bodyLarge?.copyWith(fontSize: 19, color: a.destructive ? AppColors.expense : p.accent),
                ),
              ],
            ),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        isDefaultAction: true,
        onPressed: () => Navigator.pop(ctx),
        child: Text(
          context.l10n.cancel,
          style: t.bodyLarge?.copyWith(fontSize: 19, fontWeight: FontWeight.w600, color: p.accent),
        ),
      ),
    ),
  );
}

/// iOS alert asking to confirm a destructive action.
Future<bool> confirmAlert(
  BuildContext context, {
  required String message,
  String? title,
  String? confirmLabel,
  bool destructive = true,
}) async {
  HapticFeedback.mediumImpact();
  final l10n = context.l10n;
  final t = Theme.of(context).textTheme;
  final ok = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => CupertinoAlertDialog(
      title: title == null ? null : Text(title, style: t.titleMedium),
      content: Text(message, style: t.bodyMedium),
      actions: [
        CupertinoDialogAction(
          key: const Key('alertCancel'),
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l10n.cancel, style: t.bodyLarge?.copyWith(color: ctx.palette.accent)),
        ),
        CupertinoDialogAction(
          key: const Key('alertConfirm'),
          isDestructiveAction: destructive,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            confirmLabel ?? l10n.delete,
            style: t.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: destructive ? AppColors.expense : ctx.palette.accent,
            ),
          ),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Frosted-glass background (used by the tab bar).
class Frosted extends StatelessWidget {
  const Frosted({super.key, required this.child, required this.color});
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (!kUseBlur) return ColoredBox(color: color.withValues(alpha: 1), child: child);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: ColoredBox(color: color, child: child),
      ),
    );
  }
}

/// A list row with iOS swipe actions (edit / delete), tap and long-press.
/// Put several inside an [InsetSection].
class SwipeRow extends StatelessWidget {
  const SwipeRow({
    super.key,
    required this.id,
    required this.child,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onLongPress,
  });

  final String id;
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final actions = <Widget>[
      if (onEdit != null)
        SlidableAction(
          key: Key('edit_$id'),
          onPressed: (_) => onEdit!(),
          backgroundColor: const Color(0xFF8E8E93),
          foregroundColor: Colors.white,
          icon: Icons.edit_outlined,
          label: l10n.edit,
        ),
      if (onDelete != null)
        SlidableAction(
          key: Key('delete_$id'),
          onPressed: (_) {
            HapticFeedback.mediumImpact();
            onDelete!();
          },
          backgroundColor: AppColors.expense,
          foregroundColor: Colors.white,
          icon: Icons.delete_outline,
          label: l10n.delete,
        ),
    ];
    return Slidable(
      key: ValueKey(id),
      endActionPane: actions.isEmpty
          ? null
          : ActionPane(
              motion: const BehindMotion(),
              extentRatio: 0.25 * actions.length,
              dismissible: onDelete == null ? null : DismissiblePane(onDismissed: onDelete!),
              children: actions,
            ),
      child: Builder(
        builder: (context) => RowSurface(onTap: onTap, onLongPress: onLongPress, child: child),
      ),
    );
  }
}

/// Card-colored row that highlights while pressed; a tap on a row whose
/// swipe actions are open just closes them (like Mail).
class RowSurface extends StatefulWidget {
  const RowSurface({super.key, required this.child, this.onTap, this.onLongPress});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  State<RowSurface> createState() => _RowSurfaceState();
}

class _RowSurfaceState extends State<RowSurface> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: () {
        final slidable = Slidable.of(context);
        if (slidable != null && slidable.ratio != 0) {
          slidable.close();
          return;
        }
        if (widget.onTap == null) return;
        HapticFeedback.selectionClick();
        widget.onTap!();
      },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _set(false);
              HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedContainer(
        duration: Duration(milliseconds: _down ? 0 : 250),
        color: _down ? Color.alphaBlend(p.fill, p.card) : p.card,
        child: widget.child,
      ),
    );
  }
}

/// Standard content of a list row: leading avatar, title/subtitle, trailing.
class RowContent extends StatelessWidget {
  const RowContent({super.key, required this.leading, required this.title, this.subtitle, this.trailing});
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 16, 10),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(color: p.secondaryLabel),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

/// Trailing money text in a row.
class MoneyText extends StatelessWidget {
  const MoneyText(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.bodyLarge
        ?.copyWith(fontWeight: FontWeight.w600, color: color, fontFeatures: const [FontFeature.tabularFigures()]),
  );
}

/// Floating pill button (primary action of a screen).
class FloatingPill extends StatelessWidget {
  const FloatingPill({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          color: p.accent,
          borderRadius: BorderRadius.circular(27),
          boxShadow: [BoxShadow(color: p.accent.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}
