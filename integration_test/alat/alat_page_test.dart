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

  testWidgets(
    'A4: Form tambah alat memvalidasi input, menyimpan stok 0 ke SQLite, dan me-refresh daftar',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const AlatPage()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada data alat'), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Validasi field kosong
      await tester.tap(find.text('Simpan Alat'));
      await tester.pumpAndSettle();
      expect(find.text('Kode alat wajib diisi.'), findsOneWidget);

      // Isi form valid dengan stok 0
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kode Alat'),
        'alt-401',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Alat'),
        'Neraca Analitik',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kategori'),
        'Kimia',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Stok'),
        '0',
      );

      await tester.tap(find.text('Simpan Alat'));
      await tester.pumpAndSettle();

      // Kembali ke AlatPage dan daftar otomatis ter-refresh dari SQLite
      expect(find.text('Alat berhasil ditambahkan.'), findsOneWidget);
      expect(find.text('ALT-401'), findsOneWidget);
      expect(find.text('Neraca Analitik'), findsOneWidget);
      expect(find.text('Stok: 0 unit'), findsOneWidget);
      expect(find.text('Stok Kosong'), findsOneWidget);
    },
  );

  testWidgets(
    'A5: Ubah alat mengizinkan kode sendiri, menolak kode alat lain, dan menolak ubah stok/kondisi saat pinjaman aktif',
    (WidgetTester tester) async {
      final alatId1 = await dao.insertAlat(
        const Alat(
          kode: 'ALT-501',
          nama: 'Mikroskop Awal',
          kategori: 'Optik',
          stok: 5,
          kondisi: 'Baik',
        ),
      );
      await dao.insertAlat(
        const Alat(
          kode: 'ALT-502',
          nama: 'Multimeter',
          kategori: 'Elektronika',
          stok: 3,
          kondisi: 'Baik',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const AlatPage()),
      );
      await tester.pumpAndSettle();

      // Buka form edit alat pertama (Mikroskop Awal)
      await tester.tap(find.text('Mikroskop Awal'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah Alat'), findsOneWidget);

      // Ubah nama dengan kode sendiri -> sah & refresh
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Alat'),
        'Mikroskop Diperbarui',
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Data alat berhasil diperbarui.'), findsOneWidget);
      expect(find.text('Mikroskop Diperbarui'), findsOneWidget);

      // Buka edit lagi, coba ganti ke kode alat lain (ALT-502) -> ditolak
      await tester.tap(find.text('Mikroskop Diperbarui'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kode Alat'),
        'alt-502',
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(
        find.text('Kode alat "ALT-502" sudah digunakan oleh alat lain.'),
        findsOneWidget,
      );

      // Kembalikan kode sendiri lalu buat pinjaman aktif di SQLite
      final db = await DatabaseHelper.instance.database;
      final peminjamId = await db.insert(
        DatabaseHelper.tablePeminjam,
        <String, Object?>{
          'nim': '2301010501',
          'nama': 'Mahasiswa A5',
          'prodi': 'Sistem Informasi',
          'no_hp': '081234567891',
        },
      );
      await db.insert(DatabaseHelper.tablePeminjaman, <String, Object?>{
        'peminjam_id': peminjamId,
        'alat_id': alatId1,
        'jumlah': 1,
        'tgl_pinjam': '2026-12-10',
        'batas_kembali': '2026-12-12',
        'tgl_kembali': null,
        'status': 'Dipinjam',
      });

      // Coba ubah stok saat pinjaman aktif -> ditolak
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kode Alat'),
        'ALT-501',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Stok'),
        '10',
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Stok dan kondisi alat tidak dapat diubah saat masih ada peminjaman aktif.',
        ),
        findsOneWidget,
      );

      // Kembalikan stok ke 5, coba ubah kondisi ke Rusak saat pinjaman aktif -> ditolak
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Stok'),
        '5',
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rusak').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Stok dan kondisi alat tidak dapat diubah saat masih ada peminjaman aktif.',
        ),
        findsOneWidget,
      );

      // Kembalikan kondisi ke Baik dan ubah nama saja -> tetap sah
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Baik').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Alat'),
        'Mikroskop Aktif Dipinjam',
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Data alat berhasil diperbarui.'), findsOneWidget);
      expect(find.text('Mikroskop Aktif Dipinjam'), findsOneWidget);
    },
  );

  testWidgets(
    'A6: Hapus alat meminta konfirmasi, batal aman, hapus tanpa riwayat berhasil, dan alat berriwayat ditolak',
    (WidgetTester tester) async {
      await dao.insertAlat(
        const Alat(
          kode: 'ALT-601',
          nama: 'Alat Tanpa Riwayat',
          kategori: 'Umum',
          stok: 2,
          kondisi: 'Baik',
        ),
      );
      final alatRiwayatId = await dao.insertAlat(
        const Alat(
          kode: 'ALT-602',
          nama: 'Alat Dengan Riwayat',
          kategori: 'Optik',
          stok: 4,
          kondisi: 'Baik',
        ),
      );

      final db = await DatabaseHelper.instance.database;
      final peminjamId = await db.insert(
        DatabaseHelper.tablePeminjam,
        <String, Object?>{
          'nim': '2301010602',
          'nama': 'Mahasiswa A6',
          'prodi': 'Sistem Informasi',
          'no_hp': '081234567892',
        },
      );
      await db.insert(DatabaseHelper.tablePeminjaman, <String, Object?>{
        'peminjam_id': peminjamId,
        'alat_id': alatRiwayatId,
        'jumlah': 1,
        'tgl_pinjam': '2026-12-08',
        'batas_kembali': '2026-12-10',
        'tgl_kembali': '2026-12-09',
        'status': 'Dikembalikan',
      });

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const AlatPage()),
      );
      await tester.pumpAndSettle();

      // Urutan alfabetis: "Alat Dengan Riwayat" dulu, lalu "Alat Tanpa Riwayat"
      expect(find.text('Alat Dengan Riwayat'), findsOneWidget);
      expect(find.text('Alat Tanpa Riwayat'), findsOneWidget);

      // 1. Batal pada konfirmasi hapus -> tidak menghapus
      await tester.tap(find.byTooltip('Hapus Alat').last);
      await tester.pumpAndSettle();
      expect(find.text('Hapus Alat?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Alat Tanpa Riwayat'), findsOneWidget);

      // 2. Konfirmasi hapus pada alat tanpa riwayat -> terhapus di SQLite & daftar refresh
      await tester.tap(find.byTooltip('Hapus Alat').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(
        find.text('Alat "Alat Tanpa Riwayat" berhasil dihapus.'),
        findsOneWidget,
      );
      expect(find.text('Alat Tanpa Riwayat'), findsNothing);

      // 3. Konfirmasi hapus pada alat yang punya riwayat (meski sudah Dikembalikan) -> ditolak
      await tester.tap(find.byTooltip('Hapus Alat').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Alat "Alat Dengan Riwayat" tidak dapat dihapus karena sudah digunakan dalam riwayat peminjaman.',
        ),
        findsOneWidget,
      );
      expect(find.text('Alat Dengan Riwayat'), findsOneWidget);
    },
  );
}
