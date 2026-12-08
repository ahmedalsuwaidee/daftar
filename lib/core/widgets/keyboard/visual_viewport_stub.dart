import 'package:flutter/foundation.dart';

/// Native platforms report the keyboard themselves: nothing to listen to.
VoidCallback? listenKeyboardCover(void Function(double covered) onChange) => null;
