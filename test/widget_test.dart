import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:peminjaman_alat_lab/main.dart';
import 'package:peminjaman_alat_lab/pages/alat/alat_page.dart';
import 'package:peminjaman_alat_lab/pages/dashboard/dashboard_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjam/peminjam_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/peminjaman_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

void main() {
  testWidgets('F1: Tema bersama aktif dan 4 tab NavigationBar dapat dipilih', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.theme?.useMaterial3, isTrue);
    expect(materialApp.theme?.colorScheme.primary, const Color(0xFF2563EB));
    expect(materialApp.theme?.colorScheme.secondary, const Color(0xFF1E40AF));
    expect(materialApp.theme?.colorScheme.surface, const Color(0xFFFFFFFF));
    expect(materialApp.theme?.colorScheme.onSurface, const Color(0xFF0F172A));
    expect(materialApp.theme?.scaffoldBackgroundColor, const Color(0xFFF8FAFC));
    expect(
      materialApp.theme?.appBarTheme.backgroundColor,
      AppTheme.primaryColor,
    );
    expect(
      materialApp.theme?.appBarTheme.foregroundColor,
      AppTheme.surfaceColor,
    );
    expect(materialApp.theme?.appBarTheme.elevation, 0);
    expect(materialApp.theme?.appBarTheme.scrolledUnderElevation, 0);
    expect(materialApp.theme?.appBarTheme.surfaceTintColor, Colors.transparent);
    expect(
      materialApp.theme?.appBarTheme.systemOverlayStyle?.statusBarColor,
      AppTheme.primaryColor,
    );
    expect(
      materialApp
          .theme
          ?.appBarTheme
          .systemOverlayStyle
          ?.statusBarIconBrightness,
      Brightness.light,
    );
    expect(
      materialApp.theme?.appBarTheme.systemOverlayStyle?.statusBarBrightness,
      Brightness.dark,
    );

    expect(find.byType(NavigationBar), findsOneWidget);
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
