import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

const MethodChannel _soundChannel = MethodChannel('kasiran/sound');

/// Widget pemindai Barcode/QR (mobile_scanner 7.x) dengan manajemen lifecycle kamera,
/// kotak scan proporsional lintas HP/Tablet, switch kamera, dan errorBuilder pemulihan izin
class BarcodeScannerView extends StatefulWidget {
  const BarcodeScannerView({
    super.key,
    required this.onDetect,
    this.overlayColor,
  });

  final void Function(String code) onDetect;
  final Color? overlayColor;

  @override
  State<BarcodeScannerView> createState() => _BarcodeScannerViewState();
}

class _BarcodeScannerViewState extends State<BarcodeScannerView>
    with WidgetsBindingObserver {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  String? _lastCode;
  DateTime? _lastTime;
  bool _torchOn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_controller.value.hasCameraPermission) return;

    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(_controller.start());
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        unawaited(_controller.stop());
        break;
    }
  }

  Future<void> _handleDetection(BarcodeCapture capture) async {
    final now = DateTime.now();
    for (final b in capture.barcodes) {
      final raw = b.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      // Throttle 700ms agar satu barcode tidak terbaca berulang kali sekaligus
      if (_lastCode == raw &&
          _lastTime != null &&
          now.difference(_lastTime!).inMilliseconds < 700) {
        continue;
      }
      _lastCode = raw;
      _lastTime = now;

      HapticFeedback.mediumImpact();
      try {
        await _soundChannel.invokeMethod('beep');
      } catch (_) {
        SystemSound.play(SystemSoundType.click);
      }
      widget.onDetect(raw);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double height = constraints.maxHeight;

        // Clamp kotak scan terhadap lebar & tinggi agar aman di HP landscape maupun Tablet 12"
        final double boxWidth =
            math.min(width * 0.72, 340.0).clamp(180.0, width).toDouble();
        final double boxHeight = math
            .min(height * 0.45, boxWidth * 0.65)
            .clamp(120.0, height)
            .toDouble();

        final scanRect = Rect.fromCenter(
          center: Offset(width / 2, height / 2),
          width: boxWidth,
          height: boxHeight,
        );

        return Stack(
          children: [
            Positioned.fill(
              child: MobileScanner(
                controller: _controller,
                scanWindow: scanRect,
                onDetect: _handleDetection,
                errorBuilder: (context, error) {
                  return Container(
                    color: const Color(0xFF000000),
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.videocam_off_outlined,
                            color: Color(0xFFFFFFFF),
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Kamera tidak dapat diakses',
                            style: TextStyle(
                              color: Color(0xFFFFFFFF),
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            error.errorDetails?.message ??
                                'Pastikan izin kamera telah diberikan pada pengaturan perangkat.',
                            style: const TextStyle(
                              color: Color(0xFFFFFFFF),
                              fontSize: 13,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () => openAppSettings(),
                            icon: const Icon(Icons.settings),
                            label: const Text('Buka Pengaturan Izin'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Overlay gelap tipis
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  color: (widget.overlayColor ?? Colors.black)
                      .withValues(alpha: 0.25),
                ),
              ),
            ),

            // Bingkai area scan proporsional
            Center(
              child: Container(
                width: boxWidth,
                height: boxHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white, width: 2.5),
                  color: Colors.transparent,
                ),
              ),
            ),

            // Kontrol Flash & Switch Kamera dalam SafeArea
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _ScannerActionButton(
                      icon: _torchOn ? Icons.flash_on : Icons.flash_off,
                      tooltip: 'Nyalakan / Matikan Flash',
                      onPressed: () async {
                        try {
                          await _controller.toggleTorch();
                          if (mounted) {
                            setState(() => _torchOn = !_torchOn);
                          }
                        } catch (_) {}
                      },
                    ),
                    _ScannerActionButton(
                      icon: Icons.cameraswitch_outlined,
                      tooltip: 'Ganti Kamera',
                      onPressed: () async {
                        try {
                          await _controller.switchCamera();
                        } catch (_) {}
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ScannerActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _ScannerActionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF000000).withValues(alpha: 0.7),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, color: const Color(0xFFFFFFFF)),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }
}
