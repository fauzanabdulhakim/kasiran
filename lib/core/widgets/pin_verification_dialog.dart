import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../services/security_service.dart';

/// Dialog untuk verifikasi PIN saat mengakses halaman atau pengaturan sensitif
class PinVerificationDialog extends StatefulWidget {
  final String title;
  final String subtitle;

  const PinVerificationDialog({
    super.key,
    this.title = 'Masukkan PIN',
    this.subtitle = 'Masukkan 6 digit PIN untuk melanjutkan',
  });

  @override
  State<PinVerificationDialog> createState() => _PinVerificationDialogState();
}

class _PinVerificationDialogState extends State<PinVerificationDialog>
    with SingleTickerProviderStateMixin {
  final SecurityService _securityService = SecurityService();
  final TextEditingController _pinController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  late AnimationController _shakeController;

  bool _isVerifying = false;
  String _errorText = '';
  int _lockoutSeconds = 0;
  Timer? _lockoutTimer;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    );

    _pinController.clear();
    _pinController.addListener(_onPinChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _checkExistingLockout();
      if (mounted && _lockoutSeconds == 0 && !_focusNode.hasFocus) {
        _focusNode.requestFocus();
      }
    });
  }

  Future<void> _checkExistingLockout() async {
    final remaining = await _securityService.getRemainingLockoutSeconds();
    if (remaining > 0 && mounted) {
      _startLockoutCountdown(remaining);
    }
  }

  void _startLockoutCountdown(int seconds) {
    _lockoutTimer?.cancel();
    setState(() {
      _lockoutSeconds = seconds;
      _errorText = 'Terlalu banyak percobaan gagal. Coba lagi dalam $_lockoutSeconds detik.';
    });
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_lockoutSeconds <= 1) {
        timer.cancel();
        setState(() {
          _lockoutSeconds = 0;
          _errorText = '';
        });
        _focusNode.requestFocus();
      } else {
        setState(() {
          _lockoutSeconds--;
          _errorText =
              'Terlalu banyak percobaan gagal. Coba lagi dalam $_lockoutSeconds detik.';
        });
      }
    });
  }

  Future<void> _showKeyboard() async {
    try {
      await SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    } catch (_) {
      // Abaikan jika platform IME menolak permintaan eksplisit
    }
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _shakeController.dispose();
    _pinController.removeListener(_onPinChanged);
    _pinController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _verifyPin() async {
    if (_lockoutSeconds > 0 || _isVerifying) return;
    if (_pinController.text.length != 6) {
      setState(() {
        _errorText = 'PIN harus 6 digit angka';
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorText = '';
    });

    try {
      final result = await _securityService.verifyPinDetailed(_pinController.text);

      if (!mounted) return;
      if (result.isValid) {
        FocusScope.of(context).unfocus();
        Navigator.pop(context, true);
        return;
      }

      HapticFeedback.vibrate();
      final disableAnimations = MediaQuery.disableAnimationsOf(context);
      if (!disableAnimations) {
        _shakeController.forward(from: 0);
      }

      if (result.isLockedOut) {
        setState(() => _isVerifying = false);
        _pinController.clear();
        _startLockoutCountdown(result.remainingLockoutSeconds);
        return;
      }

      final remainingAttempts =
          result.maxAttemptsBeforeLockout - result.failedAttempts;
      setState(() {
        _errorText = 'PIN salah. Sisa $remainingAttempts percobaan lagi.';
        _isVerifying = false;
      });

      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) {
          _pinController.clear();
          _focusNode.requestFocus();
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorText = 'Terjadi kesalahan verifikasi PIN';
          _isVerifying = false;
        });
        _pinController.clear();
        _focusNode.requestFocus();
      }
    }
  }

  void _onPinChanged() {
    if (_lockoutSeconds > 0) {
      if (_pinController.text.isNotEmpty) {
        _pinController.clear();
      }
      return;
    }

    final value = _pinController.text;
    setState(() {
      if (_errorText.isNotEmpty) {
        _errorText = '';
      }
    });

    if (value.length == 6) {
      _verifyPin();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return PopScope(
      canPop: !_isVerifying,
      child: AlertDialog(
        constraints: const BoxConstraints(maxWidth: 400),
        title: Row(
          children: [
            Icon(Icons.lock_outline, color: colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.subtitle,
                style: TextStyle(
                  fontSize: 14,
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              // Animasi getar sinusoidal bolak-balik mulus
              AnimatedBuilder(
                animation: _shakeController,
                builder: (context, child) {
                  final double offsetX = disableAnimations
                      ? 0
                      : math.sin(_shakeController.value * math.pi * 6) *
                          10 *
                          (1 - _shakeController.value);
                  return Transform.translate(
                    offset: Offset(offsetX, 0),
                    child: child,
                  );
                },
                child: Semantics(
                  label: 'Input 6 digit PIN keamanan',
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      GestureDetector(
                        onTap: _lockoutSeconds == 0
                            ? () {
                                _focusNode.requestFocus();
                                _showKeyboard();
                              }
                            : null,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _PinDotsDisplay(
                            pinLength: _pinController.text.length,
                            hasError: _errorText.isNotEmpty,
                            isLockedOut: _lockoutSeconds > 0,
                          ),
                        ),
                      ),
                      // TextField transparan seluas area PIN agar IME Android/Samsung selalu memiliki target layout valid
                      Positioned.fill(
                        child: Opacity(
                          opacity: 0,
                          child: TextField(
                            controller: _pinController,
                            focusNode: _focusNode,
                            enabled: _lockoutSeconds == 0 && !_isVerifying,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            autofocus: true,
                            enableInteractiveSelection: false,
                            showCursor: false,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              counterText: '',
                              contentPadding: EdgeInsets.zero,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_errorText.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _errorText,
                  style: TextStyle(
                    color: colorScheme.error,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              if (_isVerifying) ...[
                const SizedBox(height: 16),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isVerifying
                ? null
                : () {
                    FocusScope.of(context).unfocus();
                    Navigator.pop(context, false);
                  },
            child: const Text('Batal'),
          ),
        ],
      ),
    );
  }
}

/// Tampilan 6 kotak PIN yang ramah Light & Dark Mode
class _PinDotsDisplay extends StatelessWidget {
  final int pinLength;
  final bool hasError;
  final bool isLockedOut;

  const _PinDotsDisplay({
    required this.pinLength,
    this.hasError = false,
    this.isLockedOut = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(6, (index) {
        final bool isFilled = index < pinLength;
        final bool isActive = !isLockedOut && index == pinLength;

        final Color fillColor = hasError
            ? colorScheme.error.withValues(alpha: isDark ? 0.2 : 0.08)
            : isFilled
                ? colorScheme.primary.withValues(alpha: isDark ? 0.18 : 0.07)
                : (isDark ? const Color(0xFF2C2C2C) : colorScheme.surface);

        final Color borderColor = hasError
            ? colorScheme.error
            : isActive
                ? colorScheme.primary
                : colorScheme.outlineVariant;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3.0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 38,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: borderColor,
                width: isActive ? 2 : 1.4,
              ),
              color: fillColor,
            ),
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 140),
                child: isFilled
                    ? Container(
                        key: ValueKey('$index-filled'),
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: hasError
                              ? colorScheme.error
                              : colorScheme.onSurface,
                        ),
                      )
                    : const SizedBox.shrink(key: ValueKey('empty')),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Tampilkan dialog verifikasi PIN (dengan prioritas biometrik jika diaktifkan)
Future<bool> showPinVerificationDialog(
  BuildContext context, {
  String reason = 'Verifikasi untuk mengakses halaman keuangan',
  String title = 'Masukkan PIN',
  String subtitle = 'Masukkan 6 digit PIN untuk melanjutkan',
}) async {
  final securityService = SecurityService();

  final pinEnabled = await securityService.isPinEnabled();
  if (!pinEnabled) {
    return true;
  }

  final biometricEnabled = await securityService.isBiometricEnabled();
  if (biometricEnabled) {
    final canUseBiometric = await securityService.canCheckBiometrics();
    if (canUseBiometric) {
      final authenticated = await securityService.authenticateWithBiometrics(
        reason: reason,
      );
      if (authenticated) {
        return true;
      }
    }
  }

  if (context.mounted) {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PinVerificationDialog(
        title: title,
        subtitle: subtitle,
      ),
    );
    return result ?? false;
  }

  return false;
}
