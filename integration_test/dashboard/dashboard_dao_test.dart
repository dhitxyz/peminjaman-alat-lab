import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/database/dashboard_dao.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/database/peminjaman_dao.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/models/peminjaman.dart';
import 'package:peminjaman_alat_lab/pages/dashboard/dashboard_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_d1_dashboard_dao.db';
  const alatDao = AlatDao();
  const peminjamDao = PeminjamDao();
  const peminjamanDao = PeminjamanDao();
  const dashboardDao = DashboardDao();

  setUp(() async {
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
  });

  tearDown(() async {
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
  });

  testWidgets(
    'D1: DashboardDao menghitung COUNT jenis alat, SUM unit aktif, COUNT terlambat, dan tampil di DashboardPage',
    (WidgetTester tester) async {
      final hariIni = DateTime(2026, 12, 11);

      // 1. Database kosong -> semua 0
      final kosong = await dashboardDao.getRingkasan(hariIni: hariIni);
      expect(kosong, const <String, int>{
        'totalJenisAlat': 0,
        'totalUnitDipinjam': 0,
        'totalTerlambat': 0,
      });

      // 2. Masukkan 3 jenis alat (termasuk stok 0 dan rusak -> tetap 3 jenis)
      final alat1 = await alatDao.insertAlat(
        const Alat(
          kode: 'ALT-D01',
          nama: 'Mikroskop Digital',
          kategori: 'Optik',
          stok: 8,
          kondisi: 'Baik',
        ),
      );
      await alatDao.insertAlat(
        const Alat(
          kode: 'ALT-D02',
          nama: 'pH Meter Kosong',
          kategori: 'Kimia',
          stok: 0,
          kondisi: 'Baik',
        ),
      );
      await alatDao.insertAlat(
        const Alat(
          kode: 'ALT-D03',
          nama: 'Osiloskop Rusak',
          kategori: 'Elektronika',
          stok: 2,
          kondisi: 'Rusak',
        ),
      );

      final peminjamId = await peminjamDao.insertPeminjam(
        const Peminjam(
          nim: '2301010901',
          nama: 'Panji Dashboard',
          prodi: 'Sistem Informasi',
          noHp: '081234560901',
        ),
      );

      // Transaksi aktif, tenggat hari ini (tidak terlambat): jumlah 2
      await peminjamanDao.insertPeminjaman(
        Peminjaman(
          peminjamId: peminjamId,
          alatId: alat1,
          jumlah: 2,
          tglPinjam: '2026-12-09',
          batasKembali: '2026-12-11',
          status: 'Dipinjam',
        ),
      );
      // Transaksi aktif, tenggat kemarin (terlambat 1): jumlah 3
      await peminjamanDao.insertPeminjaman(
        Peminjaman(
          peminjamId: peminjamId,
          alatId: alat1,
          jumlah: 3,
          tglPinjam: '2026-12-08',
          batasKembali: '2026-12-10',
          status: 'Dipinjam',
        ),
      );
      // Transaksi sudah dikembalikan walau tenggat lewat: tidak dihitung aktif maupun terlambat
      final kembaliId = await peminjamanDao.insertPeminjaman(
        Peminjaman(
          peminjamId: peminjamId,
          alatId: alat1,
          jumlah: 1,
          tglPinjam: '2026-12-01',
          batasKembali: '2026-12-05',
          status: 'Dipinjam',
        ),
      );
      await peminjamanDao.kembalikanPeminjaman(
        kembaliId,
        tanggalKembali: DateTime(2026, 12, 6),
      );

      // 3. Verifikasi hasil DashboardDao
      final ringkasan = await dashboardDao.getRingkasan(hariIni: hariIni);
      expect(ringkasan['totalJenisAlat'], 3);
      expect(ringkasan['totalUnitDipinjam'], 5);
      expect(ringkasan['totalTerlambat'], 1);

      // 4. Verifikasi DashboardPage menampilkan angka aktual dari SQLite
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DashboardPage(hariIni: hariIni),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('card_total_jenis_alat')),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('card_total_unit_dipinjam')),
          matching: find.text('5'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('card_total_terlambat')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
    },
  );
}
