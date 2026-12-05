import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/settings_provider.dart';
import '../../home/screens/home_screen.dart';

/// Splash Screen - Halaman pembuka aplikasi dengan warmup database & pengaturan
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.55, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.75, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    _animationController.forward();
    _warmupAndNavigate();
  }

  Future<void> _warmupAndNavigate() async {
    final settingsProvider = context.read<SettingsProvider>();

    // Jalankan warmup Settings (otomatis membuka koneksi SQLite) dan durasi minimum splash secara paralel
    await Future.wait([
      settingsProvider.initialize(),
      Future<void>.delayed(const Duration(milliseconds: 1100)),
    ]);

    if (!mounted) return;

    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
    );

    if (!mounted) return;

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const HomeScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (disableAnimations) return child;
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration:
            disableAnimations ? Duration.zero : const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    // Subtree statis dipisahkan ke parameter `child` agar tidak di-rebuild tiap frame animasi
    final splashContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 112,
          height: 112,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.cover,
              cacheWidth: 256,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.point_of_sale,
                  size: 56,
                  color: Color(0xFF246FAA),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Kasiran POS',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Kelola Bisnis Lebih Mudah',
          style: TextStyle(
            fontSize: 15,
            color: Color(0xFFFFFFFF),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 40),
        const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFFFFFF)),
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: const Color(0xFF246FAA),
      body: ColoredBox(
        color: const Color(0xFF246FAA),
        child: SafeArea(
          child: Center(
            child: disableAnimations
                ? splashContent
                : AnimatedBuilder(
                    animation: _animationController,
                    child: splashContent,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _fadeAnimation.value,
                        child: Transform.scale(
                          scale: _scaleAnimation.value,
                          child: child,
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
