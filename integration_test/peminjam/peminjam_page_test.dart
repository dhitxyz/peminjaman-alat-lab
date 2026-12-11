import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/pages/peminjam/peminjam_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_b2_peminjam_page.db';
  const dao = PeminjamDao();

  setUp(() async {
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
  });

  tearDown(() async {
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
  });

  testWidgets(
    'B2: PeminjamPage menampilkan empty state lalu data dari SQLite setelah muat ulang',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const PeminjamPage()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Daftar Peminjam'), findsOneWidget);
      expect(find.text('Belum ada data peminjam'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);

      await dao.insertPeminjam(
        const Peminjam(
          nim: '0023010201',
          nama: 'Andi Pratama',
          prodi: 'Sistem Informasi',
          noHp: '081234567890',
        ),
      );
      await dao.insertPeminjam(
        const Peminjam(
          nim: '2301020202',
          nama: 'Budi Santoso',
          prodi: 'Teknik Informatika',
          noHp: '085678901234',
        ),
      );

      await tester.tap(find.byTooltip('Muat Ulang'));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada data peminjam'), findsNothing);
      expect(find.text('NIM: 0023010201'), findsOneWidget);
      expect(find.text('Andi Pratama'), findsOneWidget);
      expect(find.text('Sistem Informasi'), findsOneWidget);
      expect(find.text('081234567890'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
    },
  );

  testWidgets(
    'B3: Pencarian langsung pada PeminjamPage menyaring nama/NIM dari SQLite dan menampilkan pesan hasil kosong',
    (WidgetTester tester) async {
      await dao.insertPeminjam(
        const Peminjam(
          nim: '2301030301',
          nama: 'Andi Pratama',
          prodi: 'Sistem Informasi',
          noHp: '081234567890',
        ),
      );
      await dao.insertPeminjam(
        const Peminjam(
          nim: '2301030302',
          nama: 'Budi Santoso',
          prodi: 'Teknik Informatika',
          noHp: '085678901234',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const PeminjamPage()),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'andi');
      await tester.pumpAndSettle();
      expect(find.text('Andi Pratama'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsNothing);

      await tester.enterText(find.byType(TextField), '030302');
      await tester.pumpAndSettle();
      expect(find.text('Andi Pratama'), findsNothing);
      expect(find.text('Budi Santoso'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '999999');
      await tester.pumpAndSettle();
      expect(find.text('Peminjam tidak ditemukan'), findsOneWidget);
      expect(
        find.text('Tidak ada peminjam dengan nama atau NIM "999999".'),
        findsOneWidget,
      );

      await tester.tap(find.text('Reset Pencarian'));
      await tester.pumpAndSettle();
      expect(find.text('Andi Pratama'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
    },
  );

  testWidgets(
    'B4: Form tambah peminjam memvalidasi input, menyimpan NIM/HP sebagai String ke SQLite, dan me-refresh daftar',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const PeminjamPage()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Validasi field kosong
      await tester.tap(find.text('Simpan Peminjam'));
      await tester.pumpAndSettle();
      expect(find.text('NIM wajib diisi.'), findsOneWidget);

      // Isi form valid dengan leading zero pada NIM & No HP
      await tester.enterText(
        find.widgetWithText(TextFormField, 'NIM'),
        '0023010401',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Lengkap'),
        'Citra Lestari',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Program Studi'),
        'Sistem Informasi',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nomor HP'),
        '081344445555',
      );

      await tester.tap(find.text('Simpan Peminjam'));
      await tester.pumpAndSettle();

      expect(find.text('Peminjam berhasil ditambahkan.'), findsOneWidget);
      expect(find.text('NIM: 0023010401'), findsOneWidget);
      expect(find.text('Citra Lestari'), findsOneWidget);
      expect(find.text('081344445555'), findsOneWidget);
    },
  );

  testWidgets(
    'B5: Ubah peminjam mengizinkan NIM sendiri, menolak NIM peminjam lain, dan me-refresh daftar',
    (WidgetTester tester) async {
      await dao.insertPeminjam(
        const Peminjam(
          nim: '2301050501',
          nama: 'Andi Awal',
          prodi: 'Sistem Informasi',
          noHp: '081200000001',
        ),
      );
      await dao.insertPeminjam(
        const Peminjam(
          nim: '2301050502',
          nama: 'Budi Kedua',
          prodi: 'Teknik Informatika',
          noHp: '081200000002',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const PeminjamPage()),
      );
      await tester.pumpAndSettle();

      // Ubah nama dengan NIM sendiri -> sah & refresh
      await tester.tap(find.text('Andi Awal'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah Peminjam'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Lengkap'),
        'Andi Diperbarui',
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Data peminjam berhasil diperbarui.'), findsOneWidget);
      expect(find.text('Andi Diperbarui'), findsOneWidget);

      // Buka edit lagi, coba ganti ke NIM peminjam lain -> ditolak
      await tester.tap(find.text('Andi Diperbarui'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'NIM'),
        '2301050502',
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(
        find.text('NIM "2301050502" sudah digunakan oleh peminjam lain.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'B6: Hapus peminjam meminta konfirmasi, batal aman, hapus tanpa riwayat berhasil, dan peminjam berriwayat ditolak',
    (WidgetTester tester) async {
      await dao.insertPeminjam(
        const Peminjam(
          nim: '2301060601',
          nama: 'Peminjam Tanpa Riwayat',
          prodi: 'Sistem Informasi',
          noHp: '081200000601',
        ),
      );
      final peminjamRiwayatId = await dao.insertPeminjam(
        const Peminjam(
          nim: '2301060602',
          nama: 'Peminjam Dengan Riwayat',
          prodi: 'Sistem Informasi',
          noHp: '081200000602',
        ),
      );

      final db = await DatabaseHelper.instance.database;
      final alatId = await db.insert(
        DatabaseHelper.tableAlat,
        <String, Object?>{
          'kode': 'ALT-B6-01',
          'nama': 'Mikroskop B6',
          'kategori': 'Optik',
          'stok': 3,
          'kondisi': 'Baik',
        },
      );
      await db.insert(DatabaseHelper.tablePeminjaman, <String, Object?>{
        'peminjam_id': peminjamRiwayatId,
        'alat_id': alatId,
        'jumlah': 1,
        'tgl_pinjam': '2026-12-08',
        'batas_kembali': '2026-12-10',
        'tgl_kembali': '2026-12-09',
        'status': 'Dikembalikan',
      });

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const PeminjamPage()),
      );
      await tester.pumpAndSettle();

      // Urutan alfabetis: "Peminjam Dengan Riwayat" dulu, lalu "Peminjam Tanpa Riwayat"
      expect(find.text('Peminjam Dengan Riwayat'), findsOneWidget);
      expect(find.text('Peminjam Tanpa Riwayat'), findsOneWidget);

      // 1. Batal pada konfirmasi hapus -> tidak menghapus
      await tester.tap(find.byTooltip('Hapus Peminjam').last);
      await tester.pumpAndSettle();
      expect(find.text('Hapus Peminjam?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Peminjam Tanpa Riwayat'), findsOneWidget);

      // 2. Konfirmasi hapus pada peminjam tanpa riwayat -> terhapus & refresh
      await tester.tap(find.byTooltip('Hapus Peminjam').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(
        find.text('Peminjam "Peminjam Tanpa Riwayat" berhasil dihapus.'),
        findsOneWidget,
      );
      expect(find.text('Peminjam Tanpa Riwayat'), findsNothing);

      // 3. Konfirmasi hapus pada peminjam berriwayat -> ditolak dengan pesan alasan
      await tester.tap(find.byTooltip('Hapus Peminjam').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Peminjam "Peminjam Dengan Riwayat" tidak dapat dihapus karena sudah memiliki riwayat peminjaman.',
        ),
        findsOneWidget,
      );
      expect(find.text('Peminjam Dengan Riwayat'), findsOneWidget);
    },
  );
}
