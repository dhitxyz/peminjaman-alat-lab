import 'package:sqflite/sqflite.dart';

import '../utils/date_helper.dart';
import 'database_helper.dart';
import 'peminjaman_dao.dart';

/// DAO ringkasan Dashboard untuk menghitung total jenis alat, unit dipinjam, dan pinjaman terlambat.
class DashboardDao {
  const DashboardDao();

  static const String keyTotalJenisAlat = 'totalJenisAlat';
  static const String keyTotalUnitDipinjam = 'totalUnitDipinjam';
  static const String keyTotalTerlambat = 'totalTerlambat';

  Future<Database> get _database => DatabaseHelper.instance.database;

  /// Mengembalikan ringkasan angka Dashboard:
  /// - `totalJenisAlat`: COUNT baris pada tabel `alat`
  /// - `totalUnitDipinjam`: SUM(`jumlah`) pada transaksi berstatus `Dipinjam`
  /// - `totalTerlambat`: COUNT transaksi berstatus `Dipinjam` dengan `batas_kembali < hariIni`
  Future<Map<String, int>> getRingkasan({DateTime? hariIni}) async {
    final db = await _database;
    final todayIso = DateHelper.todayIso(now: hariIni);

    final jenisAlatResult = await db.rawQuery(
      'SELECT COUNT(*) FROM ${DatabaseHelper.tableAlat}',
    );
    final unitDipinjamResult = await db.rawQuery(
      'SELECT COALESCE(SUM(jumlah), 0) FROM ${DatabaseHelper.tablePeminjaman} WHERE status = ?',
      <Object?>[PeminjamanDao.statusDipinjam],
    );
    final terlambatResult = await db.rawQuery(
      'SELECT COUNT(*) FROM ${DatabaseHelper.tablePeminjaman} WHERE status = ? AND batas_kembali < ?',
      <Object?>[PeminjamanDao.statusDipinjam, todayIso],
    );

    return <String, int>{
      keyTotalJenisAlat: Sqflite.firstIntValue(jenisAlatResult) ?? 0,
      keyTotalUnitDipinjam: Sqflite.firstIntValue(unitDipinjamResult) ?? 0,
      keyTotalTerlambat: Sqflite.firstIntValue(terlambatResult) ?? 0,
    };
  }
}
