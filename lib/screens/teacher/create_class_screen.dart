import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../state/class_list_state.dart';

/// Creates a class. On success the class list stream updates by itself, so the
/// only job here is to close the screen.
class CreateClassScreen extends StatefulWidget {
  const CreateClassScreen({super.key});

  @override
  State<CreateClassScreen> createState() => _CreateClassScreenState();
}

class _CreateClassScreenState extends State<CreateClassScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _section = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _section.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    final ClassListState classes = context.read<ClassListState>();
    final bool ok = await classes.createClass(
      name: _name.text,
      section: _section.text,
    );
    if (!mounted) {
      return;
    }
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    if (ok) {
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text('${_name.text.trim()} added.')),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(classes.error ?? 'Could not save the class.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ClassListState classes = context.watch<ClassListState>();
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('New class')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: Gaps.page,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Class name',
                    hintText: 'e.g. Mobile Development',
                    prefixIcon: Icon(Icons.menu_book_outlined),
                  ),
                  validator: Validators.className,
                ),
                Gaps.h16,
                TextFormField(
                  controller: _section,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Section',
                    hintText: 'e.g. BSIT 3-A',
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                  validator: (String? value) =>
                      Validators.required(value, field: 'Section'),
                  onFieldSubmitted: (_) => _save(),
                ),
                Gaps.h16,
                Text(
                  'Students do not join a class in advance: each attendance '
                  'record is tied to the session they scanned.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Gaps.h32,
                FilledButton(
                  onPressed: classes.creating ? null : _save,
                  child: classes.creating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save class'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
