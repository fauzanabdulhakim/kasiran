import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/app_update_provider.dart';
import '../services/app_update_service.dart';
import '../utils/snackbar_utils.dart';

/// Gerbang pembaruan wajib (Force Update Gate)
/// Memantau siklus hidup aplikasi dan memblokir akses jika versi baru tersedia di Play Store.
/// Apabila pengguna menolak update, aplikasi akan langsung ditutup.
class ForceUpdateGate extends StatefulWidget {
  final Widget child;

  const ForceUpdateGate({super.key, required this.child});

  @override
  State<ForceUpdateGate> createState() => _ForceUpdateGateState();
}

class _ForceUpdateGateState extends State<ForceUpdateGate>
    with WidgetsBindingObserver {
  DateTime? _lastCheckedAt;
  static const Duration _resumeCheckCooldown = Duration(minutes: 5);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _lastCheckedAt = DateTime.now();
        context.read<AppUpdateProvider>().checkForUpdate(silent: true);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Cek ulang segera jika sedang wajib update (baru kembali dari Play Store).
    // Jika tidak sedang wajib update, beri cooldown 5 menit agar tidak mengganggu saat kembali dari Kamera/Galeri.
    if (state == AppLifecycleState.resumed && mounted) {
      final provider = context.read<AppUpdateProvider>();
      final now = DateTime.now();
      final cooldownPassed = _lastCheckedAt == null ||
          now.difference(_lastCheckedAt!) >= _resumeCheckCooldown;
      if (provider.isUpdateRequired || cooldownPassed) {
        _lastCheckedAt = now;
        provider.checkForUpdate(silent: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppUpdateProvider>(
      builder: (context, updateProvider, _) {
        if (!updateProvider.isUpdateRequired) {
          return widget.child;
        }

        final info = updateProvider.updateInfo!;
        return ForceUpdateOverlayScreen(
          updateInfo: info,
          isActionInProgress: updateProvider.isActionInProgress,
          onUpdateNow: () async {
            final opened = await updateProvider.startUpdate();
            if (!opened && context.mounted) {
              SnackBarUtils.showError(
                context,
                'Tidak dapat membuka Google Play Store. Pastikan Play Store tersedia di perangkat Anda.',
              );
            }
          },
          onDeclineAndExit: () async {
            await updateProvider.declineUpdateAndCloseApp();
          },
        );
      },
    );
  }
}

/// Tampilan layar penuh pembaruan wajib yang tidak dapat di-dismiss (HP hingga Tablet 12")
class ForceUpdateOverlayScreen extends StatelessWidget {
  final AppUpdateInfo updateInfo;
  final bool isActionInProgress;
  final VoidCallback onUpdateNow;
  final VoidCallback onDeclineAndExit;

  const ForceUpdateOverlayScreen({
    super.key,
    required this.updateInfo,
    required this.isActionInProgress,
    required this.onUpdateNow,
    required this.onDeclineAndExit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        // Jika pengguna memaksa tekan tombol Back tanpa update, tutup aplikasi
        if (!didPop) {
          onDeclineAndExit();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.system_update_rounded,
                            size: 44,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Pembaruan Tersedia',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _VersionBadge(
                                label: 'Versi Saat Ini',
                                version: 'v${updateInfo.currentVersion}',
                                color: colorScheme.onSurfaceVariant,
                              ),
                              Icon(
                                Icons.arrow_forward_rounded,
                                color: colorScheme.primary,
                              ),
                              _VersionBadge(
                                label: 'Versi Terbaru',
                                version: updateInfo.latestVersion != null
                                    ? 'v${updateInfo.latestVersion}'
                                    : 'Terbaru',
                                color: colorScheme.primary,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            onPressed: isActionInProgress ? null : onUpdateNow,
                            child: Text(
                              isActionInProgress
                                  ? 'Membuka Play Store...'
                                  : 'Update Sekarang di Play Store',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton(
                            onPressed: onDeclineAndExit,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colorScheme.error,
                              side: BorderSide(
                                color: colorScheme.error.withValues(alpha: 0.5),
                              ),
                            ),
                            child: const Text('Keluar Aplikasi'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Aplikasi akan tertutup jika tidak diperbarui ke versi terbaru.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VersionBadge extends StatelessWidget {
  final String label;
  final String version;
  final Color color;

  const _VersionBadge({
    required this.label,
    required this.version,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          version,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
      ],
    );
  }
}
