import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/digits.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/amount_input.dart' show WarnText;
import '../../../core/widgets/common.dart';
import '../data/people_repository.dart';

/// Add (returns the new person) or edit a person.
Future<PersonRow?> showPersonSheet(BuildContext context, {required PersonGroup group, PersonRow? existing}) =>
    showAppSheet<PersonRow>(context, PersonSheet(group: group, existing: existing));

class PersonSheet extends ConsumerStatefulWidget {
  const PersonSheet({super.key, required this.group, this.existing});
  final PersonGroup group;
  final PersonRow? existing;

  @override
  ConsumerState<PersonSheet> createState() => _PersonSheetState();
}

class _PersonSheetState extends ConsumerState<PersonSheet> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _phone = TextEditingController(text: widget.existing?.phone);
  final _phoneFocus = FocusNode();
  final _saveKey = GlobalKey();
  String? _error;
  int _shake = 0;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    if (_name.text.trim().isEmpty) {
      setState(() {
        _error = l10n.required;
        _shake++;
      });
      return;
    }
    final repo = ref.read(peopleRepositoryProvider);
    final e = widget.existing;
    PersonRow? result;
    if (e == null) {
      result = await repo.add(name: _name.text, phone: _phone.text, group: widget.group);
    } else {
      await repo.rename(e.id, name: _name.text, phone: _phone.text);
    }
    if (!mounted) return;
    celebrate(_saveKey, e == null ? '👤' : '✅');
    final messenger = Navigator.of(context).context;
    Navigator.pop(context, result);
    // ignore: use_build_context_synchronously
    showSavedSnack(messenger, e == null ? l10n.personSaved : l10n.changesSaved, '🙂');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppSheet(
      title: widget.existing == null ? l10n.addPerson : l10n.editPerson,
      shake: _shake,
      footerKey: _saveKey,
      footer: FilledButton(
        key: const Key('savePerson'),
        onPressed: _save,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: Text(l10n.save),
      ),
      children: [
        TextField(
          inputFormatters: const [EnglishDigitsFormatter()],
          scrollPadding: kFieldScrollPadding,
          key: const Key('personName'),
          controller: _name,
          autofocus: true,
          maxLength: 60,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _phoneFocus.requestFocus(),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            labelText: l10n.personName,
            error: _error == null ? null : WarnText(_error!),
            counterText: '',
            prefixIcon: const Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('personPhone'),
          inputFormatters: const [EnglishDigitsFormatter()],
          scrollPadding: kFieldScrollPadding,
          controller: _phone,
          focusNode: _phoneFocus,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(labelText: l10n.phoneOptional, prefixIcon: const Icon(Icons.phone_outlined)),
        ),
      ],
    );
  }
}
