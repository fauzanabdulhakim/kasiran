import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import '../../../core/platform/bluetooth_platform.dart';
import '../../../core/services/receipt_printer_service.dart';
import '../../../core/utils/bluetooth_permission_helper.dart';
import '../../../core/utils/responsive_helper.dart';
import '../../../core/utils/snackbar_utils.dart';

/// Printer Connection Screen - Manajemen koneksi printer thermal Bluetooth
/// Menggunakan `print_bluetooth_thermal` dengan verifikasi status koneksi asli (tanpa status "Terhubung" palsu)
class PrinterConnectionScreen extends StatefulWidget {
  const PrinterConnectionScreen({super.key});

  @override
  State<PrinterConnectionScreen> createState() =>
      _PrinterConnectionScreenState();
}

class _PrinterConnectionScreenState extends State<PrinterConnectionScreen> {
  final ReceiptPrinterService _printerService = ReceiptPrinterService();

  bool _isBluetoothEnabled = false;
  bool _isLoading = false;
  bool _isConnecting = false;
  bool _isDiscovering = false;
  bool _isPrintingTest = false;

  BluetoothInfo? _connectedDevice;
  Map<String, String>? _savedDeviceInfo;
  List<BluetoothInfo> _pairedDevices = [];
  List<Map<String, String>> _discoveredDevices = [];

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    setState(() => _isLoading = true);

    final hasPermission =
        await BluetoothPermissionHelper.checkBluetoothPermissions();
    if (!hasPermission) {
      if (!mounted) return;
      final agreed =
          await BluetoothPermissionHelper.showPermissionRationaleDialog(context);
      if (agreed) {
        final result =
            await BluetoothPermissionHelper.requestBluetoothPermissions();
        if (result == PermissionResult.permanentlyDenied && mounted) {
          await BluetoothPermissionHelper.showOpenSettingsDialog(context);
        }
      }
    }

    await _refreshStatusAndDevices();
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshStatusAndDevices() async {
    try {
      final enabled = await PrintBluetoothThermal.bluetoothEnabled
          .timeout(const Duration(seconds: 4));
      final saved = await _printerService.getSavedPrinterInfo();
      final actualConnected = await _printerService.isPrinterConnected();

      List<BluetoothInfo> paired = [];
      if (enabled) {
        paired = await PrintBluetoothThermal.pairedBluetooths
            .timeout(const Duration(seconds: 5));
      }

      BluetoothInfo? activeDevice;
      if (actualConnected && saved != null) {
        activeDevice = BluetoothInfo(
          name: saved['name'] ?? 'Printer Thermal',
          macAdress: saved['address'] ?? '',
        );
      }

      if (!mounted) return;
      setState(() {
        _isBluetoothEnabled = enabled;
        _savedDeviceInfo = saved;
        _pairedDevices = paired;
        _connectedDevice = activeDevice;
      });
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          'Gagal memeriksa status Bluetooth: $e',
        );
      }
    }
  }

  Future<void> _connect(BluetoothInfo device) async {
    if (_isConnecting) return;
    setState(() => _isConnecting = true);

    try {
      if (_connectedDevice != null &&
          _connectedDevice!.macAdress != device.macAdress) {
        await _printerService.disconnect();
      }

      final success = await _printerService.connectToAddress(
        device.macAdress,
        name: device.name,
      );

      if (!mounted) return;
      if (success) {
        setState(() {
          _connectedDevice = device;
          _savedDeviceInfo = {
            'name': device.name,
            'address': device.macAdress,
          };
        });
        SnackBarUtils.showSuccess(
          context,
          'Berhasil terhubung ke ${device.name}',
        );
      } else {
        setState(() => _connectedDevice = null);
        SnackBarUtils.showError(
          context,
          'Gagal terhubung ke ${device.name}. Pastikan printer menyala dan dalam jangkauan.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isConnecting = false);
      }
    }
  }

  Future<void> _disconnect() async {
    await _printerService.disconnect();
    await _printerService.clearSavedPrinterInfo();
    if (!mounted) return;
    setState(() {
      _connectedDevice = null;
      _savedDeviceInfo = null;
    });
    SnackBarUtils.showInfo(context, 'Koneksi printer diputuskan');
  }

  Future<void> _testPrint() async {
    if (_isPrintingTest) return;
    setState(() => _isPrintingTest = true);
    try {
      await _printerService.printTestReceipt();
      if (mounted) {
        SnackBarUtils.showSuccess(context, 'Struk uji coba berhasil dicetak');
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPrintingTest = false);
      }
    }
  }

  /// Muat ulang status Bluetooth, daftar perangkat terpasang, sekaligus pindai perangkat baru di sekitar
  Future<void> _reloadAndScanDevices() async {
    await _refreshStatusAndDevices();
    if (!mounted || !_isBluetoothEnabled) return;
    await _scanNearbyDevices(silentIfOff: true);
  }

  Future<void> _scanNearbyDevices({bool silentIfOff = false}) async {
    if (_isDiscovering) return;
    final hasPerm =
        await BluetoothPermissionHelper.checkBluetoothPermissions();
    if (!hasPerm) {
      if (silentIfOff) return;
      final res = await BluetoothPermissionHelper.requestBluetoothPermissions();
      if (res != PermissionResult.granted) {
        if (res == PermissionResult.permanentlyDenied && mounted) {
          await BluetoothPermissionHelper.showOpenSettingsDialog(context);
        }
        return;
      }
    }

    if (!_isBluetoothEnabled) {
      if (!silentIfOff && mounted) {
        await BluetoothPermissionHelper.showBluetoothOffDialog(context);
      }
      return;
    }

    setState(() {
      _isDiscovering = true;
      _discoveredDevices = [];
    });

    try {
      final found = await BluetoothPlatform.scanDevices();
      if (!mounted) return;
      final pairedMacs = _pairedDevices.map((d) => d.macAdress).toSet();
      setState(() {
        _discoveredDevices = found
            .where((d) => !pairedMacs.contains(d['address']))
            .toList();
      });
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, 'Gagal memindai perangkat: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isDiscovering = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final hPad =
                ResponsiveHelper.horizontalPadding(constraints.maxWidth);

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 8),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => Navigator.pop(context),
                            tooltip: 'Kembali',
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Printer Bluetooth',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: _isDiscovering
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.refresh),
                            tooltip: 'Muat Ulang',
                            onPressed: _isDiscovering
                                ? null
                                : _reloadAndScanDevices,
                          ),
                          IconButton(
                            icon: const Icon(Icons.settings_bluetooth),
                            tooltip: 'Pengaturan Bluetooth Perangkat',
                            onPressed: () =>
                                BluetoothPlatform.openBluetoothSettings(),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: _isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : RefreshIndicator(
                              onRefresh: _reloadAndScanDevices,
                              child: ListView(
                                padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 24),
                                children: [
                                  // Status Bluetooth Banner (border tegas tanpa pastel)
                                  if (!_isBluetoothEnabled)
                                    Card(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: const BorderSide(
                                          color: Color(0xFFD97706),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: ListTile(
                                        leading: const Icon(
                                          Icons.bluetooth_disabled,
                                          color: Color(0xFFD97706),
                                        ),
                                        title: const Text(
                                          'Bluetooth Tidak Aktif',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        subtitle: const Text(
                                          'Aktifkan Bluetooth untuk menghubungkan printer thermal.',
                                        ),
                                        trailing: TextButton(
                                          onPressed: () => BluetoothPlatform
                                              .openBluetoothSettings(),
                                          child: const Text('Aktifkan'),
                                        ),
                                      ),
                                    ),

                                  // Kartu Printer Aktif (hanya tampil jika connectionStatus benar-benar true!)
                                  if (_connectedDevice != null) ...[
                                    Card(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: const BorderSide(
                                          color: Color(0xFF2E7D32),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.print_rounded,
                                                  color: Color(0xFF2E7D32),
                                                  size: 28,
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        _connectedDevice!.name,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 16,
                                                        ),
                                                      ),
                                                      Text(
                                                        'Terhubung • ${_connectedDevice!.macAdress}',
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.w600,
                                                          color: Color(0xFF2E7D32),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 14),
                                            Wrap(
                                              spacing: 10,
                                              runSpacing: 8,
                                              children: [
                                                FilledButton.icon(
                                                  onPressed: _isPrintingTest
                                                      ? null
                                                      : _testPrint,
                                                  icon: _isPrintingTest
                                                      ? const SizedBox(
                                                          width: 16,
                                                          height: 16,
                                                          child:
                                                              CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                            color: Colors.white,
                                                          ),
                                                        )
                                                      : const Icon(
                                                          Icons.receipt_long,
                                                          size: 18,
                                                        ),
                                                  label: const Text('Tes Cetak'),
                                                ),
                                                OutlinedButton.icon(
                                                  onPressed: _disconnect,
                                                  icon: const Icon(
                                                    Icons.link_off,
                                                    size: 18,
                                                  ),
                                                  label: const Text('Putuskan'),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                  ] else if (_savedDeviceInfo != null) ...[
                                    Card(
                                      child: ListTile(
                                        leading: Icon(
                                          Icons.print_disabled_outlined,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                        title: Text(
                                          '${_savedDeviceInfo!['name']} (Terputus)',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: Text(
                                          'Printer tersimpan belum terhubung • ${_savedDeviceInfo!['address']}',
                                        ),
                                        trailing: FilledButton.tonal(
                                          onPressed: _isConnecting
                                              ? null
                                              : () => _connect(
                                                    BluetoothInfo(
                                                      name: _savedDeviceInfo![
                                                              'name'] ??
                                                          'Printer',
                                                      macAdress:
                                                          _savedDeviceInfo![
                                                              'address']!,
                                                    ),
                                                  ),
                                          child: const Text('Hubungkan'),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                  ],

                                  // Daftar Perangkat Ter-pair (pemindaian perangkat baru digabung ke tombol Muat Ulang)
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Perangkat Terpasang (Paired)',
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (_isDiscovering)
                                        Text(
                                          'Memindai...',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),

                                  if (_pairedDevices.isEmpty)
                                    Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(24),
                                        child: Column(
                                          children: [
                                            Icon(
                                              Icons.print_outlined,
                                              size: 48,
                                              color: colorScheme
                                                  .onSurfaceVariant
                                                  .withValues(alpha: 0.5),
                                            ),
                                            const SizedBox(height: 10),
                                            const Text(
                                              'Belum ada printer yang ter-pair',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              'Pasangkan printer di Pengaturan Bluetooth perangkat atau tekan tombol Muat Ulang di kanan atas.',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                            const SizedBox(height: 14),
                                            OutlinedButton.icon(
                                              onPressed: () => BluetoothPlatform
                                                  .openBluetoothSettings(),
                                              icon: const Icon(
                                                Icons.settings_bluetooth,
                                              ),
                                              label: const Text(
                                                'Buka Pengaturan Bluetooth',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  else
                                    ..._pairedDevices.map((device) {
                                      final isConnected =
                                          _connectedDevice?.macAdress ==
                                              device.macAdress;
                                      return Card(
                                        margin:
                                            const EdgeInsets.only(bottom: 8),
                                        child: ListTile(
                                          leading: CircleAvatar(
                                            backgroundColor: isConnected
                                                ? Colors.green
                                                    .withValues(alpha: 0.15)
                                                : colorScheme.primary
                                                    .withValues(alpha: 0.12),
                                            child: Icon(
                                              Icons.print,
                                              color: isConnected
                                                  ? Colors.green
                                                  : colorScheme.primary,
                                            ),
                                          ),
                                          title: Text(
                                            device.name.isEmpty
                                                ? 'Perangkat Bluetooth'
                                                : device.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          subtitle: Text(device.macAdress),
                                          trailing: isConnected
                                              ? const Chip(
                                                  label: Text('Aktif'),
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                )
                                              : FilledButton.tonal(
                                                  onPressed: _isConnecting
                                                      ? null
                                                      : () => _connect(device),
                                                  child: const Text('Hubungkan'),
                                                ),
                                        ),
                                      );
                                    }),

                                  if (_discoveredDevices.isNotEmpty) ...[
                                    const SizedBox(height: 20),
                                    Text(
                                      'Perangkat Ditemukan di Sekitar',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    ..._discoveredDevices.map((d) {
                                      final name = d['name'] ?? 'Unknown';
                                      final addr = d['address'] ?? '';
                                      return Card(
                                        margin:
                                            const EdgeInsets.only(bottom: 8),
                                        child: ListTile(
                                          leading: const Icon(
                                            Icons.bluetooth_connected,
                                          ),
                                          title: Text(name),
                                          subtitle: Text(addr),
                                          trailing: TextButton(
                                            onPressed: () async {
                                              await BluetoothPlatform
                                                  .openBluetoothSettings();
                                            },
                                            child: const Text('Pasangkan'),
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
