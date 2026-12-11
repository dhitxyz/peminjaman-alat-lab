import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/database/peminjaman_dao.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/models/peminjaman.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/peminjaman_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';
import 'package:peminjaman_alat_lab/widgets/status_badge.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_c2_peminjaman_page.db';
  const alatDao = AlatDao();
  const peminjamDao = PeminjamDao();
  const peminjamanDao = PeminjamanDao();

  setUp(() async {
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
  });

  tearDown(() async {
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
  });

  testWidgets(
    'C2: PeminjamanPage menampilkan empty state lalu data JOIN, status, dan tanggal dari SQLite',
    (WidgetTester tester) async {
      // 1. Database kosong -> tampil empty state
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PeminjamanPage(hariIni: DateTime(2026, 12, 11)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada transaksi peminjaman'), findsOneWidget);

      // 2. Masukkan master & transaksi lewat DAO
      final alatId = await alatDao.insertAlat(
        const Alat(
          kode: 'ALT-201',
          nama: 'Mikroskop Binokuler',
          kategori: 'Optik',
          stok: 5,
          kondisi: 'Baik',
        ),
      );
      final peminjamId = await peminjamDao.insertPeminjam(
        const Peminjam(
          nim: '2301010201',
          nama: 'Dewa Gede',
          prodi: 'Sistem Informasi',
          noHp: '081234560201',
        ),
      );

      await peminjamanDao.insertPeminjaman(
        Peminjaman(
          peminjamId: peminjamId,
          alatId: alatId,
          jumlah: 2,
          tglPinjam: '2026-12-08',
          batasKembali: '2026-12-10',
          status: 'Dipinjam',
        ),
      );
      final kembaliId = await peminjamanDao.insertPeminjaman(
        Peminjaman(
          peminjamId: peminjamId,
          alatId: alatId,
          jumlah: 1,
          tglPinjam: '2026-12-05',
          batasKembali: '2026-12-07',
          status: 'Dipinjam',
        ),
      );
      await peminjamanDao.kembalikanPeminjaman(
        kembaliId,
        tanggalKembali: DateTime(2026, 12, 6),
      );

      // 3. Muat ulang halaman -> tampil hasil JOIN, status Terlambat 1 hari & Dikembalikan, serta tanggal
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PeminjamanPage(
            key: const ValueKey<String>('reloaded'),
            hariIni: DateTime(2026, 12, 11),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mikroskop Binokuler'), findsNWidgets(2));
      expect(find.text('Dewa Gede'), findsNWidgets(2));
      expect(find.text('Terlambat 1 hari'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(StatusBadge),
          matching: find.text('Dikembalikan'),
        ),
        findsOneWidget,
      );
      expect(find.text('08 Des 2026'), findsOneWidget);
      expect(find.text('10 Des 2026'), findsOneWidget);
      expect(find.text('06 Des 2026'), findsOneWidget);

      // 4. Uji C6 filter eksklusif & pencarian pada data SQLite nyata
      await tester.tap(find.byKey(const Key('filter_terlambat')));
      await tester.pumpAndSettle();
      expect(find.text('Terlambat 1 hari'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(StatusBadge),
          matching: find.text('Dikembalikan'),
        ),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('filter_dipinjam')));
      await tester.pumpAndSettle();
      expect(find.text('Transaksi tidak ditemukan'), findsOneWidget);

      await tester.tap(find.byKey(const Key('filter_dikembalikan')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(StatusBadge),
          matching: find.text('Dikembalikan'),
        ),
        findsOneWidget,
      );
      expect(find.text('Terlambat 1 hari'), findsNothing);

      await tester.tap(find.byKey(const Key('filter_semua')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('search_peminjaman')),
        'dewa',
      );
      await tester.pumpAndSettle();
      expect(find.text('Dewa Gede'), findsNWidgets(2));
    },
  );
}
