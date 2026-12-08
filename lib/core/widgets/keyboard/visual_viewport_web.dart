import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// Calls [onChange] with how many logical pixels at the bottom of the page the
/// browser's keyboard covers (0 when it is closed).
VoidCallback? listenKeyboardCover(void Function(double covered) onChange) {
  final vv = web.window.visualViewport;
  if (vv == null) return null;
  void update() {
    final covered = web.window.innerHeight - (vv.height + vv.offsetTop);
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
