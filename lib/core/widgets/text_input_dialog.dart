import 'package:material_ui/material_ui.dart';

/// Dialog input teks tunggal yang aman terhadap lifecycle Flutter.
/// Mengelola [TextEditingController] di dalam [State] sehingga `dispose()`
/// hanya dipanggil setelah animasi tutup dialog dan IME selesai dilepas.
class TextInputDialog extends StatefulWidget {
  final String title;
  final String labelText;
  final String? hintText;
  final String initialValue;
  final String confirmText;
  final String cancelText;
  final int maxLines;
  final TextCapitalization textCapitalization;
  final bool allowEmpty;

  const TextInputDialog({
    super.key,
    required this.title,
    required this.labelText,
    this.hintText,
    this.initialValue = '',
    this.confirmText = 'Simpan',
    this.cancelText = 'Batal',
    this.maxLines = 1,
    this.textCapitalization = TextCapitalization.words,
    this.allowEmpty = false,
  });

  /// Helper statis untuk menampilkan [TextInputDialog] dan mengembalikan teks hasil.
  static Future<String?> show(
    BuildContext context, {
    required String title,
    required String labelText,
    String? hintText,
    String initialValue = '',
    String confirmText = 'Simpan',
    String cancelText = 'Batal',
    int maxLines = 1,
    TextCapitalization textCapitalization = TextCapitalization.words,
    bool allowEmpty = false,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => TextInputDialog(
        title: title,
        labelText: labelText,
        hintText: hintText,
        initialValue: initialValue,
        confirmText: confirmText,
        cancelText: cancelText,
        maxLines: maxLines,
        textCapitalization: textCapitalization,
        allowEmpty: allowEmpty,
      ),
    );
  }

  @override
  State<TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<TextInputDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (!widget.allowEmpty && trimmed.isEmpty) {
      setState(() {
        _errorText = '${widget.labelText} tidak boleh kosong';
      });
      return;
    }
    Navigator.pop(context, trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      constraints: const BoxConstraints(maxWidth: 440),
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: TextField(
          controller: _controller,
          textCapitalization: widget.textCapitalization,
          maxLines: widget.maxLines,
          autofocus: true,
          textInputAction:
              widget.maxLines == 1 ? TextInputAction.done : TextInputAction.newline,
          onChanged: (_) {
            if (_errorText != null) {
              setState(() => _errorText = null);
            }
          },
          onSubmitted: widget.maxLines == 1 ? (_) => _submit() : null,
          decoration: InputDecoration(
            labelText: widget.labelText,
            hintText: widget.hintText,
            errorText: _errorText,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.cancelText),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.confirmText),
        ),
      ],
    );
  }
}
