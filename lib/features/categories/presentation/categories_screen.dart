import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../data/category_repository.dart';
import 'category_editor_sheet.dart';
import 'category_ui.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final cats = ref.watch(categoriesProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.categories)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showCategoryEditor(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.addCategory),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: cats.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final c = cats[i];
          return Card(
            child: ListTile(
              leading: EmojiAvatar(emoji: c.emoji, color: c.colorValue),
              title: Text(categoryName(c, l10n), style: const TextStyle(fontWeight: FontWeight.w600)),
              onTap: () => showCategoryEditor(context, category: c),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await confirmDialog(context, message: l10n.deleteCategoryConfirm)) {
                    await ref.read(categoryRepositoryProvider).delete(c.id);
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
