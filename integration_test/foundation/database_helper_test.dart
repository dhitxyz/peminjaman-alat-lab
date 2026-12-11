import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_f2_database_helper.db';

  setUp(() async {
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
  });

  tearDown(() async {
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
  });

  testWidgets(
    'F2: 3 tabel, 3 index, PRAGMA foreign_keys aktif, dan FK/CHECK tidak valid ditolak',
    (WidgetTester tester) async {
      final db = await DatabaseHelper.instance.database;

      // Versi database = 1
      expect(await db.getVersion(), 1);

      // PRAGMA foreign_keys = ON
      final fkResult = await db.rawQuery('PRAGMA foreign_keys');
      expect(fkResult.first['foreign_keys'], 1);

      // Cek 3 tabel wajib
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN (?, ?, ?)",
        <Object?>['alat', 'peminjam', 'peminjaman'],
      );
      final tableNames = tables.map((row) => row['name'] as String).toSet();
      expect(tableNames, <String>{'alat', 'peminjam', 'peminjaman'});

      // Cek 3 index wajib
      final indexes = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index' AND name IN (?, ?, ?)",
        <Object?>[
          'idx_pinjam_alat',
          'idx_pinjam_peminjam',
          'idx_pinjam_status_tanggal',
        ],
      );
      final indexNames = indexes.map((row) => row['name'] as String).toSet();
      expect(indexNames, <String>{
        'idx_pinjam_alat',
        'idx_pinjam_peminjam',
        'idx_pinjam_status_tanggal',
      });

      // FK tidak valid harus ditolak
      await expectLater(
        () => db.insert('peminjaman', <String, Object?>{
          'peminjam_id': 999,
          'alat_id': 999,
          'jumlah': 1,
          'tgl_pinjam': '2026-12-11',
          'batas_kembali': '2026-12-13',
          'tgl_kembali': null,
          'status': 'Dipinjam',
        }),
        throwsA(isA<DatabaseException>()),
      );

      // CHECK stok negatif dan kondisi tidak valid ditolak
      await expectLater(
        () => db.insert('alat', <String, Object?>{
          'kode': 'ALT-NEG',
          'nama': 'Osiloskop',
          'kategori': 'Elektronika',
          'stok': -1,
          'kondisi': 'Baik',
        }),
        throwsA(isA<DatabaseException>()),
      );
      await expectLater(
        () => db.insert('alat', <String, Object?>{
          'kode': 'ALT-BAD',
          'nama': 'Osiloskop',
          'kategori': 'Elektronika',
          'stok': 1,
          'kondisi': 'Hilang',
        }),
        throwsA(isA<DatabaseException>()),
      );

      // Insert master valid dan transaksi valid
      final alatId = await db.insert('alat', <String, Object?>{
        'kode': 'ALT-001',
        'nama': 'Mikroskop Digital',
        'kategori': 'Optik',
        'stok': 5,
        'kondisi': 'Baik',
      });
      final peminjamId = await db.insert('peminjam', <String, Object?>{
        'nim': '2301010001',
        'nama': 'Budi Santoso',
        'prodi': 'Sistem Informasi',
        'no_hp': '081234567890',
      });

      // CHECK batas_kembali < tgl_pinjam ditolak
      await expectLater(
        () => db.insert('peminjaman', <String, Object?>{
          'peminjam_id': peminjamId,
          'alat_id': alatId,
          'jumlah': 1,
          'tgl_pinjam': '2026-12-11',
          'batas_kembali': '2026-12-10',
          'tgl_kembali': null,
          'status': 'Dipinjam',
        }),
        throwsA(isA<DatabaseException>()),
      );

      // CHECK status Dipinjam dengan tgl_kembali terisi ditolak
      await expectLater(
        () => db.insert('peminjaman', <String, Object?>{
          'peminjam_id': peminjamId,
          'alat_id': alatId,
          'jumlah': 1,
          'tgl_pinjam': '2026-12-11',
          'batas_kembali': '2026-12-13',
          'tgl_kembali': '2026-12-12',
          'status': 'Dipinjam',
        }),
        throwsA(isA<DatabaseException>()),
      );

      // Insert transaksi valid berhasil
      final pinjamId = await db.insert('peminjaman', <String, Object?>{
        'peminjam_id': peminjamId,
        'alat_id': alatId,
        'jumlah': 2,
        'tgl_pinjam': '2026-12-11',
        'batas_kembali': '2026-12-13',
        'tgl_kembali': null,
        'status': 'Dipinjam',
      });
      expect(pinjamId, greaterThan(0));

      // ON DELETE RESTRICT menolak hapus master yang sudah dipakai transaksi
      await expectLater(
        () => db.delete('alat', where: 'id = ?', whereArgs: <Object?>[alatId]),
        throwsA(isA<DatabaseException>()),
      );
      await expectLater(
        () => db.delete(
          'peminjam',
          where: 'id = ?',
          whereArgs: <Object?>[peminjamId],
        ),
        throwsA(isA<DatabaseException>()),
      );
    },
  );
}
