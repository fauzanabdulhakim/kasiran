import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasiran/core/services/app_update_service.dart';
import 'package:kasiran/core/utils/responsive_helper.dart';
import 'package:kasiran/core/widgets/force_update_gate.dart';
import 'package:kasiran/features/dashboard/widgets/stat_card.dart';

void main() {
  group('ResponsiveHelper - HP Kecil hingga Tablet 7"-12"', () {
    test('Memetakan seluruh rentang perangkat ke kelas layar & navigasi yang tepat', () {
      // HP Kecil 4.7" (320dp) & HP Standar (390dp)
      expect(ResponsiveHelper.sizeClassFromWidth(320), ScreenSizeClass.compact);
      expect(ResponsiveHelper.navigationTypeForWidth(360), AdaptiveNavigationType.bottomBar);
      expect(ResponsiveHelper.useCashierSplitPane(390), isFalse);
      expect(ResponsiveHelper.productGridColumns(360), 2);

      // Tablet 7" Portrait (~600dp)
      expect(ResponsiveHelper.sizeClassFromWidth(600), ScreenSizeClass.medium);
      expect(ResponsiveHelper.navigationTypeForWidth(600), AdaptiveNavigationType.rail);
      expect(ResponsiveHelper.productGridColumns(600), 3);

      // Tablet 8"-10" (~800dp - 1024dp)
      expect(ResponsiveHelper.useCashierSplitPane(768), isTrue);
      expect(ResponsiveHelper.sizeClassFromWidth(900), ScreenSizeClass.expanded);
      expect(ResponsiveHelper.navigationTypeForWidth(900), AdaptiveNavigationType.extendedRail);
      expect(ResponsiveHelper.productGridColumns(900), 4);

      // Tablet 12"+ (1280dp)
      expect(ResponsiveHelper.sizeClassFromWidth(1280), ScreenSizeClass.large);
      expect(ResponsiveHelper.navigationTypeForWidth(1280), AdaptiveNavigationType.permanentDrawer);
      expect(ResponsiveHelper.productGridColumns(1280), 5);
    });
  });

  group('Widget Tests Nyata - ForceUpdateOverlayScreen & StatCard Responsif', () {
    testWidgets('ForceUpdateOverlayScreen menampilkan versi dan merespons tombol Update & Keluar tanpa ikon', (tester) async {
      bool updateClicked = false;
      bool exitClicked = false;
      const storeMessage =
          'Versi terbaru (1.2.9) tersedia di Google Play Store. Silakan perbarui aplikasi untuk melanjutkan.';

      await tester.pumpWidget(
        MaterialApp(
          home: ForceUpdateOverlayScreen(
            updateInfo: const AppUpdateInfo(
              currentVersion: '1.0.1',
              latestVersion: '1.2.9',
              updateRequired: true,
              message: storeMessage,
            ),
            isActionInProgress: false,
            onUpdateNow: () => updateClicked = true,
            onDeclineAndExit: () => exitClicked = true,
          ),
        ),
      );

      expect(find.text('Pembaruan Tersedia'), findsOneWidget);
      expect(find.text('Pembaruan Wajib Tersedia'), findsNothing);
      expect(find.text(storeMessage), findsNothing);
      expect(find.text('v1.0.1'), findsOneWidget);
      expect(find.text('v1.2.9'), findsOneWidget);

      final updateBtn = find.widgetWithText(
        FilledButton,
        'Update Sekarang di Play Store',
      );
      final exitBtn = find.widgetWithText(OutlinedButton, 'Keluar Aplikasi');
      expect(updateBtn, findsOneWidget);
      expect(exitBtn, findsOneWidget);
      expect(
        find.descendant(of: updateBtn, matching: find.byType(Icon)),
        findsNothing,
      );
      expect(
        find.descendant(of: exitBtn, matching: find.byType(Icon)),
        findsNothing,
      );

      await tester.tap(updateBtn);
      await tester.pump();
      expect(updateClicked, isTrue);

      await tester.tap(exitBtn);
      await tester.pump();
      expect(exitClicked, isTrue);
    });

    testWidgets('StatCard bebas RenderFlex overflow pada HP kecil 320dp dengan nominal besar', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Penjualan Hari Ini',
                      value: 'Rp 125.750.000',
                      icon: Icons.payments_outlined,
                      color: Colors.green,
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: StatCard(
                      title: 'Transaksi Hari Ini',
                      value: '1.482',
                      icon: Icons.receipt_long_outlined,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
