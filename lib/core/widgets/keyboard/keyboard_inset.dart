import 'package:flutter/widgets.dart';

import 'visual_viewport_stub.dart' if (dart.library.js_interop) 'visual_viewport_web.dart';

/// Makes sure the app knows how tall the on-screen keyboard is.
///
/// Native Android/iOS already report it as `viewInsets`. Mobile browsers
/// (Safari on iPhone, Chrome on Android) usually overlay the keyboard without
/// resizing the page, so Flutter sees no inset and fields end up hidden behind
/// the keyboard. On the web this reads the browser's visual viewport and
/// reports the covered part as the bottom inset, so sheets rise above it.
class KeyboardInsetScope extends StatefulWidget {
  const KeyboardInsetScope({super.key, required this.child});

  final Widget child;

  @override
  State<KeyboardInsetScope> createState() => _KeyboardInsetScopeState();
}

class _KeyboardInsetScopeState extends State<KeyboardInsetScope> {
  double _covered = 0;
  VoidCallback? _cancel;

  @override
  void initState() {
    super.initState();
    _cancel = listenKeyboardCover((covered) {
      // Small differences are browser chrome (URL bar), not a keyboard.
      final v = covered > 80 ? covered : 0.0;
      if (mounted && (v - _covered).abs() > 1) setState(() => _covered = v);
    });
  }

  @override
  void dispose() {
    _cancel?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_covered == 0) return widget.child;
    final mq = MediaQuery.of(context);
    if (mq.viewInsets.bottom >= _covered) return widget.child;
    return MediaQuery(
      data: mq.copyWith(viewInsets: mq.viewInsets.copyWith(bottom: _covered)),
      child: widget.child,
    );
  }
}
