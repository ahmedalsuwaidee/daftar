import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/digits.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/l10n_ext.dart';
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
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = context.l10n.required);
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
    if (mounted) Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.existing == null ? l10n.addPerson : l10n.editPerson,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          TextField(
            inputFormatters: const [EnglishDigitsFormatter()],
            scrollPadding: kFieldScrollPadding,
            key: const Key('personName'),
            controller: _name,
            autofocus: true,
            maxLength: 60,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: l10n.personName,
              errorText: _error,
              counterText: '',
              prefixIcon: const Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            inputFormatters: const [EnglishDigitsFormatter()],
            scrollPadding: kFieldScrollPadding,
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: l10n.phoneOptional, prefixIcon: const Icon(Icons.phone_outlined)),
          ),
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('savePerson'),
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
