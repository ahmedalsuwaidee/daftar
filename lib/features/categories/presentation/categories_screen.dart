import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../data/category_repository.dart';
import 'category_editor_sheet.dart';
import 'category_ui.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final cats = ref.watch(categoriesProvider).value ?? const [];
    Future<void> delete(String id) async {
      if (await confirmAlert(context, message: l10n.deleteCategoryConfirm)) {
        await ref.read(categoryRepositoryProvider).delete(id);
      }
    }

    return LargeTitlePage(
      title: l10n.categories,
      trailing: NavIconButton(
        key: const Key('addCategoryNav'),
        icon: CupertinoIcons.add,
        filled: true,
        tooltip: l10n.addCategory,
        onTap: () => showCategoryEditor(context),
      ),
      slivers: [
        PageBody(
          children: [
            InsetSection(
              footer: l10n.swipeHint,
              children: [
                for (final c in cats)
                  SwipeRow(
                    id: c.id,
                    onTap: () => showCategoryEditor(context, category: c),
                    onEdit: () => showCategoryEditor(context, category: c),
                    onDelete: () => delete(c.id),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: RowContent(
                              leading: EmojiAvatar(emoji: c.emoji, color: c.colorValue, size: 38),
                              title: categoryName(c, l10n),
                            ),
                          ),
                          const Chevron(),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
