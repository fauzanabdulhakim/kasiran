import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../core/models/financial_transaction.dart';
import '../../../core/platform/export_platform.dart';

/// Hasil lengkap ekspor laporan keuangan (file lokal + lokasi publik Download/KasiranPOS)
class FinancialExportResult {
  final File file;
  final String fileType; // 'csv' atau 'pdf'
  final String displayLocation;
  final bool savedToDownloads;

  const FinancialExportResult({
    required this.file,
    required this.fileType,
    required this.displayLocation,
    required this.savedToDownloads,
  });
}

/// Service ekspor laporan keuangan (CSV & PDF) yang patuh Android 11–16 Scoped Storage
/// serta aman dari CSV Formula Injection (RFC 4180)
class FinancialExportService {
  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  final _dateFormat = DateFormat('dd MMM yyyy', 'id_ID');

  /// Direktori khusus ekspor di dalam ruang penyimpanan aplikasi (cocok dengan `<files-path name="exports" path="exports/" />` pada file_paths.xml)
  Future<Directory> _getExportsDirectory() async {
    Directory baseDir;
    try {
      // getApplicationSupportDirectory() menunjuk ke Context.getFilesDir() pada Android
      // sehingga FileProvider tidak melempar IllegalArgumentException saat preview/share
      baseDir = await getApplicationSupportDirectory();
    } catch (_) {
      baseDir = await getTemporaryDirectory();
    }
    final exportsDir = Directory(p.join(baseDir.path, 'exports'));
    if (!await exportsDir.exists()) {
      await exportsDir.create(recursive: true);
    }
    return exportsDir;
  }

  /// Sanitasi sel CSV untuk mencegah CSV Formula Injection (=, +, -, @, tab, CR)
  /// dan membungkus sel dengan tanda kutip ganda standar RFC 4180
  static String sanitizeCsvCell(String rawValue) {
    final cleaned = rawValue.replaceAll('\r\n', ' ').replaceAll('\n', ' ').replaceAll('\r', ' ');
    final neutralized = _needsFormulaNeutralization(cleaned) ? "'$cleaned" : cleaned;
    final escaped = neutralized.replaceAll('"', '""');
    return '"$escaped"';
  }

  static bool _needsFormulaNeutralization(String value) {
    if (value.isEmpty) return false;
    final first = value[0];
    return first == '=' ||
        first == '+' ||
        first == '-' ||
        first == '@' ||
        first == '\t';
  }

  /// Sanitasi nama file untuk mencegah path traversal
  static String _sanitizeFileName(String fileName) {
    final safe = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    return safe.isEmpty ? 'laporan_keuangan' : safe;
  }

  /// Membangun string CSV lengkap (diekspos agar dapat diuji unit test secara langsung)
  String buildCsvContent({
    required List<FinancialTransaction> transactions,
    required FinancialSummary summary,
  }) {
    final buffer = StringBuffer();
    // Tambahkan BOM UTF-8 agar Microsoft Excel mengenali karakter Indonesia dengan benar
    buffer.write('\uFEFF');

    buffer.writeln('LAPORAN KEUANGAN KASIRAN POS');
    buffer.writeln(
      '${sanitizeCsvCell('Dibuat pada')},${sanitizeCsvCell(DateFormat('dd MMMM yyyy HH:mm', 'id_ID').format(DateTime.now()))}',
    );
    buffer.writeln('');

    buffer.writeln('RINGKASAN');
    buffer.writeln(
      '${sanitizeCsvCell('Total Pemasukan')},${sanitizeCsvCell(_currencyFormat.format(summary.totalIncome))}',
    );
    buffer.writeln(
      '${sanitizeCsvCell('Total Pengeluaran')},${sanitizeCsvCell(_currencyFormat.format(summary.totalExpense))}',
    );
    buffer.writeln(
      '${sanitizeCsvCell('Laba/Rugi')},${sanitizeCsvCell(_currencyFormat.format(summary.profit))}',
    );
    buffer.writeln(
      '${sanitizeCsvCell('Margin')},${sanitizeCsvCell('${summary.profitMargin.toStringAsFixed(2)}%')}',
    );
    buffer.writeln('');

    buffer.writeln('DETAIL TRANSAKSI');
    buffer.writeln('Tanggal,Tipe,Kategori,Deskripsi,Jumlah,Catatan');

    for (final transaction in transactions) {
      final category = FinancialCategory.getCategoryById(transaction.category);
      buffer.writeln([
        sanitizeCsvCell(_dateFormat.format(transaction.date)),
        sanitizeCsvCell(transaction.isIncome ? 'Pemasukan' : 'Pengeluaran'),
        sanitizeCsvCell(category?.name ?? transaction.category),
        sanitizeCsvCell(transaction.description),
        transaction.amount.round().toString(),
        sanitizeCsvCell(transaction.notes ?? ''),
      ].join(','));
    }

    return buffer.toString();
  }

  /// Ekspor laporan keuangan ke file CSV di subfolder exports/ (aman Scoped Storage Android 11-16)
  Future<File> exportToCSV({
    required List<FinancialTransaction> transactions,
    required FinancialSummary summary,
    required String fileName,
  }) async {
    final content = buildCsvContent(
      transactions: transactions,
      summary: summary,
    );
    final directory = await _getExportsDirectory();
    final safeName = _sanitizeFileName(fileName);
    final file = File(p.join(directory.path, '$safeName.csv'));
    await file.writeAsString(content, flush: true);
    return file;
  }

  /// Ekspor laporan keuangan ke file PDF di subfolder exports/
  Future<File> exportToPDF({
    required List<FinancialTransaction> transactions,
    required FinancialSummary summary,
    required String fileName,
  }) async {
    final pdf = pw.Document();

    final theme = pw.ThemeData.withFont(
      base: pw.Font.helvetica(),
      bold: pw.Font.helveticaBold(),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: theme,
        build: (context) => [
          pw.Text(
            'LAPORAN KEUANGAN',
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Dibuat pada: ${DateFormat('dd MMMM yyyy HH:mm', 'id_ID').format(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'RINGKASAN',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          _buildSummaryTable(summary),
          pw.SizedBox(height: 20),
          pw.Text(
            'DETAIL TRANSAKSI',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          _buildTransactionsTable(transactions),
        ],
      ),
    );

    final directory = await _getExportsDirectory();
    final safeName = _sanitizeFileName(fileName);
    final bytes = await pdf.save();
    final file = File(p.join(directory.path, '$safeName.pdf'));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Ekspor laporan (CSV/PDF) sekaligus menyalin ke folder publik Download/KasiranPOS
  /// agar file langsung tersedia di File Manager Android, mudah dibagikan, dan bisa dibuka
  Future<FinancialExportResult> exportReport({
    required String type,
    required List<FinancialTransaction> transactions,
    required FinancialSummary summary,
    required String fileName,
  }) async {
    final isCsv = type == 'csv';
    final file = isCsv
        ? await exportToCSV(
            transactions: transactions,
            summary: summary,
            fileName: fileName,
          )
        : await exportToPDF(
            transactions: transactions,
            summary: summary,
            fileName: fileName,
          );

    final baseName = p.basename(file.path);
    final mimeType = isCsv ? 'text/csv' : 'application/pdf';
    final publicRes = await ExportPlatform.saveToDownloads(
      sourcePath: file.path,
      fileName: baseName,
      mimeType: mimeType,
    );

    return FinancialExportResult(
      file: file,
      fileType: isCsv ? 'csv' : 'pdf',
      displayLocation: publicRes.saved && publicRes.displayPath != null
          ? publicRes.displayPath!
          : file.path,
      savedToDownloads: publicRes.saved,
    );
  }

  String _safePdfText(String text) {
    // Ganti karakter di luar rentang Latin-1 agar font standar Helvetica PDF tidak melempar error
    return text.replaceAll(RegExp(r'[^\x20-\xFF]'), '?');
  }

  pw.Widget _buildSummaryTable(FinancialSummary summary) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      children: [
        _buildTableRow('Total Pemasukan', _currencyFormat.format(summary.totalIncome)),
        _buildTableRow('Total Pengeluaran', _currencyFormat.format(summary.totalExpense)),
        _buildTableRow('Laba/Rugi', _currencyFormat.format(summary.profit)),
        _buildTableRow('Margin', '${summary.profitMargin.toStringAsFixed(2)}%'),
        _buildTableRow('Jumlah Transaksi', '${summary.transactionCount}'),
      ],
    );
  }

  pw.TableRow _buildTableRow(String label, String value) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            label,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(value, style: const pw.TextStyle(fontSize: 10)),
        ),
      ],
    );
  }

  pw.Widget _buildTransactionsTable(List<FinancialTransaction> transactions) {
    if (transactions.isEmpty) {
      return pw.Text(
        'Belum ada transaksi pada periode ini.',
        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      columnWidths: {
        0: const pw.FlexColumnWidth(1.2),
        1: const pw.FlexColumnWidth(1.0),
        2: const pw.FlexColumnWidth(2.2),
        3: const pw.FlexColumnWidth(1.4),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _buildTableHeaderCell('Tanggal'),
            _buildTableHeaderCell('Tipe'),
            _buildTableHeaderCell('Deskripsi'),
            _buildTableHeaderCell('Jumlah'),
          ],
        ),
        ...transactions.map((transaction) {
          return pw.TableRow(
            children: [
              _buildTableDataCell(_dateFormat.format(transaction.date)),
              _buildTableDataCell(transaction.isIncome ? 'Masuk' : 'Keluar'),
              _buildTableDataCell(_safePdfText(transaction.description)),
              _buildTableDataCell(_currencyFormat.format(transaction.amount)),
            ],
          );
        }),
      ],
    );
  }

  pw.Widget _buildTableHeaderCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
      ),
    );
  }

  pw.Widget _buildTableDataCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 9)),
    );
  }
}
