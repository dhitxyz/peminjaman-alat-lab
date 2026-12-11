import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/main.dart';
import 'package:peminjaman_alat_lab/pages/alat/alat_page.dart';
import 'package:peminjaman_alat_lab/pages/dashboard/dashboard_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjam/peminjam_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/peminjaman_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('F1: Aplikasi terbuka, 4 tab dapat dipilih, tema konsisten', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.theme?.useMaterial3, isTrue);
    expect(materialApp.theme?.colorScheme.primary, AppTheme.primaryColor);
    expect(
      materialApp.theme?.scaffoldBackgroundColor,
      AppTheme.backgroundColor,
    );

    expect(find.byType(DashboardPage), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Alat'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlatPage), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Peminjam'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PeminjamPage), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Peminjaman'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PeminjamanPage), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Dashboard'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DashboardPage), findsOneWidget);
  });
}
