import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/dashboard_provider.dart';
import '../../../core/providers/inventory_provider.dart';
import '../../../core/providers/report_provider.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/services/security_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive_helper.dart';
import '../../../core/widgets/pin_verification_dialog.dart';
import '../../cashier/screens/cashier_screen.dart';
import '../../dashboard/screens/dashboard_screen.dart';
import '../../financial/screens/financial_dashboard_screen.dart';
import '../../members/screens/members_screen.dart';
import '../../products/screens/products_screen.dart';
import '../../reports/screens/reports_screen.dart';
import '../../settings/screens/settings_screen.dart';

/// Identitas tab logis yang konsisten di seluruh navigasi aplikasi
enum HomeTab {
  dashboard,
  cashier,
  products,
  reports,
  members,
  financial,
  settings,
}

class _HomeDestination {
  final HomeTab tab;
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _HomeDestination({
    required this.tab,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

/// Home Screen - Shell navigasi adaptif penuh (HP <600dp hingga Tablet 7"-12"+)
/// Dilengkapi Lazy IndexedStack dan proteksi PIN/Biometrik pada tab Keuangan
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final SecurityService _securityService = SecurityService();

  HomeTab _activeTab = HomeTab.dashboard;
  final Set<HomeTab> _mountedTabs = <HomeTab>{};
  bool _financialUnlockedThisSession = false;
  bool _isAuthenticatingFinancial = false;
  bool _isExitDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final settings = context.read<SettingsProvider>();
      settings.initialize();
      final initialTab =
          settings.showDashboard ? HomeTab.dashboard : HomeTab.cashier;
      setState(() {
        _activeTab = initialTab;
        _mountedTabs.add(initialTab);
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Kunci ulang sesi Keuangan hanya saat aplikasi benar-benar pindah ke latar belakang
    // (hindari AppLifecycleState.inactive karena dialog sistem, share sheet, dan biometrik memicunya)
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (_financialUnlockedThisSession) {
        _financialUnlockedThisSession = false;
        if (_activeTab == HomeTab.financial && mounted) {
          setState(() {
            _activeTab = HomeTab.cashier;
            _mountedTabs.add(HomeTab.cashier);
          });
        }
      }
    }
  }

  List<_HomeDestination> _buildDestinations(SettingsProvider settings) {
    final list = <_HomeDestination>[];
    if (settings.showDashboard) {
      list.add(
        const _HomeDestination(
          tab: HomeTab.dashboard,
          label: 'Dashboard',
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard,
        ),
      );
    }

    list.add(
      const _HomeDestination(
        tab: HomeTab.cashier,
        label: 'Kasir',
        icon: Icons.point_of_sale_outlined,
        selectedIcon: Icons.point_of_sale,
      ),
    );

    if (settings.showProducts) {
      list.add(
        const _HomeDestination(
          tab: HomeTab.products,
          label: 'Produk',
          icon: Icons.inventory_2_outlined,
          selectedIcon: Icons.inventory_2,
        ),
      );
    }

    if (settings.showReports) {
      list.add(
        const _HomeDestination(
          tab: HomeTab.reports,
          label: 'Laporan',
          icon: Icons.bar_chart_outlined,
          selectedIcon: Icons.bar_chart,
        ),
      );
    }

    if (settings.showMembers) {
      list.add(
        const _HomeDestination(
          tab: HomeTab.members,
          label: 'Member',
          icon: Icons.people_outlined,
          selectedIcon: Icons.people,
        ),
      );
    }

    if (settings.showFinancial) {
      list.add(
        const _HomeDestination(
          tab: HomeTab.financial,
          label: 'Keuangan',
          icon: Icons.account_balance_wallet_outlined,
          selectedIcon: Icons.account_balance_wallet,
        ),
      );
    }

    list.add(
      const _HomeDestination(
        tab: HomeTab.settings,
        label: 'Pengaturan',
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings,
      ),
    );

    return list;
  }

  /// Proteksi gerbang PIN/Biometrik sebelum masuk ke tab Keuangan
  Future<void> _selectTab(HomeTab targetTab) async {
    if (!mounted) return;

    if (targetTab == HomeTab.financial) {
      if (_isAuthenticatingFinancial) return;
      _isAuthenticatingFinancial = true;
      try {
        final pinEnabled = await _securityService.isPinEnabled();
        if (pinEnabled && !_financialUnlockedThisSession) {
          if (!mounted) return;
          final verified = await showPinVerificationDialog(
            context,
            reason: 'Verifikasi identitas untuk mengakses menu Keuangan',
            title: 'Akses Keuangan',
            subtitle: 'Masukkan 6 digit PIN untuk membuka data keuangan',
          );
          if (!mounted || !verified) return;
          _financialUnlockedThisSession = true;
        }
      } catch (_) {
        // Jangan biarkan error plugin keamanan menjatuhkan navigasi utama
        return;
      } finally {
        _isAuthenticatingFinancial = false;
      }
    } else if (_activeTab == HomeTab.financial) {
      // Saat meninggalkan tab Keuangan, kunci kembali agar tetap aman
      _financialUnlockedThisSession = false;
    }

    setState(() {
      _activeTab = targetTab;
      _mountedTabs.add(targetTab);
    });

    if (!mounted) return;
    // Segarkan provider terkait secara ringan agar antar-tab selalu sinkron
    if (targetTab == HomeTab.dashboard) {
      context.read<DashboardProvider>().loadDashboardData(silent: true);
    } else if (targetTab == HomeTab.products || targetTab == HomeTab.cashier) {
      context.read<InventoryProvider>().loadAll(silent: true);
    } else if (targetTab == HomeTab.reports) {
      context.read<ReportProvider>().loadReport(silent: true);
    }
  }

  /// Kompatibilitas callback index logis dari DashboardScreen
  void _onRequestLogicalTab(int logicalIndex) {
    final tabMap = <int, HomeTab>{
      0: HomeTab.dashboard,
      1: HomeTab.cashier,
      2: HomeTab.products,
      3: HomeTab.reports,
      4: HomeTab.members,
      5: HomeTab.financial,
      6: HomeTab.settings,
    };
    final target = tabMap[logicalIndex] ?? HomeTab.cashier;
    _selectTab(target);
  }

  Widget _buildTabPage(HomeTab tab) {
    // Lazy mount: tab yang belum pernah dibuka tidak akan menjalankan initState/DB query saat startup
    if (!_mountedTabs.contains(tab)) {
      return const SizedBox.shrink();
    }

    switch (tab) {
      case HomeTab.dashboard:
        return DashboardScreen(onRequestTabChange: _onRequestLogicalTab);
      case HomeTab.cashier:
        return const CashierScreen();
      case HomeTab.products:
        return const ProductsScreen();
      case HomeTab.reports:
        return const ReportsScreen();
      case HomeTab.members:
        return const MembersScreen();
      case HomeTab.financial:
        return const FinancialDashboardScreen();
      case HomeTab.settings:
        return const SettingsScreen();
    }
  }

  Future<void> _showMoreDestinationsSheet(
    BuildContext context,
    List<_HomeDestination> overflowDestinations,
  ) async {
    final selectedTab = await showModalBottomSheet<HomeTab>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Menu Lainnya',
                      style: Theme.of(sheetContext)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                ...overflowDestinations.map((dest) {
                  final isSelected = dest.tab == _activeTab;
                  return ListTile(
                    leading: Icon(
                      isSelected ? dest.selectedIcon : dest.icon,
                      color: isSelected
                          ? Theme.of(sheetContext).colorScheme.primary
                          : null,
                    ),
                    title: Text(
                      dest.label,
                      style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected
                            ? Theme.of(sheetContext).colorScheme.primary
                            : null,
                      ),
                    ),
                    trailing: dest.tab == HomeTab.financial
                        ? const Icon(Icons.lock_outline, size: 18)
                        : null,
                    onTap: () => Navigator.pop(sheetContext, dest.tab),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );

    if (selectedTab != null && mounted) {
      await _selectTab(selectedTab);
    }
  }

  /// Tampilkan dialog konfirmasi sebelum menutup aplikasi saat tombol kembali ditekan
  Future<void> _confirmExitApp() async {
    if (_isExitDialogOpen || !mounted) return;
    _isExitDialogOpen = true;
    try {
      final shouldExit = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Keluar Aplikasi'),
          content: const Text(
            'Apakah Anda yakin ingin keluar dari Kasiran POS?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Keluar'),
            ),
          ],
        ),
      );
      if (shouldExit == true) {
        await SystemNavigator.pop();
      }
    } finally {
      _isExitDialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmExitApp();
        }
      },
      child: Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        final destinations = _buildDestinations(settings);
        final activeExists = destinations.any((d) => d.tab == _activeTab);
        final effectiveTab = activeExists ? _activeTab : HomeTab.settings;

        if (!_mountedTabs.contains(effectiveTab)) {
          _mountedTabs.add(effectiveTab);
        }

        final activeIndex =
            destinations.indexWhere((d) => d.tab == effectiveTab);

        final bodyStack = IndexedStack(
          index: activeIndex < 0 ? 0 : activeIndex,
          children: destinations
              .map(
                (d) => KeyedSubtree(
                  key: ValueKey(d.tab),
                  child: _buildTabPage(d.tab),
                ),
              )
              .toList(),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final navType =
                ResponsiveHelper.navigationTypeForWidth(constraints.maxWidth);

            // 1. Tablet 12"+ (Large >= 1200dp): Permanent NavigationDrawer
            if (navType == AdaptiveNavigationType.permanentDrawer) {
              return Scaffold(
                body: Row(
                  children: [
                    _PermanentSideNavigation(
                      destinations: destinations,
                      selectedTab: effectiveTab,
                      storeName: settings.storeName ?? 'Kasiran POS',
                      onSelect: _selectTab,
                    ),
                    const VerticalDivider(width: 1, thickness: 1),
                    Expanded(child: bodyStack),
                  ],
                ),
              );
            }

            // 2. Tablet 7"-11" (Medium 600-839dp & Expanded 840-1199dp): NavigationRail
            if (navType == AdaptiveNavigationType.rail ||
                navType == AdaptiveNavigationType.extendedRail) {
              final isExtended = navType == AdaptiveNavigationType.extendedRail;
              return Scaffold(
                body: Row(
                  children: [
                    SafeArea(
                      right: false,
                      child: NavigationRail(
                        extended: isExtended,
                        minWidth: 72,
                        minExtendedWidth: 200,
                        selectedIndex: activeIndex < 0 ? 0 : activeIndex,
                        onDestinationSelected: (idx) =>
                            _selectTab(destinations[idx].tab),
                        labelType: isExtended
                            ? NavigationRailLabelType.none
                            : NavigationRailLabelType.all,
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const _AppBrandLogo(size: 38, borderRadius: 10),
                              if (isExtended) ...[
                                const SizedBox(width: 10),
                                const Text(
                                  'Kasiran POS',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        destinations: destinations
                            .map(
                              (d) => NavigationRailDestination(
                                icon: Icon(d.icon),
                                selectedIcon: Icon(d.selectedIcon),
                                label: Text(d.label),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const VerticalDivider(width: 1, thickness: 1),
                    Expanded(child: bodyStack),
                  ],
                ),
              );
            }

            // 3. HP (< 600dp): Material 3 NavigationBar maksimal 5 destinasi (anti overflow 320-360dp)
            final bool hasOverflow = destinations.length > 5;
            final List<_HomeDestination> primaryDestinations = hasOverflow
                ? destinations.sublist(0, 4)
                : destinations;
            final List<_HomeDestination> overflowDestinations =
                hasOverflow ? destinations.sublist(4) : const [];

            final int selectedBarIndex;
            if (!hasOverflow) {
              selectedBarIndex = activeIndex < 0 ? 0 : activeIndex;
            } else {
              final primaryIdx = primaryDestinations
                  .indexWhere((d) => d.tab == effectiveTab);
              selectedBarIndex = primaryIdx >= 0 ? primaryIdx : 4;
            }

            return Scaffold(
              body: bodyStack,
              bottomNavigationBar: NavigationBar(
                selectedIndex: selectedBarIndex,
                labelBehavior: constraints.maxWidth < 350
                    ? NavigationDestinationLabelBehavior.onlyShowSelected
                    : NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: (idx) {
                  if (hasOverflow && idx == 4) {
                    _showMoreDestinationsSheet(context, overflowDestinations);
                  } else {
                    _selectTab(primaryDestinations[idx].tab);
                  }
                },
                destinations: [
                  ...primaryDestinations.map(
                    (d) => NavigationDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: d.label,
                    ),
                  ),
                  if (hasOverflow)
                    const NavigationDestination(
                      icon: Icon(Icons.apps_outlined),
                      selectedIcon: Icon(Icons.apps),
                      label: 'Lainnya',
                    ),
                ],
              ),
            );
          },
        );
      },
      ),
    );
  }
}

/// Navigasi samping permanen untuk Tablet 12"+ (Large >= 1200dp)
class _PermanentSideNavigation extends StatelessWidget {
  final List<_HomeDestination> destinations;
  final HomeTab selectedTab;
  final String storeName;
  final ValueChanged<HomeTab> onSelect;

  const _PermanentSideNavigation({
    required this.destinations,
    required this.selectedTab,
    required this.storeName,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final activeIndicatorColor = isDark
        ? AppTheme.primaryColor.withValues(alpha: 0.28)
        : AppTheme.primaryColor.withValues(alpha: 0.12);
    final activeForegroundColor =
        isDark ? AppTheme.pureWhite : AppTheme.primaryColor;

    return Material(
      color: theme.navigationRailTheme.backgroundColor ?? theme.cardColor,
      child: SizedBox(
        width: 248,
        child: SafeArea(
          right: false,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
                  const _AppBrandLogo(size: 42, borderRadius: 12),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kasiran POS',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          storeName,
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: destinations.map((dest) {
                  final isSelected = dest.tab == selectedTab;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: ListTile(
                      selected: isSelected,
                      selectedTileColor: activeIndicatorColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: Icon(
                        isSelected ? dest.selectedIcon : dest.icon,
                        color: isSelected
                            ? activeForegroundColor
                            : colorScheme.onSurfaceVariant,
                      ),
                      title: Text(
                        dest.label,
                        style: TextStyle(
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: isSelected
                              ? activeForegroundColor
                              : colorScheme.onSurface,
                        ),
                      ),
                      trailing: dest.tab == HomeTab.financial
                          ? Icon(
                              Icons.lock_outline,
                              size: 16,
                              color: colorScheme.onSurfaceVariant,
                            )
                          : null,
                      onTap: () => onSelect(dest.tab),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

/// Logo aplikasi Kasiran POS untuk header navigasi samping di perangkat tablet
class _AppBrandLogo extends StatelessWidget {
  final double size;
  final double borderRadius;

  const _AppBrandLogo({
    required this.size,
    required this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.asset(
          'assets/images/logo.png',
          fit: BoxFit.cover,
          cacheWidth: 128,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.store_rounded,
              color: AppTheme.primaryColor,
              size: size * 0.55,
            );
          },
        ),
      ),
    );
  }
}
