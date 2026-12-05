import 'package:material_ui/material_ui.dart';

/// Kelas ukuran layar standar Material Design 3
/// Mencakup seluruh perangkat dari HP kecil (<360dp) hingga Tablet 7"-12"+ (Portrait & Landscape)
enum ScreenSizeClass {
  /// HP Portrait (< 600dp): iPhone SE, HP 5"-6.7"
  compact,

  /// Tablet 7"-8" Portrait/Landscape, Tablet 10" Portrait, HP Landscape (600dp - 839dp)
  medium,

  /// Tablet 10"-11" Landscape, Foldable terbuka lebar (840dp - 1199dp)
  expanded,

  /// Tablet 12"-13" Landscape (Galaxy Tab S Ultra / iPad Pro 12.9") & Desktop (>= 1200dp)
  large,
}

/// Jenis navigasi adaptif berdasarkan kelas lebar layar
enum AdaptiveNavigationType {
  bottomBar,
  rail,
  extendedRail,
  permanentDrawer,
}

/// Utilitas responsivitas terpusat untuk HP segala ukuran & Tablet 7"-12"
class ResponsiveHelper {
  ResponsiveHelper._();

  static const double smallPhoneBreakpoint = 360;
  static const double mediumBreakpoint = 600;
  static const double expandedBreakpoint = 840;
  static const double largeBreakpoint = 1200;

  /// Tentukan kelas layar dari lebar logis (dp)
  static ScreenSizeClass sizeClassFromWidth(double width) {
    if (width >= largeBreakpoint) return ScreenSizeClass.large;
    if (width >= expandedBreakpoint) return ScreenSizeClass.expanded;
    if (width >= mediumBreakpoint) return ScreenSizeClass.medium;
    return ScreenSizeClass.compact;
  }

  static ScreenSizeClass of(BuildContext context) {
    return sizeClassFromWidth(MediaQuery.sizeOf(context).width);
  }

  static bool isSmallPhone(double width) => width < smallPhoneBreakpoint;
  static bool isCompact(double width) => width < mediumBreakpoint;
  static bool isMedium(double width) =>
      width >= mediumBreakpoint && width < expandedBreakpoint;
  static bool isExpanded(double width) =>
      width >= expandedBreakpoint && width < largeBreakpoint;
  static bool isLarge(double width) => width >= largeBreakpoint;
  static bool isTabletOrLarger(double width) => width >= mediumBreakpoint;

  /// Navigasi adaptif:
  /// - < 600dp (HP): NavigationBar bawah (maks 5 item + sheet "Lainnya" bila lebih)
  /// - 600-839dp (Tablet 7"-8" & 10" portrait): NavigationRail ringkas
  /// - 840-1199dp (Tablet 10"-11" landscape): NavigationRail dengan label
  /// - >= 1200dp (Tablet 12"+ landscape): Permanent NavigationDrawer / Extended Rail
  static AdaptiveNavigationType navigationTypeForWidth(double width) {
    if (width >= largeBreakpoint) return AdaptiveNavigationType.permanentDrawer;
    if (width >= expandedBreakpoint) return AdaptiveNavigationType.extendedRail;
    if (width >= mediumBreakpoint) return AdaptiveNavigationType.rail;
    return AdaptiveNavigationType.bottomBar;
  }

  /// Apakah layar Kasir harus menampilkan mode Split-Pane (Produk kiri + Keranjang kanan)
  /// Aktif mulai Tablet 7"-8" landscape / Tablet 10" portrait (>= 720dp)
  static bool useCashierSplitPane(double contentWidth) => contentWidth >= 720;

  /// Lebar panel keranjang pada mode Split-Pane Kasir Tablet (7"-12")
  static double cashierCartPaneWidth(double contentWidth) {
    if (contentWidth >= 1100) return 390;
    if (contentWidth >= 900) return 350;
    return 310;
  }

  /// Jumlah kolom grid produk adaptif berdasarkan lebar area konten (bukan lebar jendela penuh!)
  static int productGridColumns(double contentWidth) {
    if (contentWidth >= 1100) return 5;
    if (contentWidth >= 840) return 4;
    if (contentWidth >= 560) return 3;
    return 2;
  }

  /// Jumlah kolom grid statistik (Dashboard / Laporan / Keuangan)
  static int statsGridColumns(double contentWidth) {
    if (contentWidth >= 900) return 4;
    if (contentWidth >= 600) return 3;
    return 2;
  }

  /// Padding horizontal adaptif
  static double horizontalPadding(double width) {
    if (width >= largeBreakpoint) return 28;
    if (width >= expandedBreakpoint) return 24;
    if (width >= mediumBreakpoint) return 20;
    return width < smallPhoneBreakpoint ? 12 : 16;
  }

  /// Lebar maksimal form/dialog agar tidak melar berlebihan di tablet 10"-12"
  static double maxFormWidth(double width) {
    if (width >= expandedBreakpoint) return 720;
    if (width >= mediumBreakpoint) return 640;
    return width;
  }

  /// Lebar gambar kartu mode List secara proporsional agar aman di HP 320-360dp
  static double listItemImageWidth(double contentWidth) {
    if (contentWidth >= 900) return 150;
    if (contentWidth >= 600) return 130;
    if (contentWidth < smallPhoneBreakpoint) return 96;
    return 112;
  }
}
