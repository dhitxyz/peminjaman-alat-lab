import 'package:sqflite/sqflite.dart';

import '../models/peminjam.dart';
import 'database_helper.dart';

/// DAO untuk operasi CRUD dan validasi bisnis tabel `peminjam`.
class PeminjamDao {
  const PeminjamDao();

  static final RegExp _digitsOnlyPattern = RegExp(r'^[0-9]+$');

  Future<Database> get _database => DatabaseHelper.instance.database;

  /// Mengambil seluruh data peminjam, dengan pencarian opsional berdasarkan nama atau NIM.
  Future<List<Peminjam>> getAllPeminjam({String? keyword}) async {
    final db = await _database;
    final trimmed = keyword?.trim() ?? '';

    final List<Map<String, Object?>> rows;
    if (trimmed.isEmpty) {
      rows = await db.query(
        DatabaseHelper.tablePeminjam,
        orderBy: 'nama COLLATE NOCASE ASC, nim COLLATE NOCASE ASC',
      );
    } else {
      final pattern = '%${trimmed.toLowerCase()}%';
      rows = await db.query(
        DatabaseHelper.tablePeminjam,
        where: 'LOWER(nama) LIKE ? OR LOWER(nim) LIKE ?',
        whereArgs: <Object?>[pattern, pattern],
        orderBy: 'nama COLLATE NOCASE ASC, nim COLLATE NOCASE ASC',
      );
    }

    return rows.map(Peminjam.fromMap).toList();
  }

  /// Menambahkan data peminjam baru setelah normalisasi, validasi, dan cek keunikan NIM.
  Future<int> insertPeminjam(Peminjam peminjam) async {
    final normalized = _normalizeAndValidate(peminjam, includeId: false);
    final db = await _database;

    try {
      return await db.transaction((txn) async {
        final duplicate = await _isNimTerpakai(txn, normalized.nim);
        if (duplicate) {
          throw StateError('NIM "${normalized.nim}" sudah digunakan.');
        }

        return txn.insert(DatabaseHelper.tablePeminjam, normalized.toMap());
      });
    } on DatabaseException catch (e) {
      throw _mapDatabaseException(e, nim: normalized.nim);
    }
  }

  /// Memperbarui data peminjam dengan validasi dan cek keunikan NIM terhadap peminjam lain.
  Future<int> updatePeminjam(Peminjam peminjam) async {
    final id = peminjam.id;
    if (id == null) {
      throw StateError('ID peminjam wajib tersedia untuk mengubah data.');
    }

    final normalized = _normalizeAndValidate(peminjam, includeId: true);
    final db = await _database;

    try {
      return await db.transaction((txn) async {
        final existingRows = await txn.query(
          DatabaseHelper.tablePeminjam,
          columns: const <String>['id'],
          where: 'id = ?',
          whereArgs: <Object?>[id],
          limit: 1,
        );
        if (existingRows.isEmpty) {
          throw StateError('Data peminjam tidak ditemukan.');
        }

        final duplicate = await _isNimTerpakai(
          txn,
          normalized.nim,
          exceptId: id,
        );
        if (duplicate) {
          throw StateError(
            'NIM "${normalized.nim}" sudah digunakan oleh peminjam lain.',
          );
        }

        final values = <String, Object?>{
          'nim': normalized.nim,
          'nama': normalized.nama,
          'prodi': normalized.prodi,
          'no_hp': normalized.noHp,
        };

        return txn.update(
          DatabaseHelper.tablePeminjam,
          values,
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
      });
    } on DatabaseException catch (e) {
      throw _mapDatabaseException(e, nim: normalized.nim);
    }
  }

  /// Menghapus peminjam jika tidak memiliki riwayat pada tabel `peminjaman`.
  Future<int> deletePeminjam(int id) async {
    final db = await _database;

    try {
      return await db.transaction((txn) async {
        if (await _hasRiwayatTransaksi(txn, id)) {
          throw StateError(
            'Peminjam tidak dapat dihapus karena sudah memiliki riwayat peminjaman.',
          );
        }

        final deletedCount = await txn.delete(
          DatabaseHelper.tablePeminjam,
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
        if (deletedCount == 0) {
          throw StateError('Data peminjam tidak ditemukan.');
        }

        return deletedCount;
      });
    } on DatabaseException catch (e) {
      throw _mapDatabaseException(e);
    }
  }

  /// Mengembalikan `true` jika NIM sudah digunakan pada tabel `peminjam`.
  Future<bool> isNimTerpakai(String nim, {int? exceptId}) async {
    final trimmed = nim.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    final db = await _database;
    return _isNimTerpakai(db, trimmed, exceptId: exceptId);
  }

  /// Mengembalikan `true` jika peminjam pernah atau sedang tercatat pada transaksi peminjaman.
  Future<bool> isPeminjamPunyaRiwayat(int id) async {
    final db = await _database;
    return _hasRiwayatTransaksi(db, id);
  }

  Peminjam _normalizeAndValidate(Peminjam peminjam, {required bool includeId}) {
    final nim = peminjam.nim.trim();
    final nama = peminjam.nama.trim();
    final prodi = peminjam.prodi.trim();
    final noHp = peminjam.noHp.trim();

    if (nim.isEmpty) {
      throw StateError('NIM wajib diisi.');
    }
    if (!_digitsOnlyPattern.hasMatch(nim)) {
      throw StateError('NIM harus berupa angka tanpa huruf atau simbol.');
    }
    if (nama.isEmpty) {
      throw StateError('Nama peminjam wajib diisi.');
    }
    if (prodi.isEmpty) {
      throw StateError('Program studi wajib diisi.');
    }
    if (noHp.isEmpty) {
      throw StateError('Nomor HP wajib diisi.');
    }
    if (!_digitsOnlyPattern.hasMatch(noHp)) {
      throw StateError('Nomor HP harus berupa angka tanpa huruf atau simbol.');
    }

    return Peminjam(
      id: includeId ? peminjam.id : null,
      nim: nim,
      nama: nama,
      prodi: prodi,
      noHp: noHp,
    );
  }

  Future<bool> _isNimTerpakai(
    DatabaseExecutor executor,
    String nim, {
    int? exceptId,
  }) async {
    final rows = exceptId == null
        ? await executor.query(
            DatabaseHelper.tablePeminjam,
            columns: const <String>['id'],
            where: 'nim = ?',
            whereArgs: <Object?>[nim],
            limit: 1,
          )
        : await executor.query(
            DatabaseHelper.tablePeminjam,
            columns: const <String>['id'],
            where: 'nim = ? AND id != ?',
            whereArgs: <Object?>[nim, exceptId],
            limit: 1,
          );
    return rows.isNotEmpty;
  }

  Future<bool> _hasRiwayatTransaksi(DatabaseExecutor executor, int id) async {
    final rows = await executor.query(
      DatabaseHelper.tablePeminjaman,
      columns: const <String>['id'],
      where: 'peminjam_id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  StateError _mapDatabaseException(DatabaseException e, {String? nim}) {
    if (e.isUniqueConstraintError()) {
      final label = nim != null ? ' "$nim"' : '';
      return StateError('NIM$label sudah digunakan.');
    }

    final message = e.toString().toUpperCase();
    if (message.contains('FOREIGN KEY')) {
      return StateError(
        'Peminjam tidak dapat dihapus karena sudah memiliki riwayat peminjaman.',
      );
    }
    if (message.contains('NOT NULL') || message.contains('CHECK')) {
      return StateError('Data peminjam tidak memenuhi ketentuan yang valid.');
    }

    return StateError('Gagal memproses data peminjam di database.');
  }
}
