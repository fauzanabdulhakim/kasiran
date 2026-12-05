import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_update_provider.dart';
import '../../../core/widgets/safe_showcase.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../core/widgets/pin_verification_dialog.dart';
import '../../../core/widgets/text_input_dialog.dart';
import '../../../core/utils/app_info.dart';
import '../../../core/widgets/tour_guide_page.dart';
import '../../dashboard/screens/dashboard_screen.dart';
import '../../products/screens/products_screen.dart';
import '../../financial/screens/financial_dashboard_screen.dart';
import '../../reports/screens/reports_screen.dart';
import 'printer_connection_screen.dart';
import 'help_screen.dart';
import '../../members/screens/members_screen.dart';
import 'security_settings_screen.dart';

/// Settings Screen - Layar pengaturan responsif dengan proteksi PIN Keuangan & Cek Update Play Store
class SettingsScreen extends StatefulWidget {
  final bool isTourActive;

  const SettingsScreen({super.key, this.isTourActive = true});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ScrollController _scrollController = ScrollController();
  String _appVersion = '';

  final GlobalKey _tourStoreNameKey = GlobalKey();
  final GlobalKey _tourDarkModeKey = GlobalKey();
  final GlobalKey _tourPrinterConnectKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadAppInfo();
  }

  Future<void> _loadAppInfo() async {
    try {
      final v = await AppInfo.version();
      if (!mounted) return;
      setState(() {
        _appVersion = v;
      });
    } catch (_) {}
  }

  Future<void> _checkPlayStoreUpdateManually() async {
    final updateProvider = context.read<AppUpdateProvider>();
    final info = await updateProvider.checkForUpdate();
    if (!mounted) return;
    if (info == null) {
      SnackBarUtils.showWarning(
        context,
        'Gagal mengecek pembaruan. Periksa koneksi internet Anda.',
      );
      return;
    }
    if (!info.updateRequired) {
      SnackBarUtils.showSuccess(
        context,
        'Kasiran POS v${info.currentVersion} sudah merupakan versi terbaru.',
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TourGuidePage(
      pageId: 'settings_screen',
      isActive: widget.isTourActive,
      steps: [
        _tourStoreNameKey,
        _tourDarkModeKey,
        _tourPrinterConnectKey,
      ],
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Consumer<SettingsProvider>(
                builder: (context, settingsProvider, _) {
                  return ListView(
                    key: const PageStorageKey('settings_list'),
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                // Header
                Text(
                  'Pengaturan',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                // Store Info Section
                _buildSectionTitle('Informasi Toko', Icons.store_outlined),
                const SizedBox(height: 12),
                Showcase(
                  key: _tourStoreNameKey,
                  title: 'Nama Toko',
                  description:
                      'Tap untuk mengubah nama toko yang akan tampil di aplikasi dan struk.',
                  child: _buildSettingCard(
                    icon: Icons.store,
                    iconColor: Colors.blue,
                    title: 'Nama Toko',
                    subtitle: settingsProvider.storeName ?? 'Belum diatur',
                    onTap: () => _showEditStoreNameDialog(settingsProvider),
                  ),
                ),
                const SizedBox(height: 8),
                _buildSettingCard(
                  icon: Icons.location_on,
                  iconColor: Colors.red,
                  title: 'Alamat Toko',
                  subtitle: settingsProvider.storeAddress ?? 'Belum diatur',
                  onTap: () => _showEditStoreAddressDialog(settingsProvider),
                ),

                const SizedBox(height: 24),

                // Appearance Section
                _buildSectionTitle('Tampilan', Icons.palette_outlined),
                const SizedBox(height: 12),
                Showcase(
                  key: _tourDarkModeKey,
                  title: 'Mode Gelap',
                  description:
                      'Aktifkan untuk tampilan gelap agar lebih nyaman di kondisi minim cahaya.',
                  child: _buildSwitchCard(
                    icon: Icons.dark_mode,
                    iconColor: Colors.indigo,
                    title: 'Mode Gelap',
                    subtitle: 'Aktifkan tema gelap',
                    value: settingsProvider.themeMode == 'dark',
                    onChanged: (value) => settingsProvider.toggleTheme(),
                  ),
                ),

                const SizedBox(height: 24),

                // Navigation Visibility Section
                _buildSectionTitle('Navigasi', Icons.view_agenda_outlined),
                const SizedBox(height: 12),
                _buildSwitchCard(
                  icon: Icons.dashboard,
                  iconColor: Colors.blueGrey,
                  title: 'Tampilkan Dashboard',
                  subtitle: 'Menampilkan tab Dashboard di bawah',
                  value: settingsProvider.showDashboard,
                  onChanged: (v) =>
                      settingsProvider.setTabVisibility(dashboard: v),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) {
                          return Scaffold(
                            body: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    48,
                                    16,
                                    16,
                                  ),
                                  child: Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.arrow_back),
                                        onPressed: () => Navigator.pop(context),
                                        tooltip: 'Kembali',
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Dashboard',
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: DashboardScreen(
                                    onRequestTabChange: (_) {},
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildSwitchCard(
                  icon: Icons.inventory,
                  iconColor: Colors.deepPurple,
                  title: 'Tampilkan Produk',
                  subtitle: 'Menampilkan tab Produk di navigasi utama',
                  value: settingsProvider.showProducts,
                  onChanged: (v) =>
                      settingsProvider.setTabVisibility(products: v),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProductsScreen(
                          showBackButton: true,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildSwitchCard(
                  icon: Icons.account_balance_wallet,
                  iconColor: Colors.teal,
                  title: 'Tampilkan Keuangan',
                  subtitle: 'Menampilkan tab Keuangan (dilindungi PIN)',
                  value: settingsProvider.showFinancial,
                  onChanged: (v) async {
                    // Tutup bypass PIN: ubah visibilitas tab Keuangan wajib verifikasi PIN
                    final verified = await showPinVerificationDialog(
                      context,
                      reason: 'Verifikasi untuk mengubah visibilitas menu Keuangan',
                      title: 'Verifikasi Keamanan',
                      subtitle: 'Masukkan 6 digit PIN untuk mengubah pengaturan Keuangan',
                    );
                    if (!verified || !mounted) return;
                    await settingsProvider.setTabVisibility(financial: v);
                  },
                  onTap: () async {
                    final navigator = Navigator.of(context);
                    final verified = await showPinVerificationDialog(context);
                    if (!verified) return;
                    if (!mounted) return;
                    navigator.push(
                      MaterialPageRoute(
                        builder: (_) => const FinancialDashboardScreen(
                          showBackButton: true,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildSwitchCard(
                  icon: Icons.assessment,
                  iconColor: Colors.brown,
                  title: 'Tampilkan Laporan',
                  subtitle: 'Menampilkan tab Laporan di navigasi utama',
                  value: settingsProvider.showReports,
                  onChanged: (v) =>
                      settingsProvider.setTabVisibility(reports: v),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ReportsScreen(
                          showBackButton: true,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildSwitchCard(
                  icon: Icons.people,
                  iconColor: const Color(0xFF5E35B1),
                  title: 'Tampilkan Member',
                  subtitle: 'Menampilkan tab Member di navigasi utama',
                  value: settingsProvider.showMembers,
                  onChanged: (v) =>
                      settingsProvider.setTabVisibility(members: v),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MembersScreen(
                          showBackButton: true,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildSwitchCard(
                  icon: Icons.screen_lock_portrait,
                  iconColor: Colors.indigo,
                  title: 'Layar Tetap Menyala',
                  subtitle: 'Cegah layar mati otomatis saat melayani kasir',
                  value: settingsProvider.keepScreenOn,
                  onChanged: (v) => settingsProvider.setKeepScreenOn(v),
                ),

                const SizedBox(height: 24),

                // Security Section
                _buildSectionTitle('Keamanan', Icons.security_outlined),
                const SizedBox(height: 12),
                _buildSettingCard(
                  icon: Icons.lock,
                  iconColor: Colors.red,
                  title: 'PIN & Biometrik',
                  subtitle: 'Amankan halaman keuangan',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SecuritySettingsScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 24),

                // Printer Section
                _buildSectionTitle('Printer', Icons.print_outlined),
                const SizedBox(height: 12),
                _buildSettingCard(
                  icon: Icons.print,
                  iconColor: Colors.orange,
                  title: 'Ukuran Kertas',
                  subtitle: settingsProvider.printerType,
                  onTap: () => _showPrinterTypeDialog(settingsProvider),
                ),
                const SizedBox(height: 8),
                Showcase(
                  key: _tourPrinterConnectKey,
                  title: 'Hubungkan Printer',
                  description:
                      'Gunakan menu ini untuk mencari dan menghubungkan printer Bluetooth, lalu lakukan cetak percobaan.',
                  child: _buildSettingCard(
                    icon: Icons.bluetooth,
                    iconColor: const Color(0xFF246FAA),
                    title: 'Hubungkan Printer',
                    subtitle: 'Bluetooth thermal printer',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PrinterConnectionScreen(),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 24),

                const SizedBox(height: 24),

                // Data Section
                _buildSectionTitle('Data', Icons.cloud_outlined),
                const SizedBox(height: 12),
                _buildSettingCard(
                  icon: Icons.backup,
                  iconColor: Colors.green,
                  title: 'Backup Data',
                  subtitle: 'Backup ke Google Drive',
                  badge: 'Soon',
                  onTap: () {
                    SnackBarUtils.showComingSoon(context, 'backup');
                  },
                ),
                const SizedBox(height: 8),
                _buildSettingCard(
                  icon: Icons.sync,
                  iconColor: Colors.teal,
                  title: 'Sinkronisasi',
                  subtitle: 'Sinkronkan dengan akun Google',
                  badge: 'Soon',
                  onTap: () {
                    SnackBarUtils.showComingSoon(context, 'sinkronisasi');
                  },
                ),

                const SizedBox(height: 24),

                // About Section
                _buildSectionTitle('Tentang', Icons.info_outline),
                const SizedBox(height: 12),
                _buildInfoCard(
                  icon: Icons.info,
                  iconColor: Colors.grey,
                  title: 'Versi Aplikasi',
                  subtitle: _appVersion.isEmpty ? '-' : _appVersion,
                ),
                const SizedBox(height: 8),
                Consumer<AppUpdateProvider>(
                  builder: (context, updateProvider, _) {
                    return _buildSettingCard(
                      icon: Icons.system_update,
                      iconColor: Colors.blue,
                      title: 'Cek Pembaruan Play Store',
                      subtitle: updateProvider.isChecking
                          ? 'Memeriksa versi terbaru di Play Store...'
                          : 'Pastikan Anda menggunakan versi terbaru Kasiran POS',
                      onTap: () {
                        if (!updateProvider.isChecking) {
                          _checkPlayStoreUpdateManually();
                        }
                      },
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildSettingCard(
                  icon: Icons.help,
                  iconColor: Colors.amber,
                  title: 'Bantuan',
                  subtitle: 'Pusat bantuan dan FAQ',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const HelpScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 32),
              ],
            );
          },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  Widget _buildSettingCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    String? badge,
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
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    VoidCallback? onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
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
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: Theme.of(context).primaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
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
          ],
        ),
      ),
    );
  }

  Future<void> _showEditStoreNameDialog(SettingsProvider provider) async {
    final result = await TextInputDialog.show(
      context,
      title: 'Nama Toko',
      labelText: 'Nama Toko',
      hintText: 'Contoh: Toko Saya',
      initialValue: provider.storeName ?? '',
      confirmText: 'Simpan',
    );

    if (result != null && result.trim().isNotEmpty && mounted) {
      try {
        await provider.updateStoreInfo(storeName: result.trim());
        if (!mounted) return;
        SnackBarUtils.showSuccess(context, 'Nama toko berhasil diupdate');
      } catch (e) {
        if (!mounted) return;
        SnackBarUtils.showError(context, 'Error: $e');
      }
    }
  }

  Future<void> _showEditStoreAddressDialog(SettingsProvider provider) async {
    final result = await TextInputDialog.show(
      context,
      title: 'Alamat Toko',
      labelText: 'Alamat Toko',
      hintText: 'Contoh: Jl. Merdeka No. 123',
      initialValue: provider.storeAddress ?? '',
      confirmText: 'Simpan',
      maxLines: 3,
      allowEmpty: true,
    );

    if (result != null && mounted) {
      try {
        await provider.updateStoreInfo(storeAddress: result.trim());
        if (!mounted) return;
        SnackBarUtils.showSuccess(context, 'Alamat toko berhasil diupdate');
      } catch (e) {
        if (!mounted) return;
        SnackBarUtils.showError(context, 'Error: $e');
      }
    }
  }

  Future<void> _showPrinterTypeDialog(SettingsProvider provider) async {
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ukuran Kertas Printer'),
        content: RadioGroup<String>(
          groupValue: provider.printerType,
          onChanged: (value) {
            if (value == null) return;
            Navigator.pop(dialogContext, value);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              RadioListTile<String>(
                title: Text('58mm'),
                subtitle: Text('Kertas thermal 58mm'),
                value: '58mm',
              ),
              RadioListTile<String>(
                title: Text('80mm'),
                subtitle: Text('Kertas thermal 80mm'),
                value: '80mm',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        await provider.updatePrinterType(result);
        if (!mounted) return;
        SnackBarUtils.showSuccess(context, 'Ukuran printer berhasil diupdate');
      } catch (e) {
        if (!mounted) return;
        SnackBarUtils.showError(context, 'Error: $e');
      }
    }
  }
}
