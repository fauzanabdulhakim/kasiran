import 'package:material_ui/material_ui.dart';

/// Custom SnackBar Utility
/// Provides consistent and attractive snackbar notifications across the app
class SnackBarUtils {
  /// Show success message
  static void showSuccess(BuildContext context, String message) {
    _showCustomSnackBar(
      context,
      message: message,
      icon: Icons.check_circle,
      backgroundColor: Colors.green,
      iconColor: Colors.white,
    );
  }

  /// Show error message
  static void showError(BuildContext context, String message) {
    _showCustomSnackBar(
      context,
      message: message,
      icon: Icons.error,
      backgroundColor: Colors.red,
      iconColor: Colors.white,
    );
  }

  /// Show warning message
  static void showWarning(BuildContext context, String message) {
    _showCustomSnackBar(
      context,
      message: message,
      icon: Icons.warning,
      backgroundColor: Colors.orange,
      iconColor: Colors.white,
    );
  }

  /// Show info message
  static void showInfo(BuildContext context, String message) {
    _showCustomSnackBar(
      context,
      message: message,
      icon: Icons.info,
      backgroundColor: Colors.blue,
      iconColor: Colors.white,
    );
  }

  /// Show coming soon message
  static void showComingSoon(BuildContext context, String feature) {
    _showCustomSnackBar(
      context,
      message: 'Fitur $feature akan segera hadir',
      icon: Icons.access_time,
      backgroundColor: Colors.purple,
      iconColor: Colors.white,
    );
  }

  /// Internal method to show custom snackbar
  static void _showCustomSnackBar(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color backgroundColor,
    required Color iconColor,
    Duration duration = const Duration(seconds: 3),
  }) {
    // Safety check: ensure context is still mounted
    if (!context.mounted) return;
    
    try {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor:
              isDark ? backgroundColor.withValues(alpha: 0.9) : backgroundColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          duration: duration,
        ),
      );
    } catch (e) {
      // Silently catch any errors to prevent crashes
      debugPrint('SnackBar error: $e');
    }
  }

  /// Show loading snackbar (without auto-dismiss)
  static void showLoading(BuildContext context, String message) {
    // Safety check: ensure context is still mounted
    if (!context.mounted) return;
    
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.grey.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          duration: const Duration(days: 1), // Won't auto-dismiss
        ),
      );
    } catch (e) {
      // Silently catch any errors to prevent crashes
      debugPrint('SnackBar loading error: $e');
    }
  }

  /// Hide current snackbar
  static void hide(BuildContext context) {
    // Safety check: ensure context is still mounted
    if (!context.mounted) return;
    
    try {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
    } catch (e) {
      // Silently catch any errors to prevent crashes
      debugPrint('SnackBar hide error: $e');
    }
  }
}
