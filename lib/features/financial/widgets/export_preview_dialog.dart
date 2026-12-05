import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/platform/export_platform.dart';
import '../../../core/utils/snackbar_utils.dart';

/// Export Preview Dialog
/// Dialog preview, bagikan, dan buka folder Download/KasiranPOS untuk file PDF & CSV
class ExportPreviewDialog extends StatefulWidget {
  final File file;
  final String fileType; // 'csv' atau 'pdf'
  final String? displayLocation;
  final bool savedToDownloads;

  const ExportPreviewDialog({
    super.key,
    required this.file,
    required this.fileType,
    this.displayLocation,
    this.savedToDownloads = false,
  });

  @override
  State<ExportPreviewDialog> createState() => _ExportPreviewDialogState();
}

class _ExportPreviewDialogState extends State<ExportPreviewDialog> {
  late bool _savedToDownloads;
  late String _displayLocation;
  late Future<int> _fileSizeFuture;
  bool _isBusy = false;

  String get _mimeType =>
      widget.fileType == 'pdf' ? 'application/pdf' : 'text/csv';

  String get _fileName => p.basename(widget.file.path);

  @override
  void initState() {
    super.initState();
    _savedToDownloads = widget.savedToDownloads;
    _displayLocation = widget.displayLocation ?? widget.file.path;
    _fileSizeFuture = widget.file.exists().then(
      (exists) => exists ? widget.file.length() : 0,
    );
  }

  /// Pastikan file lokal masih tersedia dan salinan publik di Download/KasiranPOS sudah dibuat
  Future<bool> _ensureSavedToDownloads() async {
    if (_savedToDownloads) return true;
    if (!widget.file.existsSync()) return false;

    final res = await ExportPlatform.saveToDownloads(
      sourcePath: widget.file.path,
      fileName: _fileName,
      mimeType: _mimeType,
    );
    if (res.saved && mounted) {
      setState(() {
        _savedToDownloads = true;
        if (res.displayPath != null) {
          _displayLocation = res.displayPath!;
        }
      });
    }
    return res.saved;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Export Berhasil!',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'File ${widget.fileType.toUpperCase()} siap digunakan',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),

              // Info file & lokasi penyimpanan
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lokasi File:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _displayLocation,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    FutureBuilder<int>(
                      future: _fileSizeFuture,
                      builder: (context, snapshot) {
                        if (snapshot.hasData && snapshot.data! > 0) {
                          final sizeKB =
                              (snapshot.data! / 1024).toStringAsFixed(2);
                          return Text(
                            'Ukuran: $sizeKB KB',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Tombol aksi Lihat & Bagikan
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isBusy ? null : () => _previewFile(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Lihat'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isBusy ? null : () => _shareFile(context),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Bagikan'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Tombol Buka Folder Download/KasiranPOS
              TextButton(
                onPressed: _isBusy ? null : () => _openFolder(context),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                child: const Text('Buka Folder'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _previewFile(BuildContext context) async {
    try {
      if (!widget.file.existsSync()) {
        if (!context.mounted) return;
        SnackBarUtils.showError(
          context,
          'File laporan tidak ditemukan. Silakan lakukan export ulang.',
        );
        return;
      }

      if (widget.fileType == 'pdf') {
        final bytes = await widget.file.readAsBytes();
        if (!context.mounted) return;

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(
                title: const Text('Preview PDF'),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.share),
                    tooltip: 'Bagikan',
                    onPressed: () => _shareFile(context),
                  ),
                ],
              ),
              body: PdfPreview(
                build: (format) => bytes,
                canChangeOrientation: false,
                canChangePageFormat: false,
                canDebug: false,
              ),
            ),
          ),
        );
      } else {
        // Preview CSV langsung di dalam aplikasi agar selalu terbaca walau HP tidak punya app CSV
        final csvContent = widget.file.readAsStringSync();
        if (!context.mounted) return;

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _CsvPreviewScreen(
              fileName: _fileName,
              csvContent: csvContent,
              onShare: () => _shareFile(context),
              onOpenExternal: () => _openExternalCsv(context),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarUtils.showError(context, 'Gagal membuka file: $e');
      }
    }
  }

  Future<void> _openExternalCsv(BuildContext context) async {
    try {
      final result = await OpenFilex.open(
        widget.file.path,
        type: 'text/csv',
      );
      if (result.type != ResultType.done && context.mounted) {
        SnackBarUtils.showWarning(
          context,
          'Tidak ada aplikasi eksternal untuk CSV. Gunakan tombol Bagikan.',
        );
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarUtils.showError(context, 'Gagal membuka aplikasi eksternal: $e');
      }
    }
  }

  Future<void> _shareFile(BuildContext context) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      if (!widget.file.existsSync()) {
        if (!context.mounted) return;
        SnackBarUtils.showError(
          context,
          'File laporan tidak ditemukan. Silakan lakukan export ulang.',
        );
        return;
      }

      // Sertakan mimeType dan nama file eksplisit agar WhatsApp/Gmail/Drive mengenali file dengan benar
      final xFile = XFile(
        widget.file.path,
        mimeType: _mimeType,
        name: _fileName,
      );

      Rect? origin;
      if (context.mounted) {
        final box = context.findRenderObject() as RenderBox?;
        if (box != null && box.hasSize) {
          origin = box.localToGlobal(Offset.zero) & box.size;
        }
      }

      await SharePlus.instance.share(
        ShareParams(
          files: [xFile],
          subject: 'Laporan Keuangan Kasiran POS',
          text: 'Laporan keuangan (${widget.fileType.toUpperCase()}) dari Kasiran POS.',
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      if (context.mounted) {
        SnackBarUtils.showError(context, 'Gagal membagikan file: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _openFolder(BuildContext context) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      // Pastikan file telah disalin ke folder publik Download/KasiranPOS sebelum membuka File Manager
      final saved = await _ensureSavedToDownloads();
      final opened = await ExportPlatform.openDownloadsFolder();

      if (!context.mounted) return;
      if (!opened) {
        SnackBarUtils.showInfo(
          context,
          saved
              ? 'File tersimpan di folder $_displayLocation'
              : 'File tersimpan di: $_displayLocation',
        );
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarUtils.showInfo(
          context,
          'File tersimpan di: $_displayLocation',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }
}

/// Layar preview internal untuk file CSV agar pengguna selalu dapat melihat isi CSV secara instan
class _CsvPreviewScreen extends StatelessWidget {
  final String fileName;
  final String csvContent;
  final VoidCallback onShare;
  final VoidCallback onOpenExternal;

  const _CsvPreviewScreen({
    required this.fileName,
    required this.csvContent,
    required this.onShare,
    required this.onOpenExternal,
  });

  /// Parse satu baris CSV sederhana yang menghormati tanda kutip ganda (RFC 4180)
  List<String> _parseCsvRow(String line) {
    final result = <String>[];
    final current = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          current.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (ch == ',' && !inQuotes) {
        result.add(current.toString());
        current.clear();
      } else {
        current.write(ch);
      }
    }
    result.add(current.toString());
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final cleaned = csvContent.replaceFirst('\uFEFF', '');
    final lines = cleaned
        .split(RegExp(r'\r?\n'))
        .where((line) => line.trim().isNotEmpty)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Preview CSV'),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_new),
            tooltip: 'Buka di aplikasi lain',
            onPressed: onOpenExternal,
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Bagikan',
            onPressed: onShare,
          ),
        ],
      ),
      body: SafeArea(
        child: lines.isEmpty
            ? const Center(child: Text('Isi file CSV kosong'))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: lines.length,
                separatorBuilder: (_, _) => const Divider(height: 16),
                itemBuilder: (context, index) {
                  final cols = _parseCsvRow(lines[index]);
                  if (cols.length == 1) {
                    return Text(
                      cols.first,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: colorScheme.primary,
                      ),
                    );
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: cols.map((cell) {
                        return Container(
                          constraints: const BoxConstraints(minWidth: 100),
                          padding: const EdgeInsets.only(right: 16),
                          child: Text(
                            cell,
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
