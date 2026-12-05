import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'core/providers/app_update_provider.dart';
import 'core/providers/customer_provider.dart';
import 'core/providers/dashboard_provider.dart';
import 'core/providers/financial_provider.dart';
import 'core/providers/inventory_provider.dart';
import 'core/providers/report_provider.dart';
import 'core/providers/settings_provider.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/force_update_gate.dart';
import 'features/onboarding/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Tangani error global hanya mencetak stack trace detail saat mode debug
  FlutterError.onError = (FlutterErrorDetails details) {
    if (kDebugMode) {
      FlutterError.dumpErrorToConsole(details);
    }
  };
  ui.PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    if (kDebugMode) {
      debugPrint('UNCAUGHT PLATFORM ERROR: $error\n$stack');
    }
    return true;
  };

  // Inisialisasi format tanggal lokal Indonesia
  await initializeDateFormatting('id_ID', null);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => AppUpdateProvider()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => ReportProvider()),
        ChangeNotifierProvider(create: (_) => CustomerProvider()),
        ChangeNotifierProvider(create: (_) => FinancialProvider()),
      ],
      // Gunakan Selector agar MaterialApp hanya rebuild saat themeMode berubah (bukan setiap setting toko)
      child: Selector<SettingsProvider, String>(
        selector: (_, provider) => provider.themeMode,
        builder: (context, themeMode, _) {
          return MaterialApp(
            title: 'Kasiran POS',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode:
                themeMode == 'dark' ? ThemeMode.dark : ThemeMode.light,
            home: const ForceUpdateGate(
              child: SplashScreen(),
            ),
          );
        },
      ),
    );
  }
}
