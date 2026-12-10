import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// Calls [onChange] with how many logical pixels at the bottom of the page the
/// browser's keyboard covers (0 when it is closed).
VoidCallback? listenKeyboardCover(void Function(double covered) onChange) {
  final vv = web.window.visualViewport;
  if (vv == null) return null;
  void update() {
    // The layout height: Safari on iPhone keeps it when the keyboard opens and
    // only shrinks the visual viewport, so the difference is the keyboard.
    final layout = web.document.documentElement?.clientHeight ?? web.window.innerHeight;
    final covered = layout - (vv.height + vv.offsetTop);
    // Safari may scroll the whole page up to show the field; Flutter already
    // lifts its own content, so put the page back.
    if (vv.offsetTop > 0 || web.window.scrollY > 0) web.window.scrollTo(0.toJS, 0);
    onChange(covered < 0 ? 0 : covered.toDouble());
  }

  final listener = ((web.Event _) => update()).toJS;
  vv.addEventListener('resize', listener);
  vv.addEventListener('scroll', listener);
  update();
  return () {
    vv.removeEventListener('resize', listener);
    vv.removeEventListener('scroll', listener);
  };
}
