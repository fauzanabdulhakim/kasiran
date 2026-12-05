import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../../../core/services/security_service.dart';
import '../../../core/utils/snackbar_utils.dart';

/// Security Settings Screen - Pengaturan PIN dan Biometrik
class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  final SecurityService _securityService = SecurityService();
  
  bool _pinEnabled = false;
  bool _biometricEnabled = false;
  bool _canCheckBiometrics = false;
  bool _deviceSupported = false;
  List<BiometricType> _availableBiometrics = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSecuritySettings();
  }

  Future<void> _loadSecuritySettings() async {
    setState(() => _isLoading = true);
    
    try {
      final pinEnabled = await _securityService.isPinEnabled();
      final biometricEnabled = await _securityService.isBiometricEnabled();
      final canCheck = await _securityService.canCheckBiometrics();
      final deviceSupported = await _securityService.isDeviceSupported();
      final availableBiometrics = await _securityService.getAvailableBiometrics();

      setState(() {
        _pinEnabled = pinEnabled;
        _biometricEnabled = biometricEnabled;
        _canCheckBiometrics = canCheck;
        _deviceSupported = deviceSupported;
        _availableBiometrics = availableBiometrics;
      });
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, 'Error: $e');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _showSetPinDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SetPinDialog(securityService: _securityService),
    );

    if (result == true) {
      _loadSecuritySettings();
      if (mounted) {
        SnackBarUtils.showSuccess(context, 'PIN berhasil diatur');
      }
    }
  }

  Future<void> _showVerifyPinDialog({
    required VoidCallback onSuccess,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _VerifyPinDialog(securityService: _securityService),
    );

    if (result == true) {
      onSuccess();
    }
  }

  Future<void> _togglePin(bool value) async {
    if (value) {
      // Enable PIN
      await _showSetPinDialog();
    } else {
      // Disable PIN
      _showVerifyPinDialog(onSuccess: () async {
        try {
          await _securityService.disablePin();
          _loadSecuritySettings();
          if (mounted) {
            SnackBarUtils.showSuccess(
              context,
              'PIN berhasil dinonaktifkan. Biometrik juga dinonaktifkan.',
            );
          }
        } catch (e) {
          if (mounted) {
            SnackBarUtils.showError(context, 'Error: $e');
          }
        }
      });
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (!_pinEnabled) {
      SnackBarUtils.showWarning(
        context,
        'PIN harus diaktifkan terlebih dahulu',
      );
      return;
    }

    if (value) {
      // Enable Biometric
      
      // Check device support terlebih dahulu
      if (!_deviceSupported) {
        SnackBarUtils.showWarning(
          context,
          'Device Anda tidak mendukung biometrik. Fitur ini hanya tersedia di Android/iOS dengan hardware biometric.',
        );
        return;
      }

      if (!_canCheckBiometrics) {
        SnackBarUtils.showWarning(
          context,
          'Biometrik tidak dapat digunakan di device ini.',
        );
        return;
      }

      if (_availableBiometrics.isEmpty) {
        SnackBarUtils.showWarning(
          context,
          'Tidak ada biometrik yang terdaftar di device Anda. Silakan daftarkan sidik jari Anda di pengaturan device terlebih dahulu.',
        );
        return;
      }

      // Show loading
      if (mounted) {
        SnackBarUtils.showInfo(
          context,
          'Silakan verifikasi sidik jari Anda...',
        );
      }

      // Verify dengan biometrik untuk memastikan user sudah mendaftar
      try {
        final authenticated = await _securityService.authenticateWithBiometrics(
          reason: 'Verifikasi sidik jari untuk mengaktifkan biometrik',
        );

        if (authenticated) {
          try {
            await _securityService.enableBiometric();
            _loadSecuritySettings();
            if (mounted) {
              SnackBarUtils.showSuccess(context, 'Biometrik berhasil diaktifkan');
            }
          } catch (e) {
            if (mounted) {
              SnackBarUtils.showError(context, 'Error: $e');
            }
          }
        } else {
          if (mounted) {
            SnackBarUtils.showWarning(
              context,
              'Verifikasi biometrik dibatalkan atau gagal. Pastikan sidik jari Anda terdaftar di device.',
            );
          }
        }
      } catch (e) {
        if (mounted) {
          SnackBarUtils.showError(
            context,
            'Error saat verifikasi biometrik: $e',
          );
        }
      }
    } else {
      // Nonaktifkan biometrik hanya setelah verifikasi PIN
      _showVerifyPinDialog(onSuccess: () async {
        try {
          await _securityService.disableBiometric();
          _loadSecuritySettings();
          if (mounted) {
            SnackBarUtils.showSuccess(
              context,
              'Biometrik berhasil dinonaktifkan',
            );
          }
        } catch (e) {
          if (mounted) {
            SnackBarUtils.showError(context, 'Error: $e');
          }
        }
      });
    }
  }

  String _getBiometricTypeText() {
    if (_availableBiometrics.isEmpty) {
      return 'Tidak ada biometrik terdaftar';
    }
    
    final types = _availableBiometrics.map((type) {
      switch (type) {
        case BiometricType.fingerprint:
          return 'Sidik Jari';
        case BiometricType.face:
          return 'Wajah';
        case BiometricType.iris:
          return 'Iris';
        default:
          return 'Biometrik';
      }
    }).join(', ');
    
    return types;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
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
                              'Keamanan',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      // Info Card solid tegas tanpa pastel
                      Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(
                            color: Color(0xFF246FAA),
                            width: 1.5,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline,
                                color: Color(0xFF246FAA),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Amankan halaman keuangan Anda dengan PIN terenkripsi dan/atau Biometrik',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                const SizedBox(height: 24),

                // PIN Setting
                Card(
                  child: SwitchListTile(
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.pin, color: Colors.green),
                    ),
                    title: const Text(
                      'Aktifkan PIN',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      _pinEnabled
                          ? 'PIN aktif - Halaman keuangan terlindungi'
                          : 'Atur PIN 6 digit untuk mengamankan halaman keuangan',
                    ),
                    value: _pinEnabled,
                    onChanged: _togglePin,
                  ),
                ),

                if (_pinEnabled) ...[
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.edit, color: Colors.orange),
                      ),
                      title: const Text('Ubah PIN'),
                      subtitle: const Text('Ganti PIN keamanan Anda'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        _showVerifyPinDialog(onSuccess: () {
                          _showSetPinDialog();
                        });
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Biometric Setting
                Card(
                  child: SwitchListTile(
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.purple.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.fingerprint, color: Colors.purple),
                    ),
                    title: const Text(
                      'Aktifkan Biometrik',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      _biometricEnabled
                          ? 'Biometrik aktif - Gunakan ${_getBiometricTypeText()}'
                          : !_pinEnabled
                              ? 'Aktifkan PIN terlebih dahulu'
                              : !_deviceSupported
                                  ? 'Device tidak support biometrik'
                                  : _availableBiometrics.isEmpty
                                      ? 'Daftarkan sidik jari di pengaturan device'
                                      : 'Gunakan biometrik untuk akses cepat',
                    ),
                    value: _biometricEnabled,
                    onChanged: _pinEnabled && _deviceSupported
                        ? _toggleBiometric
                        : null,
                  ),
                ),

                const SizedBox(height: 16),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: _deviceSupported
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFFD97706),
                      width: 1.5,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _deviceSupported ? Icons.check_circle : Icons.info_outline,
                              color: _deviceSupported
                                  ? const Color(0xFF2E7D32)
                                  : const Color(0xFFD97706),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Status Biometrik',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow(
                          'Device Support',
                          _deviceSupported ? 'Ya' : 'Tidak',
                        ),
                        _buildInfoRow(
                          'Dapat Menggunakan',
                          _canCheckBiometrics ? 'Ya' : 'Tidak',
                        ),
                        _buildInfoRow(
                          'Biometrik Tersedia',
                          _getBiometricTypeText(),
                        ),
                        if (!_deviceSupported) ...[
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 8),
                          Text(
                            'Biometrik tidak tersedia di perangkat ini. Gunakan perangkat Android/iOS dengan sensor sidik jari atau pengenalan wajah.',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Tips Keamanan solid tegas tanpa pastel
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(
                      color: Color(0xFFD97706),
                      width: 1.5,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.lightbulb_outline,
                              color: Color(0xFFD97706),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Tips Keamanan',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildTipText('• PIN disimpan terenkripsi untuk mengamankan tab Keuangan'),
                        _buildTipText('• Biometrik memerlukan PIN aktif terlebih dahulu'),
                        _buildTipText('• Salah PIN 5 kali berturut-turut akan mengunci sementara'),
                        _buildTipText('• Nonaktifkan PIN akan otomatis menonaktifkan biometrik'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
                ),
              ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipText(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: Colors.amber.shade900,
        ),
      ),
    );
  }
}

/// Dialog pengaturan PIN berbasis StatefulWidget agar controller aman dari dispose dini
class _SetPinDialog extends StatefulWidget {
  final SecurityService securityService;

  const _SetPinDialog({required this.securityService});

  @override
  State<_SetPinDialog> createState() => _SetPinDialogState();
}

class _SetPinDialogState extends State<_SetPinDialog> {
  final _formKey = GlobalKey<FormState>();
  final _pin1Controller = TextEditingController();
  final _pin2Controller = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _pin1Controller.dispose();
    _pin2Controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await widget.securityService.setPin(_pin1Controller.text);
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        SnackBarUtils.showError(context, 'Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Atur PIN'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Buat PIN 6 digit untuk mengamankan halaman keuangan',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pin1Controller,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                autofocus: true,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'PIN (6 digit)',
                  hintText: '******',
                  counterText: '',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'PIN tidak boleh kosong';
                  }
                  if (!widget.securityService.validatePinFormat(value)) {
                    return 'PIN harus 6 digit angka';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pin2Controller,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Konfirmasi PIN',
                  hintText: '******',
                  counterText: '',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Konfirmasi PIN tidak boleh kosong';
                  }
                  if (value != _pin1Controller.text) {
                    return 'PIN tidak cocok';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

/// Dialog verifikasi PIN berbasis StatefulWidget agar controller aman dari dispose dini
class _VerifyPinDialog extends StatefulWidget {
  final SecurityService securityService;

  const _VerifyPinDialog({required this.securityService});

  @override
  State<_VerifyPinDialog> createState() => _VerifyPinDialogState();
}

class _VerifyPinDialogState extends State<_VerifyPinDialog> {
  final _pinController = TextEditingController();
  bool _isVerifying = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_isVerifying) return;
    setState(() => _isVerifying = true);
    try {
      final res = await widget.securityService.verifyPinDetailed(
        _pinController.text,
      );
      if (!mounted) return;
      if (res.isValid) {
        Navigator.pop(context, true);
      } else {
        setState(() => _isVerifying = false);
        final msg = res.isLockedOut
            ? 'Terlalu banyak percobaan. Tunggu ${res.remainingLockoutSeconds} detik.'
            : 'PIN salah';
        SnackBarUtils.showError(context, msg);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isVerifying = false);
        SnackBarUtils.showError(context, 'Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Verifikasi PIN'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Masukkan PIN Anda untuk melanjutkan'),
            const SizedBox(height: 16),
            TextField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'PIN',
                hintText: '******',
                counterText: '',
              ),
              autofocus: true,
              onSubmitted: (_) => _verify(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isVerifying ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isVerifying ? null : _verify,
          child: const Text('Verifikasi'),
        ),
      ],
    );
  }
}
