import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/l10n_ext.dart';
import '../../core/widgets/ios.dart';
import '../settings/data/settings_repository.dart';
import 'lock_service.dart';

/// Covers the app with a blurred lock screen until the user authenticates,
/// on launch and whenever the app returns from the background.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> with WidgetsBindingObserver {
  late bool _locked = ref.read(settingsProvider).lockEnabled;
  bool _prompting = false;
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_locked) WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!ref.read(settingsProvider).lockEnabled || _prompting) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _backgroundedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed && _backgroundedAt != null) {
      // A short trip away (e.g. the share sheet) does not lock.
      final away = DateTime.now().difference(_backgroundedAt!);
      _backgroundedAt = null;
      if (away > const Duration(seconds: 30)) {
        setState(() => _locked = true);
        _unlock();
      }
    }
  }

  Future<void> _unlock() async {
    if (_prompting) return;
    _prompting = true;
    final ok = await ref.read(lockServiceProvider).authenticate(context.l10n.unlockReason);
    _prompting = false;
    if (ok && mounted) setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_locked)
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: ColoredBox(
                color: context.palette.groupedBg.withValues(alpha: 0.75),
                child: SafeArea(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconBadge(CupertinoIcons.lock_fill, color: context.palette.accent, size: 72),
                        const SizedBox(height: 18),
                        Text(context.l10n.lockedTitle, style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          key: const Key('unlockButton'),
                          onPressed: _unlock,
                          icon: const Icon(Icons.fingerprint),
                          label: Text(context.l10n.unlock),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
