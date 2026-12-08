import 'package:material_ui/material_ui.dart';

import '../core/utils/l10n_ext.dart';

/// Shows the brand splash (gradient, logo, name) over the app on launch,
/// then fades it away. The app underneath builds meanwhile, so the splash
/// costs no extra startup time.
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700));
  late bool _show = widget.enabled;

  @override
  void initState() {
    super.initState();
    if (_show) {
      // Start once the first frame is on screen, so slow first frames
      // (cold start) don't eat the animation.
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        if (!mounted) return;
        await _c.forward();
        if (mounted) setState(() => _show = false);
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_show)
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value;
              // 0–0.45: logo pops in; 0.25–0.6: text rises; 0.78–1: fade out.
              final pop = Curves.easeOutBack.transform((t / 0.45).clamp(0.0, 1.0));
              final text = Curves.easeOutCubic.transform(((t - 0.25) / 0.35).clamp(0.0, 1.0));
              final out = Curves.easeIn.transform(((t - 0.78) / 0.22).clamp(0.0, 1.0));
              return IgnorePointer(
                ignoring: out > 0.5,
                child: Opacity(
                  opacity: 1 - out,
                  child: Transform.scale(
                    scale: 1 + out * 0.08,
                    child: _SplashBody(pop: pop, text: text),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _SplashBody extends StatelessWidget {
  const _SplashBody({required this.pop, required this.text});
  final double pop;
  final double text;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tt = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4F46E5), Color(0xFF6D28D9)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.scale(
              scale: 0.6 + 0.4 * pop,
              child: Opacity(
                opacity: pop.clamp(0.0, 1.0),
                child: Image.asset(
                  'assets/brand/logo_fg.png',
                  width: 150,
                  height: 171,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Opacity(
              opacity: text,
              child: Transform.translate(
                offset: Offset(0, 16 * (1 - text)),
                child: Column(
                  children: [
                    Text(
                      l10n.appTitle,
                      style: tt.displayMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700, height: 1.2),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.splashTagline,
                      style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.78), letterSpacing: 0.2),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
