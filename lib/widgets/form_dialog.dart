import 'package:flutter/material.dart';

class FormItem {
  const FormItem(this.label, {this.initial = '', this.number = false});
  final String label;
  final String initial;
  final bool number;
}

/// A small dialog of text fields. Returns the trimmed values in field order,
/// or null when cancelled. It owns and disposes its controllers.
Future<List<String>?> showForm(
        BuildContext context, String title, List<FormItem> fields,
        {String action = 'Save'}) =>
    showDialog<List<String>>(
        context: context,
        builder: (_) =>
            _FormDialog(title: title, fields: fields, action: action));

class _FormDialog extends StatefulWidget {
  const _FormDialog(
      {required this.title, required this.fields, required this.action});
  final String title;
  final List<FormItem> fields;
  final String action;
  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  late final _controllers = [
    for (final field in widget.fields)
      TextEditingController(text: field.initial)
  ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() =>
      Navigator.pop(context, [for (final c in _controllers) c.text.trim()]);

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: Text(widget.title),
          content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < widget.fields.length; i++)
              Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                      controller: _controllers[i],
                      autofocus: i == 0,
                      keyboardType: widget.fields[i].number
                          ? const TextInputType.numberWithOptions(
                              decimal: true, signed: true)
                          : null,
                      textInputAction: i == widget.fields.length - 1
                          ? TextInputAction.done
                          : TextInputAction.next,
                      onSubmitted: i == widget.fields.length - 1
                          ? (_) => _submit()
                          : null,
                      decoration:
                          InputDecoration(labelText: widget.fields[i].label))),
          ])),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(onPressed: _submit, child: Text(widget.action)),
          ]);
}

void showMessage(BuildContext context, Object message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:
          Text(message is FormatException ? message.message : '$message')));
}
