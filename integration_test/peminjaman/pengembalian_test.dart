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

  const testDbName = 'test_c5_pengembalian.db';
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

  Future<int> getStokAlat(int alatId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DatabaseHelper.tableAlat,
      columns: <String>['stok'],
      where: 'id = ?',
      whereArgs: <Object?>[alatId],
      limit: 1,
    );
    return rows.first['stok'] as int;
  }

  testWidgets(
    'C5: Batal aman, konfirmasi pengembalian menambah stok 3 -> 5 & simpan tanggal kembali, refresh daftar, kembali kedua ditolak',
    (WidgetTester tester) async {
      final alatId = await alatDao.insertAlat(
        const Alat(
          kode: 'ALT-501',
          nama: 'Spectrometer UV',
          kategori: 'Kimia',
          stok: 5,
          kondisi: 'Baik',
        ),
      );
      final peminjamId = await peminjamDao.insertPeminjam(
        const Peminjam(
          nim: '2301010501',
          nama: 'Kadek Panji',
          prodi: 'Sistem Informasi',
          noHp: '081234560501',
        ),
      );

      final pinjamId = await peminjamanDao.insertPeminjaman(
        Peminjaman(
          peminjamId: peminjamId,
          alatId: alatId,
          jumlah: 2,
          tglPinjam: '2026-12-09',
          batasKembali: '2026-12-12',
          status: 'Dipinjam',
        ),
      );
      expect(await getStokAlat(alatId), 3);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PeminjamanPage(hariIni: DateTime(2026, 12, 11)),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Buka DetailPeminjamanPage dari kartu transaksi
      await tester.tap(find.text('Spectrometer UV'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Peminjaman'), findsOneWidget);

      // 2. Batal di dialog konfirmasi aman -> stok tetap 3
      await tester.ensureVisible(
        find.byKey(const Key('button_kembalikan_alat')),
      );
      await tester.tap(find.byKey(const Key('button_kembalikan_alat')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(await getStokAlat(alatId), 3);
      expect(find.text('Detail Peminjaman'), findsOneWidget);

      // 3. Konfirmasi pengembalian -> stok 3 -> 5, refresh daftar, tanggal kembali tersimpan
      await tester.tap(find.byKey(const Key('button_kembalikan_alat')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('button_konfirmasi_kembali')));
      await tester.pumpAndSettle();

      expect(find.text('Alat berhasil dikembalikan.'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(StatusBadge),
          matching: find.text('Dikembalikan'),
        ),
        findsOneWidget,
      );
      expect(find.text('11 Des 2026'), findsOneWidget);
      expect(await getStokAlat(alatId), 5);

      final rows = await peminjamanDao.getAllPeminjaman();
      expect(rows.first['status'], 'Dikembalikan');
      expect(rows.first['tgl_kembali'], '2026-12-11');

      // 4. Pengembalian kedua ditolak DAO & stok tetap 5; detail tidak lagi menampilkan tombol kembalikan
      await expectLater(
        () => peminjamanDao.kembalikanPeminjaman(
          pinjamId,
          tanggalKembali: DateTime(2026, 12, 11),
        ),
        throwsA(isA<StateError>()),
      );
      expect(await getStokAlat(alatId), 5);

      await tester.tap(find.text('Spectrometer UV'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('button_kembalikan_alat')), findsNothing);
    },
  );
}
