import 'package:material_ui/material_ui.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/repository.dart';

typedef FormFieldSpec = ({
  String label,
  String initial,
  bool password,
  TextInputType? keyboard,
});

/// Petit formulaire dont tous les champs sont obligatoires. Il se ferme en
/// renvoyant vrai, ou affiche l'erreur [DataException] levée par [onSubmit].
class FormDialog extends StatefulWidget {
  const FormDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.onSubmit,
  });

  final String title;
  final List<FormFieldSpec> fields;
  final Future<void> Function(List<String> values) onSubmit;

  @override
  State<FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<FormDialog> {
  late final _controllers = [
    for (final f in widget.fields) TextEditingController(text: f.initial),
  ];
  String _error = ''; // clé de traduction
  bool _loading = false;

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final values = [
      for (final (i, c) in _controllers.indexed)
        widget.fields[i].password ? c.text : c.text.trim(),
    ];
    if (values.any((v) => v.isEmpty)) {
      setState(() => _error = '_errorEmpty');
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      await widget.onSubmit(values);
      if (mounted) Navigator.pop(context, true);
    } on DataException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.messageKey;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true, // utilisable avec le clavier ouvert
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, f) in widget.fields.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextField(
              controller: _controllers[i],
              obscureText: f.password,
              keyboardType: f.keyboard,
              decoration: InputDecoration(
                labelText: f.label,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              context.tr(_error),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr('_cancel')),
      ),
      FilledButton(
        onPressed: _loading ? null : _submit,
        child: Text(context.tr('_save')),
      ),
    ],
  );
}
