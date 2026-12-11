import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/form_peminjaman_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_c3_form_peminjaman_page.db';
  const alatDao = AlatDao();
  const peminjamDao = PeminjamDao();

  setUp(() async {
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
  });

  tearDown(() async {
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
  });

  testWidgets(
    'C3: FormPeminjamanPage memakai DAO master asli, memfilter alat Baik stok > 0, dan memvalidasi jumlah/tanggal',
    (WidgetTester tester) async {
      // 1. Master kosong -> tampil pesan jelas
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: FormPeminjamanPage(hariIni: DateTime(2026, 12, 11)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Data master belum tersedia'), findsOneWidget);

      // 2. Isi data master asli lewat AlatDao & PeminjamDao
      await alatDao.insertAlat(
        const Alat(
          kode: 'ALT-301',
          nama: 'Centrifuge Lab',
          kategori: 'Biologi',
          stok: 4,
          kondisi: 'Baik',
        ),
      );
      await alatDao.insertAlat(
        const Alat(
          kode: 'ALT-302',
          nama: 'pH Meter Kosong',
          kategori: 'Kimia',
          stok: 0,
          kondisi: 'Baik',
        ),
      );
      await alatDao.insertAlat(
        const Alat(
          kode: 'ALT-303',
          nama: 'Timbangan Rusak',
          kategori: 'Kimia',
          stok: 3,
          kondisi: 'Rusak',
        ),
      );
      await peminjamDao.insertPeminjam(
        const Peminjam(
          nim: '2301010301',
          nama: 'Dodi Pratama',
          prodi: 'Sistem Informasi',
          noHp: '081234560301',
        ),
      );

      // 3. Muat ulang form -> dropdown hanya memuat alat Baik stok > 0
      await tester.tap(find.text('Muat Ulang'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dropdown_alat')));
      await tester.pumpAndSettle();
      expect(find.text('Centrifuge Lab (ALT-301) - Stok 4'), findsWidgets);
      expect(find.textContaining('pH Meter Kosong'), findsNothing);
      expect(find.textContaining('Timbangan Rusak'), findsNothing);

      await tester.tap(find.text('Centrifuge Lab (ALT-301) - Stok 4').last);
      await tester.pumpAndSettle();

      // 4. Validasi jumlah non-positif & batas < tanggal pinjam ditolak
      await tester.enterText(find.byKey(const Key('field_jumlah_pinjam')), '0');
      await tester.enterText(
        find.byKey(const Key('field_batas_kembali')),
        '2026-12-10',
      );
      await tester.ensureVisible(
        find.byKey(const Key('button_simpan_peminjaman')),
      );
      await tester.tap(find.byKey(const Key('button_simpan_peminjaman')));
      await tester.pumpAndSettle();

      expect(find.text('Jumlah pinjam harus lebih dari 0.'), findsOneWidget);
      expect(
        find.text('Batas kembali tidak boleh sebelum tanggal pinjam.'),
        findsOneWidget,
      );
    },
  );
}
