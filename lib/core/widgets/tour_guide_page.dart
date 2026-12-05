import 'package:material_ui/material_ui.dart';

/// TourGuidePage - Widget pembungkus untuk tour guide
///
/// Tour guide sementara dinonaktifkan karena menyebabkan crash
/// saat aplikasi pertama dibuka. Widget ini hanya mengembalikan child
/// tanpa fungsionalitas tour guide sampai masalah diselesaikan.
class TourGuidePage extends StatelessWidget {
  final String pageId;
  final List<GlobalKey> steps;
  final Widget child;
  final bool isActive;
  final Duration startDelay;

  const TourGuidePage({
    super.key,
    required this.pageId,
    required this.steps,
    required this.child,
    this.isActive = true,
    this.startDelay = const Duration(milliseconds: 500),
  });

  @override
  Widget build(BuildContext context) {
    // Tour guide dinonaktifkan sementara - hanya return child
    return child;
  }
}
