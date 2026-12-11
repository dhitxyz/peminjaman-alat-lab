import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/main.dart';
import 'package:peminjaman_alat_lab/pages/alat/alat_page.dart';
import 'package:peminjaman_alat_lab/pages/dashboard/dashboard_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjam/peminjam_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/peminjaman_page.dart';

void main() {
  testWidgets(
    'D2: Berpindah tab dan mengetuk ulang tab aktif membuat instance baru agar halaman selalu refresh',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      final initialDashboardKey = tester
          .widget<DashboardPage>(find.byType(DashboardPage))
          .key;
      expect(initialDashboardKey, const ValueKey<String>('tab_0_0'));

      // Ketuk ulang tab Dashboard aktif -> token refresh naik & widget remount
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Dashboard'),
        ),
      );
      await tester.pumpAndSettle();
      final retappedDashboardKey = tester
          .widget<DashboardPage>(find.byType(DashboardPage))
          .key;
      expect(retappedDashboardKey, const ValueKey<String>('tab_0_1'));
      expect(retappedDashboardKey, isNot(initialDashboardKey));

      // Berpindah melalui semua tab lalu kembali ke Dashboard -> selalu key baru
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
      final returnedDashboardKey = tester
          .widget<DashboardPage>(find.byType(DashboardPage))
          .key;
      expect(returnedDashboardKey, const ValueKey<String>('tab_0_5'));
    },
  );
}
