import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/spec.dart';
import '../data/lookup.dart';
import '../data/store.dart';
import 'paywall.dart';

class RecordEditorPage extends StatefulWidget {
  const RecordEditorPage({super.key, this.record});
  final Map<String, dynamic>? record;

  @override
  State<RecordEditorPage> createState() => _RecordEditorPageState();
}

class _RecordEditorPageState extends State<RecordEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _text = {};
  final Map<String, dynamic> _values = {};
  bool _saving = false;
  final _identifier = TextEditingController();
  bool _looking = false;

  bool get _isNew => widget.record == null;

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    final spec = AppScope.of(context).spec;
    for (final field in spec.fields) {
      final initial = record?[field.id];
      if (field.isNumber) {
        _text[field.id] = TextEditingController(
          text: initial == null ? '' : '$initial',
        );
      } else if (field.type == 'text' || field.type == 'note') {
        _text[field.id] = TextEditingController(text: initial == null ? '' : '$initial');
      } else if (field.isDate) {
        _values[field.id] = initial;
      } else if (field.isChoice) {
        _values[field.id] = initial ??
            (field.options.isNotEmpty ? field.options.first.id : null);
      } else if (field.isBool) {
        _values[field.id] = initial == true;
      } else if (field.isPhoto) {
        _values[field.id] = initial;
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _text.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(FieldSpec field) async {
    final now = DateTime.now();
    final initial = parseDate(_values[field.id]) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) setState(() => _values[field.id] = isoDate(picked));
  }

  Future<void> _pickPhoto(FieldSpec field) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600);
    if (file != null) setState(() => _values[field.id] = file.path);
  }

  Future<void> _lookup() async {
    final c = AppScope.of(context);
    setState(() => _looking = true);
    final result = await lookupIdentifier(_identifier.text);
    if (!mounted) return;
    setState(() {
      _looking = false;
      for (final entry in result.fields.entries) {
        final field = c.spec.field(entry.key);
        if (field == null) continue;
        final value = entry.value;
        if (_text.containsKey(entry.key)) {
          _text[entry.key]!.text = value == null ? '' : '$value';
        } else {
          _values[entry.key] = value;
        }
      }
    });
    final missing = result.missing.isEmpty
        ? ''
        : ' ${c.arabic ? 'لم يُعطَ:' : 'Not supplied:'} ${result.missing.join(', ')}.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${result.message}$missing')),
    );
  }

  Future<void> _save() async {
    final c = AppScope.of(context);
    final s = c.strings;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_isNew && c.atFreeLimit) {
      await showPaywall(context);
      return;
    }
    setState(() => _saving = true);
    final record = <String, dynamic>{
      ...?widget.record,
      'id': widget.record?['id'] ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      'createdAt': widget.record?['createdAt'] ??
          DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    };
    for (final field in c.spec.fields) {
      if (field.isNumber) {
        final raw = _text[field.id]?.text.trim() ?? '';
        record[field.id] = raw.isEmpty ? null : num.tryParse(raw);
      } else if (field.type == 'text' || field.type == 'note') {
        record[field.id] = _text[field.id]?.text.trim() ?? '';
      } else {
        record[field.id] = _values[field.id];
      }
    }
    await c.saveRecord(record);
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.t('saved'))),
    );
  }

  Future<void> _delete() async {
    final c = AppScope.of(context);
    final s = c.strings;
    final id = widget.record?['id'];
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('deleteTitle')),
        content: Text(s.t('deleteBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await c.deleteRecord('$id');
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew
            ? '${s.t('addRecord')} · ${c.spec.record.one(arabic)}'
            : s.t('editRecord')),
        actions: [
          if (!_isNew)
            IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
              tooltip: s.t('delete'),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            // A DOI or an ISBN fills the form before the user types anything.
            // Whatever the lookup cannot supply is named, so a half-filled form
            // never looks complete.
            if (c.spec.lookup == 'citation' && _isNew) ...[
              Card(
                elevation: 0,
                color: p.ink.withValues(alpha: 0.04),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        arabic ? 'املأ من DOI أو ISBN' : 'Fill from a DOI or an ISBN',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _identifier,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: '10.1037/0003-066X.59.1.29  ·  9780140328721',
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FilledButton.tonalIcon(
                          onPressed: _looking ? null : _lookup,
                          icon: _looking
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.travel_explore, size: 18),
                          label: Text(arabic ? 'ابحث واملأ' : 'Look up and fill'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            for (final field in c.spec.fields) ...[
              _buildField(context, c, field),
              const SizedBox(height: 14),
            ],
            const SizedBox(height: 6),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(s.t('save')),
            ),
            if (!_isNew) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(s.t('cancel')),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              s.t('storedOnPhone'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(BuildContext context, AppController c, FieldSpec field) {
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final label = field.label(c.arabic);

    if (field.isBool) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label, style: theme.textTheme.titleMedium),
        value: _values[field.id] == true,
        onChanged: (value) => setState(() => _values[field.id] = value),
      );
    }

    if (field.isDate) {
      final date = parseDate(_values[field.id]);
      return InkWell(
        onTap: () => _pickDate(field),
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
          ),
          child: Text(
            date == null ? c.strings.t('pickDate') : formatDate(date, c.arabic),
            style: theme.textTheme.bodyLarge,
          ),
        ),
      );
    }

    if (field.isChoice) {
      return DropdownButtonFormField<String>(
        initialValue: _values[field.id] as String?,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final option in field.options)
            DropdownMenuItem(
              value: option.id,
              child: Text(option.label(c.arabic)),
            ),
        ],
        onChanged: (value) => setState(() => _values[field.id] = value),
      );
    }

    if (field.isPhoto) {
      final path = _values[field.id];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (path is String && path.isNotEmpty && File(path).existsSync())
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(File(path), height: 160, fit: BoxFit.cover),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => _pickPhoto(field),
                icon: const Icon(Icons.photo_outlined, size: 20),
                label: Text(c.strings.t('choosePhoto')),
              ),
              if (path is String && path.isNotEmpty) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => setState(() => _values[field.id] = null),
                  child: Text(c.strings.t('removePhoto')),
                ),
              ],
            ],
          ),
        ],
      );
    }

    if (field.type == 'note') {
      return TextFormField(
        controller: _text[field.id],
        maxLines: 4,
        decoration: InputDecoration(
          labelText: label,
          hintText: field.hint(c.arabic),
          alignLabelWithHint: true,
        ),
      );
    }

    return TextFormField(
      controller: _text[field.id],
      keyboardType: field.isNumber ? TextInputType.number : TextInputType.text,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        hintText: field.hint(c.arabic),
        suffixText: field.unit(c.arabic).isEmpty ? null : field.unit(c.arabic),
        prefixText: field.isMoney ? currencySymbols[c.currency] : null,
        filled: true,
        fillColor: p.cardDeep,
      ),
      validator: (value) {
        if (field.required && (value == null || value.trim().isEmpty)) {
          return c.strings.t('requiredField');
        }
        if (field.isNumber && value != null && value.trim().isNotEmpty) {
          if (num.tryParse(value.trim()) == null) {
            return c.strings.t('requiredField');
          }
        }
        return null;
      },
    );
  }
}
