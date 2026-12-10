import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/digits.dart';
import '../../../core/widgets/emoji.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/amount_input.dart' show WarnText;
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../data/investment_repository.dart';
import 'investment_ui.dart';

/// Add or edit an investment type (name, emoji, color, unit).
/// Returns the id of the type (add mode) or null.
Future<String?> showInvestmentTypeEditor(BuildContext context, {InvestmentTypeRow? type}) =>
    showAppSheet<String>(context, InvestmentTypeEditor(type: type));

class InvestmentTypeEditor extends ConsumerStatefulWidget {
  const InvestmentTypeEditor({super.key, this.type});
  final InvestmentTypeRow? type;

  @override
  ConsumerState<InvestmentTypeEditor> createState() => _InvestmentTypeEditorState();
}

class _InvestmentTypeEditorState extends ConsumerState<InvestmentTypeEditor> {
  final _name = TextEditingController();
  final _emoji = TextEditingController();
  final _unit = TextEditingController();
  late int _color;
  String? _nameError;
  final _saveKey = GlobalKey();
  int _shake = 0;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final t = widget.type;
    _name.text = t == null ? '' : investmentTypeName(t, context.l10n);
    _emoji.text = t?.emoji ?? '💼';
    _unit.text = t?.unit ?? '';
    _color = t?.color ?? investmentColors[DateTime.now().millisecond % investmentColors.length];
  }

  @override
  void dispose() {
    _name.dispose();
    _emoji.dispose();
    _unit.dispose();
    super.dispose();
  }

  String get _emojiValue {
    final t = _emoji.text.trim();
    return t.isEmpty ? '💼' : t.characters.take(2).toString();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    if (_name.text.trim().isEmpty) {
      setState(() {
        _nameError = l10n.required;
        _shake++;
      });
      return;
    }
    final repo = ref.read(investmentRepositoryProvider);
    final t = widget.type;
    String id;
    if (t == null) {
      id = await repo.addType(name: _name.text, emoji: _emojiValue, color: _color, unit: _unit.text);
    } else {
      await repo.updateType(
        t,
        name: _name.text,
        emoji: _emojiValue,
        color: _color,
        unit: _unit.text,
        displayedName: investmentTypeName(t, l10n),
      );
      id = t.id;
    }
    if (!mounted) return;
    celebrate(_saveKey, _emojiValue);
    Navigator.pop(context, id);
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final ok = await confirmAlert(context, message: l10n.deleteInvestmentTypeConfirm, confirmLabel: l10n.delete);
    if (!ok || !mounted) return;
    await ref.read(investmentRepositoryProvider).deleteType(widget.type!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return AppSheet(
      title: widget.type == null ? l10n.addInvestmentType : l10n.editInvestmentType,
      shake: _shake,
      footerKey: _saveKey,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            key: const Key('saveInvestmentType'),
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(l10n.save),
          ),
          if (widget.type != null)
            TextButton(
              onPressed: _delete,
              style: TextButton.styleFrom(foregroundColor: AppColors.expense, minimumSize: const Size.fromHeight(48)),
              child: Text(l10n.delete),
            ),
        ],
      ),
      children: [
        Row(
          children: [
            ValueListenableBuilder(
              valueListenable: _emoji,
              builder: (_, _, _) => AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Color(_color).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: AppEmoji(_emojiValue, size: 32),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                inputFormatters: const [EnglishDigitsFormatter()],
                scrollPadding: kFieldScrollPadding,
                key: const Key('investmentTypeName'),
                controller: _name,
                autofocus: widget.type == null,
                maxLength: 30,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.typeName,
                  error: _nameError == null ? null : WarnText(_nameError!),
                  counterText: '',
                ),
                onChanged: (_) => setState(() => _nameError = null),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 70,
              child: TextField(
                inputFormatters: const [EnglishDigitsFormatter()],
                scrollPadding: kFieldScrollPadding,
                key: const Key('investmentTypeEmoji'),
                controller: _emoji,
                textInputAction: TextInputAction.next,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22),
                decoration: InputDecoration(labelText: l10n.emoji),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          inputFormatters: const [EnglishDigitsFormatter()],
          scrollPadding: kFieldScrollPadding,
          controller: _unit,
          maxLength: 15,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: l10n.unitOptional,
            counterText: '',
            prefixIcon: Icon(CupertinoIcons.cube_box, size: 20, color: p.secondaryLabel),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.emojiHint, style: t.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final e in investmentEmojis)
              Pressable(
                haptic: false,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _emoji.text = e);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: _emoji.text == e ? Color(_color).withValues(alpha: 0.22) : p.fill,
                  ),
                  child: AppEmoji(e, size: 26),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(l10n.color, style: t.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final col in investmentColors)
              GestureDetector(
                onTap: () => setState(() => _color = col),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Color(col),
                    shape: BoxShape.circle,
                    border: Border.all(width: _color == col ? 3 : 0, color: p.label),
                  ),
                  child: _color == col ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
