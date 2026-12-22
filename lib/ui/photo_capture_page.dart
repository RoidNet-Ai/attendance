import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/photos.dart';
import '../data/store.dart';
import '../core/l10n.dart';

/// Photographing a class, one student after another.
///
/// The reviews of the app this replaces say the same thing: taking the pictures
/// is what people praise, because it is done in one pass at the start of a term.
/// A picker that returns to a list after every child turns thirty children into
/// thirty trips through a modal, so this screen advances by itself: shoot, the
/// next name is already up, skip the ones who are away, and a review at the end
/// says who is still missing.
///
/// The image never leaves the phone. It is resized here, written by PhotoStore
/// into the app's documents directory, and drawn from that file - nothing in this
/// page uploads, and the store has no path that could.
class PhotoCapturePage extends StatefulWidget {
  const PhotoCapturePage({
    super.key,
    required this.c,
    required this.photos,
    required this.names,
    this.pick,
  });

  final AppController c;
  final PhotoStore photos;

  /// The roster, in the order the class sits.
  final List<String> names;

  /// Injectable so the flow can be tested without a camera: returns the bytes
  /// of a chosen image, or null when the person backed out.
  final Future<List<int>?> Function(ImageSource source)? pick;

  @override
  State<PhotoCapturePage> createState() => _PhotoCapturePageState();
}

class _PhotoCapturePageState extends State<PhotoCapturePage> {
  int _index = 0;
  bool _busy = false;

  L get _l => widget.c.strings;

  Future<List<int>?> _defaultPick(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 82,
    );
    if (file == null) return null;
    return file.readAsBytes();
  }

  Future<void> _capture(ImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await (widget.pick ?? _defaultPick)(source);
      if (bytes == null) return; // backed out: stay on this student
      await widget.photos.import(widget.names[_index], bytes);
      _advance();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _advance() {
    setState(() {
      if (_index < widget.names.length) _index++;
    });
  }

  bool get _finished => _index >= widget.names.length;

  @override
  Widget build(BuildContext context) {
    final l = _l;
    final c = widget.c;
    return Scaffold(
      appBar: AppBar(
        title: Text(_finished
            ? l.t('photosReviewTitle')
            : l.t('photosProgress', {
                'done': '${_index + 1}',
                'total': '${widget.names.length}',
              })),
      ),
      body: SafeArea(
        child: _finished ? _review(l) : _one(l, c),
      ),
    );
  }

  Widget _one(L l, AppController c) {
    final name = widget.names[_index];
    final file = widget.photos.fileFor(name);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Face(file: file, size: 200),
                  const SizedBox(height: 18),
                  Text(name,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 6),
                  Text(file == null ? l.t('photosNoPhoto') : '',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: _busy ? null : () => _capture(ImageSource.camera),
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(l.t('photosTakePhoto')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _capture(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(l.t('photosChoose')),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _busy ? null : _advance,
            child: Text(l.t('photosSkip')),
          ),
        ],
      ),
    );
  }

  Widget _review(L l) {
    final missing = [
      for (final n in widget.names)
        if (!widget.photos.has(n)) n,
    ];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (missing.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(l.t('photosAllDone'),
                style: Theme.of(context).textTheme.titleMedium),
          )
        else ...[
          for (final name in missing)
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => setState(() => _index = widget.names.indexOf(name)),
            ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: Text(l.t('photosDone')),
        ),
      ],
    );
  }
}

/// A face, or the empty ring that says there is not one yet.
class _Face extends StatelessWidget {
  const _Face({required this.file, required this.size});
  final File? file;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: theme.colorScheme.surfaceContainerHighest,
        image: file == null
            ? null
            : DecorationImage(image: FileImage(file!), fit: BoxFit.cover),
      ),
      child: file == null
          ? Icon(Icons.person_outline, size: size * 0.4, color: theme.colorScheme.outline)
          : null,
    );
  }
}
