import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/main.dart';
import 'package:peminjaman_alat_lab/pages/alat/alat_page.dart';
import 'package:peminjaman_alat_lab/pages/alat/form_alat_page.dart';
import 'package:peminjaman_alat_lab/pages/dashboard/dashboard_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjam/form_peminjam_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjam/peminjam_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/form_peminjaman_page.dart';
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

  testWidgets(
    'Tombol (+) docked di tengah NavigationBar bekerja kontekstual pada setiap tab',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      // 1. Pada tab Dashboard -> membuka BottomSheet 3 pilihan cepat
      await tester.tap(find.byKey(const Key('nav_center_add_button')));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Data Baru'), findsOneWidget);
      expect(find.byKey(const Key('quick_add_alat')), findsOneWidget);
      expect(find.byKey(const Key('quick_add_peminjam')), findsOneWidget);
      expect(find.byKey(const Key('quick_add_peminjaman')), findsOneWidget);

      // Tutup BottomSheet
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // 2. Pada tab Alat -> langsung membuka FormAlatPage
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Alat'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav_center_add_button')));
      await tester.pumpAndSettle();
      expect(find.byType(FormAlatPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 3. Pada tab Peminjam -> langsung membuka FormPeminjamPage
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Peminjam'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav_center_add_button')));
      await tester.pumpAndSettle();
      expect(find.byType(FormPeminjamPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 4. Pada tab Peminjaman -> langsung membuka FormPeminjamanPage
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Peminjaman'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav_center_add_button')));
      await tester.pumpAndSettle();
      expect(find.byType(FormPeminjamanPage), findsOneWidget);
    },
  );
}
