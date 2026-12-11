import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/pages/alat/alat_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_a2_alat_page.db';
  const dao = AlatDao();

  setUp(() async {
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
  });

  tearDown(() async {
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
  });

  testWidgets(
    'A2: AlatPage menampilkan empty state lalu data dari SQLite setelah muat ulang',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const AlatPage()),
      );
      await tester.pumpAndSettle();

      // Awal kosong: empty state tampil
      expect(find.text('Daftar Alat'), findsOneWidget);
      expect(find.text('Belum ada data alat'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);

      // Tambah data uji langsung melalui AlatDao pada DB uji terisolasi
      await dao.insertAlat(
        const Alat(
          kode: 'ALT-201',
          nama: 'Mikroskop Digital',
          kategori: 'Optik',
          stok: 5,
          kondisi: 'Baik',
        ),
      );
      await dao.insertAlat(
        const Alat(
          kode: 'ALT-202',
          nama: 'Power Supply DC',
          kategori: 'Elektronika',
          stok: 0,
          kondisi: 'Rusak',
        ),
      );

      // Tekan tombol Muat Ulang di AppBar
      await tester.tap(find.byTooltip('Muat Ulang'));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada data alat'), findsNothing);
      expect(find.text('ALT-201'), findsOneWidget);
      expect(find.text('Mikroskop Digital'), findsOneWidget);
      expect(find.text('Stok: 5 unit'), findsOneWidget);
      expect(find.text('Baik'), findsOneWidget);

      expect(find.text('ALT-202'), findsOneWidget);
      expect(find.text('Power Supply DC'), findsOneWidget);
      expect(find.text('Stok: 0 unit'), findsOneWidget);
      expect(find.text('Rusak'), findsOneWidget);
      expect(find.text('Stok Kosong'), findsOneWidget);
    },
  );

  testWidgets(
    'A3: Pencarian langsung pada AlatPage menyaring nama/kode dari SQLite dan menampilkan pesan hasil kosong',
    (WidgetTester tester) async {
      await dao.insertAlat(
        const Alat(
          kode: 'ALT-301',
          nama: 'Mikroskop Digital',
          kategori: 'Optik',
          stok: 5,
          kondisi: 'Baik',
        ),
      );
      await dao.insertAlat(
        const Alat(
          kode: 'ALT-302',
          nama: 'Osiloskop Dual Channel',
          kategori: 'Elektronika',
          stok: 2,
          kondisi: 'Baik',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const AlatPage()),
      );
      await tester.pumpAndSettle();

      // Cari berdasarkan nama
      await tester.enterText(find.byType(TextField), 'mikroskop');
      await tester.pumpAndSettle();
      expect(find.text('Mikroskop Digital'), findsOneWidget);
      expect(find.text('Osiloskop Dual Channel'), findsNothing);

      // Cari berdasarkan kode (case-insensitive)
      await tester.enterText(find.byType(TextField), 'alt-302');
      await tester.pumpAndSettle();
      expect(find.text('Mikroskop Digital'), findsNothing);
      expect(find.text('Osiloskop Dual Channel'), findsOneWidget);

      // Hasil kosong memiliki pesan jelas
      await tester.enterText(find.byType(TextField), 'tidak-cocok');
      await tester.pumpAndSettle();
      expect(find.text('Alat tidak ditemukan'), findsOneWidget);
      expect(
        find.text('Tidak ada alat dengan nama atau kode "tidak-cocok".'),
        findsOneWidget,
      );

      // Reset pencarian melalui tombol clear/reset mengembalikan seluruh data
      await tester.tap(find.text('Reset Pencarian'));
      await tester.pumpAndSettle();
      expect(find.text('Mikroskop Digital'), findsOneWidget);
      expect(find.text('Osiloskop Dual Channel'), findsOneWidget);
    },
  );
}
