import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/l10n_ext.dart';
import '../core/widgets/ios.dart';
import '../core/motion/motion.dart';
import '../features/debts/presentation/debts_screen.dart';
import '../features/expenses/presentation/home_screen.dart';
import '../features/income/presentation/wallet_screen.dart';
import '../features/reports/presentation/reports_screen.dart';

const kTabBarHeight = 56.0;

/// The four main sections (investments, purchases and settings live inside
/// them) under a frosted iOS-style tab bar.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialIndex = 0});
  final int initialIndex;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  // Each newly shown tab slides in softly.
  late final _enter = AnimationController(vsync: this, duration: Motion.enter, value: 1);

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  late int _index = widget.initialIndex;
  // Tabs are built the first time they are opened, so startup only pays for
  // the first one; afterwards they stay alive to keep their scroll position.
  late final Set<int> _visited = {_index};

  static const _pages = <Widget>[HomeScreen(), WalletScreen(), DebtsScreen(), ReportsScreen()];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = [
      (CupertinoIcons.house, CupertinoIcons.house_fill, l10n.navHome),
      (CupertinoIcons.creditcard, CupertinoIcons.creditcard_fill, l10n.navWallet),
      (CupertinoIcons.person_2, CupertinoIcons.person_2_fill, l10n.navDebts),
      (CupertinoIcons.chart_pie, CupertinoIcons.chart_pie_fill, l10n.navReports),
    ];
    // While typing, the tab bar steps aside so the keyboard has the room.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: true,
      // Pages see the tab bar as part of the bottom safe area, so their
      // content and floating buttons stay above it.
      body: Builder(
        builder: (context) {
          final mq = MediaQuery.of(context);
          final pad = mq.padding.copyWith(bottom: mq.padding.bottom + (typing ? 0 : kTabBarHeight));
          return MediaQuery(
            data: mq.copyWith(
              padding: pad,
              viewPadding: mq.viewPadding.copyWith(bottom: pad.bottom),
            ),
            child: AnimatedBuilder(
              animation: _enter,
              builder: (context, child) {
                // Rises 10px into place while fading in.
                final v = Curves.easeOutCubic.transform(_enter.value);
                return Opacity(
                  opacity: v,
                  child: Transform.translate(offset: Offset(0, Motion.enterOffset * (1 - v)), child: child),
                );
              },
              child: IndexedStack(
                index: _index,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    TickerMode(enabled: i == _index, child: _visited.contains(i) ? _pages[i] : const SizedBox.shrink()),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: typing
          ? null
          : _TabBar(
              index: _index,
              items: items,
              onTap: (i) {
                if (i == _index) return;
                HapticFeedback.selectionClick();
                setState(() {
                  _index = i;
                  _visited.add(i);
                });
                if (!reduceMotion(context)) _enter.forward(from: 0);
              },
            ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.index, required this.items, required this.onTap});
  final int index;
  final List<(IconData, IconData, String)> items;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final light = Theme.of(context).brightness == Brightness.light;
    return Frosted(
      color: light ? const Color(0xE6F9F9F9) : const Color(0xE6161616),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.separator, width: 0.5)),
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: SizedBox(
            height: kTabBarHeight,
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == index,
                      label: items[i].$3,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(i),
                        child: _TabItem(
                          icon: i == index ? items[i].$2 : items[i].$1,
                          label: items[i].$3,
                          selected: i == index,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.icon, required this.label, required this.selected});
  final IconData icon;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.accent : const Color(0xFF8E8E93);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // A small line above the chosen tab, growing out from the middle.
        AnimatedContainer(
          duration: motion(context, const Duration(milliseconds: 320)),
          curve: Curves.easeOutCubic,
          width: selected ? 20 : 0,
          height: 3,
          margin: const EdgeInsets.only(bottom: 5),
          decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(2)),
        ),
        // The chosen tab's icon rises 2px and grows with a springy bounce.
        TweenAnimationBuilder<double>(
          tween: Tween(end: selected ? 1 : 0),
          duration: motion(context, const Duration(milliseconds: 600)),
          curve: Motion.spring,
          builder: (context, v, child) => Transform.translate(
            offset: Offset(0, -2 * v),
            child: Transform.scale(scale: 1 + (Motion.selectedScale - 1) * v, child: child),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: color, fontSize: 10.5, fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
        ),
      ],
    );
  }
}
