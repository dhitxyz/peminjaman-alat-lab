import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/database/peminjaman_dao.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/models/peminjaman.dart';
import 'package:peminjaman_alat_lab/utils/date_helper.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_c1_peminjaman_dao.db';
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
    'C1: Pinjam atomik mengurangi stok, JOIN benar, gagal stok kurang/rusak/FK tanpa ubah stok, dan kembali atomik satu kali',
    (WidgetTester tester) async {
      // Awalnya daftar peminjaman kosong
      expect(await peminjamanDao.getAllPeminjaman(), isEmpty);

      // Siapkan data master alat baik, alat rusak, dan peminjam
      final alatBaikId = await alatDao.insertAlat(
        const Alat(
          kode: 'ALT-001',
          nama: 'Mikroskop Digital',
          kategori: 'Optik',
          stok: 5,
          kondisi: 'Baik',
        ),
      );
      final alatRusakId = await alatDao.insertAlat(
        const Alat(
          kode: 'ALT-002',
          nama: 'Osiloskop Lama',
          kategori: 'Elektronika',
          stok: 3,
          kondisi: 'Rusak',
        ),
      );
      final peminjamId = await peminjamDao.insertPeminjam(
        const Peminjam(
          nim: '2301010001',
          nama: 'Ni Luh Sari',
          prodi: 'Sistem Informasi',
          noHp: '081234567890',
        ),
      );

      final tglPinjam = DateHelper.formatIso(DateTime(2026, 12, 10));
      final batasKembali = DateHelper.formatIso(DateTime(2026, 12, 13));

      // 1. Pinjam 2 dari stok 5 -> stok menjadi 3
      final pinjamId = await peminjamanDao.insertPeminjaman(
        Peminjaman(
          peminjamId: peminjamId,
          alatId: alatBaikId,
          jumlah: 2,
          tglPinjam: tglPinjam,
          batasKembali: batasKembali,
          status: 'Dipinjam',
        ),
      );
      expect(pinjamId, greaterThan(0));
      expect(await getStokAlat(alatBaikId), 3);

      // Cek hasil JOIN pada getAllPeminjaman()
      final listSetelahPinjam = await peminjamanDao.getAllPeminjaman();
      expect(listSetelahPinjam.length, 1);
      final rowPinjam = listSetelahPinjam.first;
      expect(rowPinjam['id'], pinjamId);
      expect(rowPinjam['peminjam_id'], peminjamId);
      expect(rowPinjam['alat_id'], alatBaikId);
      expect(rowPinjam['jumlah'], 2);
      expect(rowPinjam['tgl_pinjam'], '2026-12-10');
      expect(rowPinjam['batas_kembali'], '2026-12-13');
      expect(rowPinjam['tgl_kembali'], isNull);
      expect(rowPinjam['status'], 'Dipinjam');
      expect(rowPinjam['nama_alat'], 'Mikroskop Digital');
      expect(rowPinjam['nama_peminjam'], 'Ni Luh Sari');

      // 2. Gagal jika stok kurang (minta 4 saat tersedia 3) -> stok tetap 3
      await expectLater(
        () => peminjamanDao.insertPeminjaman(
          Peminjaman(
            peminjamId: peminjamId,
            alatId: alatBaikId,
            jumlah: 4,
            tglPinjam: tglPinjam,
            batasKembali: batasKembali,
            status: 'Dipinjam',
          ),
        ),
        throwsA(isA<StateError>()),
      );
      expect(await getStokAlat(alatBaikId), 3);
      expect((await peminjamanDao.getAllPeminjaman()).length, 1);

      // 3. Gagal jika alat berstatus Rusak -> stok alat rusak tetap 3
      await expectLater(
        () => peminjamanDao.insertPeminjaman(
          Peminjaman(
            peminjamId: peminjamId,
            alatId: alatRusakId,
            jumlah: 1,
            tglPinjam: tglPinjam,
            batasKembali: batasKembali,
            status: 'Dipinjam',
          ),
        ),
        throwsA(isA<StateError>()),
      );
      expect(await getStokAlat(alatRusakId), 3);
      expect((await peminjamanDao.getAllPeminjaman()).length, 1);

      // 4. Gagal jika FK peminjam atau alat tidak valid -> stok tidak berubah
      await expectLater(
        () => peminjamanDao.insertPeminjaman(
          Peminjaman(
            peminjamId: 9999,
            alatId: alatBaikId,
            jumlah: 1,
            tglPinjam: tglPinjam,
            batasKembali: batasKembali,
            status: 'Dipinjam',
          ),
        ),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        () => peminjamanDao.insertPeminjaman(
          Peminjaman(
            peminjamId: peminjamId,
            alatId: 9999,
            jumlah: 1,
            tglPinjam: tglPinjam,
            batasKembali: batasKembali,
            status: 'Dipinjam',
          ),
        ),
        throwsA(isA<StateError>()),
      );
      expect(await getStokAlat(alatBaikId), 3);
      expect((await peminjamanDao.getAllPeminjaman()).length, 1);

      // 5. Pengembalian atomik: stok 3 -> 5, status Dikembalikan, tgl_kembali tersimpan
      await peminjamanDao.kembalikanPeminjaman(
        pinjamId,
        tanggalKembali: DateTime(2026, 12, 11),
      );
      expect(await getStokAlat(alatBaikId), 5);

      final listSetelahKembali = await peminjamanDao.getAllPeminjaman();
      expect(listSetelahKembali.length, 1);
      expect(listSetelahKembali.first['status'], 'Dikembalikan');
      expect(listSetelahKembali.first['tgl_kembali'], '2026-12-11');

      // 6. Pengembalian kedua pada transaksi yang sama ditolak, stok tetap 5
      await expectLater(
        () => peminjamanDao.kembalikanPeminjaman(
          pinjamId,
          tanggalKembali: DateTime(2026, 12, 11),
        ),
        throwsA(isA<StateError>()),
      );
      expect(await getStokAlat(alatBaikId), 5);

      // 7. Pengembalian ID tidak ditemukan ditolak
      await expectLater(
        () => peminjamanDao.kembalikanPeminjaman(9999),
        throwsA(isA<StateError>()),
      );
    },
  );
}
