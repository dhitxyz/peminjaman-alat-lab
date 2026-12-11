import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_a1_alat_dao.db';
  const dao = AlatDao();

  setUp(() async {
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
  });

  tearDown(() async {
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
  });

  Future<int> insertDummyPeminjam() async {
    final db = await DatabaseHelper.instance.database;
    return db.insert(DatabaseHelper.tablePeminjam, <String, Object?>{
      'nim': '2301010099',
      'nama': 'Mahasiswa Uji',
      'prodi': 'Sistem Informasi',
      'no_hp': '081234567890',
    });
  }

  Future<int> insertDummyPeminjaman({
    required int peminjamId,
    required int alatId,
    required String status,
  }) async {
    final db = await DatabaseHelper.instance.database;
    return db.insert(DatabaseHelper.tablePeminjaman, <String, Object?>{
      'peminjam_id': peminjamId,
      'alat_id': alatId,
      'jumlah': 1,
      'tgl_pinjam': '2026-12-10',
      'batas_kembali': '2026-12-12',
      'tgl_kembali': status == 'Dikembalikan' ? '2026-12-11' : null,
      'status': status,
    });
  }

  testWidgets(
    'A1: Insert kode unik (trim & uppercase), stok 0 sah, duplikat dan input tidak valid ditolak',
    (WidgetTester tester) async {
      final id1 = await dao.insertAlat(
        const Alat(
          kode: '  alt-001 ',
          nama: '  Mikroskop Binokuler  ',
          kategori: '  Optik  ',
          stok: 5,
          kondisi: 'Baik',
        ),
      );
      expect(id1, greaterThan(0));

      // Stok 0 tetap sah
      final id2 = await dao.insertAlat(
        const Alat(
          kode: 'alt-002',
          nama: 'Multimeter Digital',
          kategori: 'Elektronika',
          stok: 0,
          kondisi: 'Rusak',
        ),
      );
      expect(id2, greaterThan(0));

      final all = await dao.getAllAlat();
      expect(all.length, 2);
      expect(all[0].kode, 'ALT-001');
      expect(all[0].nama, 'Mikroskop Binokuler');
      expect(all[0].kategori, 'Optik');
      expect(all[1].kode, 'ALT-002');
      expect(all[1].stok, 0);

      // Kode duplikat (beda huruf/spasi) ditolak
      await expectLater(
        () => dao.insertAlat(
          const Alat(
            kode: ' ALT-001 ',
            nama: 'Alat Duplikat',
            kategori: 'Optik',
            stok: 2,
            kondisi: 'Baik',
          ),
        ),
        throwsA(isA<StateError>()),
      );

      // Stok negatif ditolak
      await expectLater(
        () => dao.insertAlat(
          const Alat(
            kode: 'ALT-003',
            nama: 'Osiloskop',
            kategori: 'Elektronika',
            stok: -1,
            kondisi: 'Baik',
          ),
        ),
        throwsA(isA<StateError>()),
      );

      // Field wajib kosong & kondisi tidak valid ditolak
      await expectLater(
        () => dao.insertAlat(
          const Alat(
            kode: '   ',
            nama: 'Osiloskop',
            kategori: 'Elektronika',
            stok: 1,
            kondisi: 'Baik',
          ),
        ),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        () => dao.insertAlat(
          const Alat(
            kode: 'ALT-004',
            nama: 'Osiloskop',
            kategori: 'Elektronika',
            stok: 1,
            kondisi: 'Hilang',
          ),
        ),
        throwsA(isA<StateError>()),
      );

      // Pencarian nama dan kode (case-insensitive)
      final byNama = await dao.getAllAlat(keyword: 'mikroskop');
      expect(byNama.length, 1);
      expect(byNama.first.kode, 'ALT-001');

      final byKode = await dao.getAllAlat(keyword: 'alt-002');
      expect(byKode.length, 1);
      expect(byKode.first.nama, 'Multimeter Digital');

      final notFound = await dao.getAllAlat(keyword: 'tidak-ada');
      expect(notFound, isEmpty);
    },
  );

  testWidgets(
    'A1/A5/A6 DAO: Update kode unik, proteksi stok/kondisi saat pinjaman aktif, dan proteksi hapus riwayat',
    (WidgetTester tester) async {
      final id1 = await dao.insertAlat(
        const Alat(
          kode: 'ALT-101',
          nama: 'Osiloskop',
          kategori: 'Elektronika',
          stok: 4,
          kondisi: 'Baik',
        ),
      );
      final id2 = await dao.insertAlat(
        const Alat(
          kode: 'ALT-102',
          nama: 'Power Supply',
          kategori: 'Elektronika',
          stok: 3,
          kondisi: 'Baik',
        ),
      );

      // Update dengan kode sendiri sah
      final updatedOwn = await dao.updateAlat(
        Alat(
          id: id1,
          kode: ' alt-101 ',
          nama: 'Osiloskop Digital',
          kategori: 'Elektronika',
          stok: 5,
          kondisi: 'Baik',
        ),
      );
      expect(updatedOwn, 1);

      // Update ke kode alat lain ditolak
      await expectLater(
        () => dao.updateAlat(
          Alat(
            id: id1,
            kode: 'alt-102',
            nama: 'Osiloskop Digital',
            kategori: 'Elektronika',
            stok: 5,
            kondisi: 'Baik',
          ),
        ),
        throwsA(isA<StateError>()),
      );

      // Alat tanpa riwayat: isAlatDipakai false dan dapat dihapus
      expect(await dao.isAlatDipakai(id2), isFalse);
      expect(await dao.deleteAlat(id2), 1);

      // Buat pinjaman aktif untuk alat id1
      final peminjamId = await insertDummyPeminjam();
      final pinjamId = await insertDummyPeminjaman(
        peminjamId: peminjamId,
        alatId: id1,
        status: 'Dipinjam',
      );

      expect(await dao.isAlatDipakai(id1), isTrue);

      // Ubah nama/kategori saat ada pinjaman aktif tetap sah
      final updatedMeta = await dao.updateAlat(
        Alat(
          id: id1,
          kode: 'ALT-101',
          nama: 'Osiloskop Lab A',
          kategori: 'Elektronika Dasar',
          stok: 5,
          kondisi: 'Baik',
        ),
      );
      expect(updatedMeta, 1);

      // Ubah stok saat pinjaman aktif ditolak
      await expectLater(
        () => dao.updateAlat(
          Alat(
            id: id1,
            kode: 'ALT-101',
            nama: 'Osiloskop Lab A',
            kategori: 'Elektronika Dasar',
            stok: 10,
            kondisi: 'Baik',
          ),
        ),
        throwsA(isA<StateError>()),
      );

      // Ubah kondisi saat pinjaman aktif ditolak
      await expectLater(
        () => dao.updateAlat(
          Alat(
            id: id1,
            kode: 'ALT-101',
            nama: 'Osiloskop Lab A',
            kategori: 'Elektronika Dasar',
            stok: 5,
            kondisi: 'Rusak',
          ),
        ),
        throwsA(isA<StateError>()),
      );

      // Hapus alat yang masih dipinjam ditolak
      await expectLater(() => dao.deleteAlat(id1), throwsA(isA<StateError>()));

      // Tandai pinjaman sudah Dikembalikan -> ubah stok/kondisi sah, hapus tetap ditolak karena ada riwayat
      final db = await DatabaseHelper.instance.database;
      await db.update(
        DatabaseHelper.tablePeminjaman,
        <String, Object?>{
          'status': 'Dikembalikan',
          'tgl_kembali': '2026-12-11',
        },
        where: 'id = ?',
        whereArgs: <Object?>[pinjamId],
      );

      final updatedAfterReturn = await dao.updateAlat(
        Alat(
          id: id1,
          kode: 'ALT-101',
          nama: 'Osiloskop Lab A',
          kategori: 'Elektronika Dasar',
          stok: 6,
          kondisi: 'Rusak',
        ),
      );
      expect(updatedAfterReturn, 1);

      expect(await dao.isAlatDipakai(id1), isTrue);
      await expectLater(() => dao.deleteAlat(id1), throwsA(isA<StateError>()));
    },
  );
}
