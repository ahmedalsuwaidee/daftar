import 'package:material_ui/material_ui.dart';

import '../models/currency.dart';
import '../utils/amount_formatter.dart';
import '../utils/digits.dart';

/// The one number field for money in the whole app.
///
/// * Empty means empty: the grey "0" is only a hint, never real text, so the
///   caret never sits in the middle of a zero.
/// * No leading zeros: typing over "0" replaces it ("5000", never "05000").
/// * Digits read left-to-right and grow from the right, even in Arabic.
/// * Arabic digits become English; a decimal point only for dollars (two
///   places at most); commas are added as you type.
/// * The caret stays at the end (or the same distance from the end after
///   commas move), and jumps to the end when the field is tapped.
class AmountField extends StatefulWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.currency,
    this.fieldKey,
    this.focusNode,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction = TextInputAction.next,
    this.style,
    this.hintStyle,
    this.scrollPadding = kFieldScrollPadding,
  });

  final TextEditingController controller;
  final AppCurrency currency;

  /// Key put on the inner [TextField] (tests and callers look it up).
  final Key? fieldKey;
  final FocusNode? focusNode;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;
  final TextStyle? style;
  final TextStyle? hintStyle;
  final EdgeInsets scrollPadding;

  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> {
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(AmountField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _own)?.removeListener(_onFocus);
      _focus.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _own?.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focus.hasFocus) WidgetsBinding.instance.addPostFrameCallback((_) => _caretToEnd());
  }

  void _caretToEnd() {
    final c = widget.controller;
    final end = c.text.length;
    if (c.selection != TextSelection.collapsed(offset: end)) {
      c.selection = TextSelection.collapsed(offset: end);
    }
  }

  @override
  Widget build(BuildContext context) => TextField(
    key: widget.fieldKey,
    controller: widget.controller,
    focusNode: _focus,
    autofocus: widget.autofocus,
    // Numbers are written left-to-right and fill from the right.
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.right,
    keyboardType: TextInputType.numberWithOptions(decimal: widget.currency.decimals > 0),
    textInputAction: widget.textInputAction,
    inputFormatters: [AmountInputFormatter(decimals: widget.currency.decimals)],
    scrollPadding: widget.scrollPadding,
    onTap: _caretToEnd,
    onChanged: widget.onChanged,
    onSubmitted: widget.onSubmitted,
    style: widget.style,
    decoration: InputDecoration(
      isCollapsed: true,
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      hintText: '0',
      hintTextDirection: TextDirection.ltr,
      hintStyle: widget.hintStyle,
    ),
  );
}
