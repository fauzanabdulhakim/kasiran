import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_update_provider.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../core/utils/app_info.dart';

/// Help Screen - Pusat bantuan dan FAQ terverifikasi sesuai fitur aktual
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final v = await AppInfo.version();
      if (!mounted) return;
      setState(() {
        _version = v;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
                  child: Row(
                    children: [
                      if (canPop) ...[
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.pop(context),
                          tooltip: 'Kembali',
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        'Pusat Bantuan',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                ),

          // Header
          _buildHeaderCard(context, isDark),
          
          const SizedBox(height: 24),
          
          // Quick Actions
          _buildSectionTitle(context, 'Aksi Cepat', Icons.flash_on),
          const SizedBox(height: 12),
          _buildQuickActionCard(
            context,
            isDark,
            icon: Icons.support_agent,
            iconColor: Colors.green,
            title: 'Bantuan & Laporan Masalah',
            subtitle: 'Buka halaman dukungan & pelaporan bug di GitHub',
            onTap: () => _contactSupport(context),
          ),
          const SizedBox(height: 8),
          _buildEmailCopyCard(
            context,
            isDark,
            icon: Icons.email,
            iconColor: Colors.blue,
            title: 'Email Support',
            subtitle: AppConstants.supportEmail,
            onTap: () => _copyEmail(context),
          ),
          
          const SizedBox(height: 24),
          
          // FAQ Section
          _buildSectionTitle(context, 'Pertanyaan Umum (FAQ)', Icons.help_outline),
          const SizedBox(height: 12),
          
          _buildFAQItem(
            context,
            isDark,
            question: 'Bagaimana cara menambah produk?',
            answer: 'Buka menu Produk → klik tombol + di pojok kanan bawah → isi form produk (nama, harga, stok, kategori) → klik Simpan.',
          ),
          
          _buildFAQItem(
            context,
            isDark,
            question: 'Bagaimana cara melakukan transaksi?',
            answer: 'Buka menu Kasir → pilih produk secara manual atau aktifkan mode Scan barcode/QR → atur jumlah di keranjang → tekan tombol Bayar → masukkan nominal tunai (dan potongan bila ada) → tekan Proses Pembayaran.',
          ),
          
          _buildFAQItem(
            context,
            isDark,
            question: 'Bagaimana cara mencetak struk?',
            answer: 'Hubungkan printer Bluetooth thermal (58mm atau 80mm) di menu Pengaturan → Hubungkan Printer. Setelah transaksi selesai, tekan tombol "Cetak Struk" di halaman Pembayaran Berhasil atau cetak ulang dari detail transaksi di menu Laporan.',
          ),
          
          _buildFAQItem(
            context,
            isDark,
            question: 'Bagaimana cara melihat laporan penjualan?',
            answer: 'Buka menu Laporan → pilih periode (Hari Ini, 7 Hari, Bulan Ini, atau Pilih Tanggal) → lihat ringkasan omzet, jumlah transaksi, potongan, rata-rata belanja, dan daftar transaksi. Anda juga bisa mencari berdasarkan nama pelanggan.',
          ),
          
          _buildFAQItem(
            context,
            isDark,
            question: 'Apakah data saya aman?',
            answer: 'Ya, seluruh data transaksi tersimpan lokal secara offline di perangkat Anda. Anda juga dapat mengaktifkan PIN terenkripsi dan Biometrik di Pengaturan → PIN & Biometrik untuk mengunci menu Keuangan.',
          ),
          
          _buildFAQItem(
            context,
            isDark,
            question: 'Bagaimana cara mengelola kategori produk?',
            answer: 'Anda dapat menambahkan kategori baru dari form Tambah/Edit Produk. Untuk mengubah nama atau menghapus kategori, tekan dan tahan (long-press) pada chip kategori di halaman Produk.',
          ),
          
          _buildFAQItem(
            context,
            isDark,
            question: 'Bagaimana cara mengedit harga produk?',
            answer: 'Buka menu Produk → ketuk produk yang ingin diubah → ubah harga, diskon, stok, foto, atau barcode → tekan Simpan Perubahan.',
          ),
          
          _buildFAQItem(
            context,
            isDark,
            question: 'Apakah bisa ekspor laporan ke CSV atau PDF?',
            answer: 'Ya, buka menu Keuangan → tekan ikon menu di pojok kanan atas → pilih Export CSV (dapat dibuka di Excel/Sheets) atau Export PDF. Anda dapat langsung melihat pratinjau atau membagikannya lewat WhatsApp/Email.',
          ),
          
          _buildFAQItem(
            context,
            isDark,
            question: 'Bagaimana cara mengubah mode gelap/terang?',
            answer: 'Buka menu Pengaturan → Tampilan → aktifkan toggle Mode Gelap untuk mengubah tema aplikasi.',
          ),
          
          _buildFAQItem(
            context,
            isDark,
            question: 'Apakah aplikasi ini gratis?',
            answer: 'Ya, Kasiran POS 100% gratis tanpa biaya berlangganan. Tidak ada fitur premium atau iklan.',
          ),
          
          const SizedBox(height: 24),
          
          // Tutorial Section
          _buildSectionTitle(context, 'Tutorial & Panduan', Icons.video_library),
          const SizedBox(height: 12),
          _buildTutorialCard(
            context,
            isDark,
            icon: Icons.play_circle_outline,
            title: 'Panduan Lengkap Kasiran POS',
            subtitle: 'Video tutorial cara menggunakan aplikasi',
            onTap: () => SnackBarUtils.showComingSoon(context, 'video tutorial'),
          ),
          const SizedBox(height: 8),
          _buildTutorialCard(
            context,
            isDark,
            icon: Icons.menu_book,
            title: 'Dokumentasi Lengkap',
            subtitle: 'Baca panduan tertulis lengkap',
            onTap: () => SnackBarUtils.showComingSoon(context, 'dokumentasi'),
          ),
          
          const SizedBox(height: 24),
          
          // App Info
          _buildSectionTitle(context, 'Informasi Aplikasi', Icons.info_outline),
          const SizedBox(height: 12),
          _buildAppInfo(context, isDark),
          Consumer<AppUpdateProvider>(
            builder: (context, updateProvider, _) {
              if (!updateProvider.isUpdateRequired) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Card(
                  elevation: 0,
                  color: Theme.of(context).colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(
                      color: Color(0xFFD97706),
                      width: 1.5,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.system_update, color: Colors.orange),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pembaruan tersedia',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Versi terbaru: ${updateProvider.updateInfo?.latestVersion ?? '-'}',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => updateProvider.startUpdate(),
                          child: const Text('Update'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context, bool isDark) {
    return Card(
      elevation: isDark ? 0 : 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: isDark ? const Color(0xFF1A5580) : const Color(0xFF246FAA),
        ),
        child: const Column(
          children: [
            Text(
              'Bagaimana kami bisa membantu?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFFFFFFFF),
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'Temukan jawaban untuk pertanyaan Anda atau hubungi tim support kami',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFFFFFFFF),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title, IconData icon) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context,
    bool isDark, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmailCopyCard(
    BuildContext context,
    bool isDark, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.content_copy, color: colorScheme.onSurfaceVariant, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFAQItem(BuildContext context, bool isDark, {required String question, required String answer}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Text(
            question,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          children: [
            Text(
              answer,
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTutorialCard(
    BuildContext context,
    bool isDark, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppInfo(BuildContext context, bool isDark) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Kasiran POS',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Versi ${_version.isEmpty ? '-' : _version}',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Solusi Kasir Digital untuk UMKM',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _contactSupport(BuildContext context) async {
    try {
      final Uri supportUri = Uri.parse(AppConstants.supportUrl);
      final bool launched = await launchUrl(
        supportUri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && context.mounted) {
        await launchUrl(supportUri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarUtils.showError(context, 'Error membuka halaman dukungan: $e');
      }
    }
  }

  Future<void> _copyEmail(BuildContext context) async {
    try {
      await Clipboard.setData(
        const ClipboardData(text: AppConstants.supportEmail),
      );
      if (context.mounted) {
        SnackBarUtils.showSuccess(context, 'Email berhasil disalin ke clipboard');
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarUtils.showError(context, 'Error menyalin email: $e');
      }
    }
  }
}
