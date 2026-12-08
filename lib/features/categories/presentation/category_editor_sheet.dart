import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/digits.dart';
import '../../../core/widgets/emoji.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../data/category_repository.dart';
import 'category_ui.dart';

/// Add or edit a category: name, emoji and color.
/// Returns the id of the created category (add mode).
Future<String?> showCategoryEditor(BuildContext context, {CategoryRow? category}) =>
    showAppSheet<String>(context, CategoryEditorSheet(category: category));

class CategoryEditorSheet extends ConsumerStatefulWidget {
  const CategoryEditorSheet({super.key, this.category});
  final CategoryRow? category;

  @override
  ConsumerState<CategoryEditorSheet> createState() => _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends ConsumerState<CategoryEditorSheet> {
  final _name = TextEditingController();
  final _emoji = TextEditingController();
  late int _color;
  String? _nameError;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final c = widget.category;
    _name.text = c == null ? '' : categoryName(c, context.l10n);
    _emoji.text = c?.emoji ?? '🛒';
    _color = c?.color ?? categoryColors[DateTime.now().millisecond % categoryColors.length];
  }

  @override
  void dispose() {
    _name.dispose();
    _emoji.dispose();
    super.dispose();
  }

  String get _emojiValue {
    final t = _emoji.text.trim();
    return t.isEmpty ? '📦' : t.characters.take(2).toString();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = l10n.required);
      return;
    }
    final repo = ref.read(categoryRepositoryProvider);
    final c = widget.category;
    String? id;
    if (c == null) {
      id = await repo.add(name: _name.text, emoji: _emojiValue, color: _color);
    } else {
      await repo.update(c, name: _name.text, emoji: _emojiValue, color: _color, displayedName: categoryName(c, l10n));
      id = c.id;
    }
    if (mounted) Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.category == null ? l10n.addCategory : l10n.editCategory,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ValueListenableBuilder(
                valueListenable: _emoji,
                builder: (_, _, _) => EmojiAvatar(emoji: _emojiValue, color: Color(_color), size: 56),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  inputFormatters: const [EnglishDigitsFormatter()],
                  scrollPadding: kFieldScrollPadding,
                  key: const Key('categoryNameField'),
                  controller: _name,
                  autofocus: widget.category == null,
                  maxLength: 40,
                  decoration: InputDecoration(labelText: l10n.categoryName, errorText: _nameError, counterText: ''),
                  onChanged: (_) => setState(() => _nameError = null),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 72,
                child: TextField(
                  inputFormatters: const [EnglishDigitsFormatter()],
                  scrollPadding: kFieldScrollPadding,
                  key: const Key('emojiField'),
                  controller: _emoji,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22),
                  decoration: InputDecoration(labelText: l10n.emoji),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(l10n.emojiHint, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final e in suggestedEmojis)
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _emoji.text = e),
                  child: Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: _emoji.text == e ? Color(_color).withValues(alpha: 0.2) : null,
                    ),
                    child: AppEmoji(e, size: 26),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(l10n.color, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final col in categoryColors)
                GestureDetector(
                  onTap: () => setState(() => _color = col),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Color(col),
                      shape: BoxShape.circle,
                      border: Border.all(width: _color == col ? 3 : 0, color: Theme.of(context).colorScheme.onSurface),
                    ),
                    child: _color == col ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('saveCategory'),
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
