import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';

/// Opens [child] (normally an [AppSheet]) as a bottom sheet that always sits
/// on top of the keyboard: the sheet is lifted by exactly the keyboard's
/// height, so nothing inside it can end up behind the keyboard.
Future<T?> showAppSheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  // Not animated: the focused field scrolls into view right after the inset
  // changes, so the sheet must already have its final size by then.
  builder: (ctx) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
    child: child,
  ),
);

/// The layout of every add/edit sheet:
///
///   title row
///   scrollable form (fields scroll into view above the keyboard)
///   save button, pinned at the bottom (it rides on the keyboard, never
///   behind it)
///
/// The whole form shakes when [shake] changes (bump it on a failed save).
class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    this.title,
    this.leading,
    this.trailing,
    required this.children,
    this.footer,
    this.footerKey,
    this.shake,
  });

  final String? title;
  final Widget? leading;
  final Widget? trailing;
  final List<Widget> children;

  /// The save button (and anything right under it).
  final Widget? footer;

  /// Lets callers find the save button (emojis fly out of it on save).
  final GlobalKey? footerKey;
  final Object? shake;

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null || trailing != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 10)],
                Expanded(
                  child: title == null
                      ? const SizedBox.shrink()
                      : Text(title!, style: Theme.of(context).textTheme.headlineSmall),
                ),
                ?trailing,
              ],
            ),
          ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: ShakeOnChange(
              trigger: shake,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
            ),
          ),
        ),
        if (footer != null)
          Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, keyboardOpen ? 8 : 12 + safeBottom),
            child: KeyedSubtree(
              key: footerKey,
              child: PressScale(child: footer!),
            ),
          ),
      ],
    );
  }
}
