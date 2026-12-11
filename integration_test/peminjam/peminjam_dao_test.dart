import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_b1_peminjam_dao.db';
  const dao = PeminjamDao();

  setUp(() async {
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
  });

  tearDown(() async {
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
  });

  Future<int> insertDummyAlat() async {
    final db = await DatabaseHelper.instance.database;
    return db.insert(DatabaseHelper.tableAlat, <String, Object?>{
      'kode': 'ALT-UJI-01',
      'nama': 'Mikroskop Uji',
      'kategori': 'Optik',
      'stok': 5,
      'kondisi': 'Baik',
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
    'B1: Insert NIM unik (trim, String dengan leading zero terjaga), duplikat dan input invalid ditolak, pencarian nama/NIM',
    (WidgetTester tester) async {
      final id1 = await dao.insertPeminjam(
        const Peminjam(
          nim: '  0023010101 ',
          nama: '  Andi Pratama  ',
          prodi: '  Sistem Informasi  ',
          noHp: '  081234567890 ',
        ),
      );
      expect(id1, greaterThan(0));

      final id2 = await dao.insertPeminjam(
        const Peminjam(
          nim: '2301010102',
          nama: 'Budi Santoso',
          prodi: 'Teknik Informatika',
          noHp: '085678901234',
        ),
      );
      expect(id2, greaterThan(0));

      final all = await dao.getAllPeminjam();
      expect(all.length, 2);
      expect(all[0].nim, '0023010101');
      expect(all[0].nama, 'Andi Pratama');
      expect(all[0].prodi, 'Sistem Informasi');
      expect(all[0].noHp, '081234567890');
      expect(all[1].nim, '2301010102');

      // Cek isNimTerpakai
      expect(await dao.isNimTerpakai(' 0023010101 '), isTrue);
      expect(await dao.isNimTerpakai('0023010101', exceptId: id1), isFalse);
      expect(await dao.isNimTerpakai('0023010101', exceptId: id2), isTrue);
      expect(await dao.isNimTerpakai('9999999999'), isFalse);

      // NIM duplikat ditolak
      await expectLater(
        () => dao.insertPeminjam(
          const Peminjam(
            nim: ' 0023010101 ',
            nama: 'Duplikat NIM',
            prodi: 'Sistem Informasi',
            noHp: '081111111111',
          ),
        ),
        throwsA(isA<StateError>()),
      );

      // Input kosong atau non-angka ditolak
      await expectLater(
        () => dao.insertPeminjam(
          const Peminjam(
            nim: '   ',
            nama: 'Citra',
            prodi: 'SI',
            noHp: '08123456789',
          ),
        ),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        () => dao.insertPeminjam(
          const Peminjam(
            nim: '23AB0101',
            nama: 'Citra',
            prodi: 'SI',
            noHp: '08123456789',
          ),
        ),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        () => dao.insertPeminjam(
          const Peminjam(
            nim: '2301010103',
            nama: 'Citra',
            prodi: 'SI',
            noHp: '0812-3456-789',
          ),
        ),
        throwsA(isA<StateError>()),
      );

      // Pencarian nama dan NIM (case-insensitive)
      final byNama = await dao.getAllPeminjam(keyword: 'andi');
      expect(byNama.length, 1);
      expect(byNama.first.nim, '0023010101');

      final byNim = await dao.getAllPeminjam(keyword: '010102');
      expect(byNim.length, 1);
      expect(byNim.first.nama, 'Budi Santoso');

      final notFound = await dao.getAllPeminjam(keyword: 'tidak-ada');
      expect(notFound, isEmpty);
    },
  );

  testWidgets(
    'B1/B5/B6 DAO: Update NIM sendiri sah, NIM duplikat lain ditolak, hapus tanpa riwayat berhasil dan dengan riwayat ditolak',
    (WidgetTester tester) async {
      final id1 = await dao.insertPeminjam(
        const Peminjam(
          nim: '2301010201',
          nama: 'Dewi Lestari',
          prodi: 'Sistem Informasi',
          noHp: '081200000001',
        ),
      );
      final id2 = await dao.insertPeminjam(
        const Peminjam(
          nim: '2301010202',
          nama: 'Eko Wijaya',
          prodi: 'Sistem Informasi',
          noHp: '081200000002',
        ),
      );

      // Update dengan NIM sendiri sah
      final updatedOwn = await dao.updatePeminjam(
        Peminjam(
          id: id1,
          nim: ' 2301010201 ',
          nama: 'Dewi Lestari Putri',
          prodi: 'Sistem Informasi',
          noHp: '081299999999',
        ),
      );
      expect(updatedOwn, 1);

      // Update ke NIM peminjam lain ditolak
      await expectLater(
        () => dao.updatePeminjam(
          Peminjam(
            id: id1,
            nim: '2301010202',
            nama: 'Dewi Lestari Putri',
            prodi: 'Sistem Informasi',
            noHp: '081299999999',
          ),
        ),
        throwsA(isA<StateError>()),
      );

      // Peminjam tanpa riwayat: isPeminjamPunyaRiwayat false dan dapat dihapus
      expect(await dao.isPeminjamPunyaRiwayat(id2), isFalse);
      expect(await dao.deletePeminjam(id2), 1);

      // Buat pinjaman aktif untuk peminjam id1
      final alatId = await insertDummyAlat();
      final pinjamId = await insertDummyPeminjaman(
        peminjamId: id1,
        alatId: alatId,
        status: 'Dipinjam',
      );

      expect(await dao.isPeminjamPunyaRiwayat(id1), isTrue);
      await expectLater(
        () => dao.deletePeminjam(id1),
        throwsA(isA<StateError>()),
      );

      // Setelah pinjaman Dikembalikan, riwayat tetap ada sehingga hapus tetap ditolak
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

      expect(await dao.isPeminjamPunyaRiwayat(id1), isTrue);
      await expectLater(
        () => dao.deletePeminjam(id1),
        throwsA(isA<StateError>()),
      );
    },
  );
}
