import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/database/peminjaman_dao.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/peminjaman_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_c4_simpan_peminjaman.db';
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
    'C4: Simpan valid via UI mengurangi stok & refresh daftar; stok kurang ditolak DAO via SnackBar',
    (WidgetTester tester) async {
      final alatId = await alatDao.insertAlat(
        const Alat(
          kode: 'ALT-401',
          nama: 'Oscilloscope Lab',
          kategori: 'Elektronika',
          stok: 5,
          kondisi: 'Baik',
        ),
      );
      await peminjamDao.insertPeminjam(
        const Peminjam(
          nim: '2301010401',
          nama: 'Panji Putra',
          prodi: 'Sistem Informasi',
          noHp: '081234560401',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PeminjamanPage(hariIni: DateTime(2026, 12, 11)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Belum ada transaksi peminjaman'), findsOneWidget);

      // 1. Tambah transaksi valid: pinjam 2 dari stok 5 -> stok jadi 3 & daftar refresh
      await tester.tap(find.byKey(const Key('fab_tambah_peminjaman')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dropdown_peminjam')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Panji Putra (2301010401)').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dropdown_alat')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oscilloscope Lab (ALT-401) - Stok 5').last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('field_jumlah_pinjam')), '2');
      await tester.ensureVisible(
        find.byKey(const Key('button_simpan_peminjaman')),
      );
      await tester.tap(find.byKey(const Key('button_simpan_peminjaman')));
      await tester.pumpAndSettle();

      expect(
        find.text('Transaksi peminjaman berhasil disimpan.'),
        findsOneWidget,
      );
      expect(find.text('Oscilloscope Lab'), findsOneWidget);
      expect(find.text('Panji Putra'), findsOneWidget);
      expect(find.text('2 unit'), findsOneWidget);

      final db = await DatabaseHelper.instance.database;
      final stokRows1 = await db.query(
        DatabaseHelper.tableAlat,
        columns: <String>['stok'],
        where: 'id = ?',
        whereArgs: <Object?>[alatId],
      );
      expect(stokRows1.first['stok'], 3);

      // 2. Simulasikan stok berubah di DB sebelum simpan -> DAO menolak stok kurang via SnackBar
      await tester.tap(find.byKey(const Key('fab_tambah_peminjaman')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dropdown_peminjam')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Panji Putra (2301010401)').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dropdown_alat')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oscilloscope Lab (ALT-401) - Stok 3').last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('field_jumlah_pinjam')), '3');

      // Kurangi stok di DB menjadi 1 sebelum user menekan simpan (uji proteksi atomik DAO)
      await db.update(
        DatabaseHelper.tableAlat,
        <String, Object?>{'stok': 1},
        where: 'id = ?',
        whereArgs: <Object?>[alatId],
      );

      await tester.ensureVisible(
        find.byKey(const Key('button_simpan_peminjaman')),
      );
      await tester.tap(find.byKey(const Key('button_simpan_peminjaman')));
      await tester.pumpAndSettle();

      expect(find.textContaining('tidak mencukupi'), findsOneWidget);
      expect((await peminjamanDao.getAllPeminjaman()).length, 1);

      final stokRows2 = await db.query(
        DatabaseHelper.tableAlat,
        columns: <String>['stok'],
        where: 'id = ?',
        whereArgs: <Object?>[alatId],
      );
      expect(stokRows2.first['stok'], 1);
    },
  );
}
