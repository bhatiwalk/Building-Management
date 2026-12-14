import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_theme.dart';

/// One dropdown choice in an admin form.
class AdminOption {
  const AdminOption(this.value, this.label);

  final String value;
  final String label;

  factory AdminOption.ofString(String value) => AdminOption(value, value);
}

enum AdminFieldType { text, number, multiline, password, select, date, checkbox }

/// One field of an admin create/edit form. Mirrors the panel form fields.
class AdminField {
  const AdminField({
    required this.key,
    required this.label,
    this.type = AdminFieldType.text,
    this.required = false,
    this.options = const <AdminOption>[],
    this.hint,
    this.placeholder,
  });

  final String key;
  final String label;
  final AdminFieldType type;
  final bool required;
  final List<AdminOption> options;
  final String? hint;
  final String? placeholder;
}

/// Opens the shared create/edit form as a bottom sheet.
/// Returns true when the form was saved.
Future<bool?> showAdminForm(
  BuildContext context, {
  required String title,
  required List<AdminField> fields,
  Map<String, dynamic>? initial,
  required String submitLabel,
  required Future<void> Function(Map<String, dynamic> body) onSubmit,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _AdminFormSheet(
      title: title,
      fields: fields,
      initial: initial ?? const <String, dynamic>{},
      submitLabel: submitLabel,
      onSubmit: onSubmit,
    ),
  );
}

class _AdminFormSheet extends StatefulWidget {
  const _AdminFormSheet({
    required this.title,
    required this.fields,
    required this.initial,
    required this.submitLabel,
    required this.onSubmit,
  });

  final String title;
  final List<AdminField> fields;
  final Map<String, dynamic> initial;
  final String submitLabel;
  final Future<void> Function(Map<String, dynamic> body) onSubmit;

  @override
  State<_AdminFormSheet> createState() => _AdminFormSheetState();
}

class _AdminFormSheetState extends State<_AdminFormSheet> {
  final Map<String, TextEditingController> _controllers = <String, TextEditingController>{};
  final Map<String, String?> _selects = <String, String?>{};
  final Map<String, bool> _checks = <String, bool>{};
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final field in widget.fields) {
      final value = widget.initial[field.key];
      if (field.type == AdminFieldType.select) {
        _selects[field.key] = value == null ? null : '$value';
      } else if (field.type == AdminFieldType.checkbox) {
        _checks[field.key] = value == true;
      } else {
        _controllers[field.key] = TextEditingController(
          text: value == null ? '' : '$value',
        );
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _textOf(AdminField field) =>
      field.type == AdminFieldType.select
          ? (_selects[field.key] ?? '')
          : (_controllers[field.key]?.text.trim() ?? '');

  Future<void> _pickDate(AdminField field) async {
    final current = _controllers[field.key]?.text ?? '';
    final parsed = DateTime.tryParse(current);
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    final text =
        '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    setState(() => _controllers[field.key]?.text = text);
  }

  Future<void> _submit() async {
    for (final field in widget.fields) {
      if (field.required && field.type != AdminFieldType.checkbox && _textOf(field).isEmpty) {
        setState(() => _error = 'Please fill: ${field.label}');
        return;
      }
    }

    final body = <String, dynamic>{};
    for (final field in widget.fields) {
      switch (field.type) {
        case AdminFieldType.checkbox:
          body[field.key] = _checks[field.key] ?? false;
        case AdminFieldType.number:
          final text = _textOf(field);
          if (text.isEmpty) {
            body[field.key] = null;
          } else {
            body[field.key] = int.tryParse(text) ?? double.tryParse(text)?.round();
          }
        case AdminFieldType.select:
          body[field.key] = _selects[field.key];
        default:
          final text = _textOf(field);
          body[field.key] = text.isEmpty ? null : text;
      }
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(body);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not save. Try again.';
        });
      }
    }
  }

  Widget _fieldWidget(AdminField field) {
    switch (field.type) {
      case AdminFieldType.checkbox:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(field.label),
          value: _checks[field.key] ?? false,
          onChanged: (value) => setState(() => _checks[field.key] = value),
        );
      case AdminFieldType.select:
        return DropdownButtonFormField<String>(
          initialValue: _selects[field.key],
          decoration: InputDecoration(
            labelText: field.label,
            hintText: field.hint,
          ),
          items: field.options
              .map((option) => DropdownMenuItem<String>(value: option.value, child: Text(option.label)))
              .toList(),
          onChanged: (value) => setState(() => _selects[field.key] = value),
        );
      case AdminFieldType.date:
        return TextField(
          controller: _controllers[field.key],
          readOnly: true,
          onTap: () => _pickDate(field),
          decoration: InputDecoration(
            labelText: field.label,
            hintText: field.hint ?? 'YYYY-MM-DD',
            suffixIcon: const Icon(Icons.calendar_month_rounded, size: 18),
          ),
        );
      case AdminFieldType.multiline:
        return TextField(
          controller: _controllers[field.key],
          minLines: 3,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: field.label,
            hintText: field.hint ?? field.placeholder,
            alignLabelWithHint: true,
          ),
        );
      case AdminFieldType.number:
        return TextField(
          controller: _controllers[field.key],
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: field.label,
            hintText: field.hint ?? field.placeholder,
          ),
        );
      case AdminFieldType.password:
        return TextField(
          controller: _controllers[field.key],
          obscureText: true,
          decoration: InputDecoration(
            labelText: field.label,
            hintText: field.hint ?? field.placeholder,
          ),
        );
      case AdminFieldType.text:
        return TextField(
          controller: _controllers[field.key],
          decoration: InputDecoration(
            labelText: field.label,
            hintText: field.hint ?? field.placeholder,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 18,
        right: 18,
        top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close_rounded),
                onPressed: _busy ? null : () => Navigator.of(context).pop(false),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final field in widget.fields) ...<Widget>[
                    _fieldWidget(field),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
          if (_error != null) ...<Widget>[
            Text(_error!, style: const TextStyle(fontSize: 12.5, color: AppColors.roseInk)),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(widget.submitLabel),
            ),
          ),
        ],
      ),
    );
  }
}
