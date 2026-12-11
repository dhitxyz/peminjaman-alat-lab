import 'package:sqflite/sqflite.dart';

import '../models/alat.dart';
import 'database_helper.dart';

/// DAO untuk operasi CRUD dan validasi bisnis tabel `alat`.
class AlatDao {
  const AlatDao();

  static const Set<String> _kondisiValid = <String>{'Baik', 'Rusak'};

  Future<Database> get _database => DatabaseHelper.instance.database;

  /// Mengambil seluruh data alat, dengan pencarian opsional berdasarkan nama atau kode.
  Future<List<Alat>> getAllAlat({String? keyword}) async {
    final db = await _database;
    final trimmed = keyword?.trim() ?? '';

    final List<Map<String, Object?>> rows;
    if (trimmed.isEmpty) {
      rows = await db.query(
        DatabaseHelper.tableAlat,
        orderBy: 'nama COLLATE NOCASE ASC, kode COLLATE NOCASE ASC',
      );
    } else {
      final pattern = '%${trimmed.toLowerCase()}%';
      rows = await db.query(
        DatabaseHelper.tableAlat,
        where: 'LOWER(nama) LIKE ? OR LOWER(kode) LIKE ?',
        whereArgs: <Object?>[pattern, pattern],
        orderBy: 'nama COLLATE NOCASE ASC, kode COLLATE NOCASE ASC',
      );
    }

    return rows.map(Alat.fromMap).toList();
  }

  /// Menambahkan data alat baru setelah normalisasi dan validasi bisnis.
  Future<int> insertAlat(Alat alat) async {
    final normalized = _normalizeAndValidate(alat, includeId: false);
    final db = await _database;

    try {
      return await db.transaction((txn) async {
        final duplicate = await _isKodeTerpakai(txn, normalized.kode);
        if (duplicate) {
          throw StateError('Kode alat "${normalized.kode}" sudah digunakan.');
        }

        return txn.insert(DatabaseHelper.tableAlat, normalized.toMap());
      });
    } on DatabaseException catch (e) {
      throw _mapDatabaseException(e, kode: normalized.kode);
    }
  }

  /// Memperbarui data alat dengan pengecekan kode unik dan proteksi pinjaman aktif.
  Future<int> updateAlat(Alat alat) async {
    final id = alat.id;
    if (id == null) {
      throw StateError('ID alat wajib tersedia untuk mengubah data.');
    }

    final normalized = _normalizeAndValidate(alat, includeId: true);
    final db = await _database;

    try {
      return await db.transaction((txn) async {
        final existingRows = await txn.query(
          DatabaseHelper.tableAlat,
          where: 'id = ?',
          whereArgs: <Object?>[id],
          limit: 1,
        );
        if (existingRows.isEmpty) {
          throw StateError('Data alat tidak ditemukan.');
        }

        final existing = Alat.fromMap(existingRows.first);

        final duplicate = await _isKodeTerpakai(
          txn,
          normalized.kode,
          exceptId: id,
        );
        if (duplicate) {
          throw StateError(
            'Kode alat "${normalized.kode}" sudah digunakan oleh alat lain.',
          );
        }

        final stokBerubah = normalized.stok != existing.stok;
        final kondisiBerubah = normalized.kondisi != existing.kondisi;
        if ((stokBerubah || kondisiBerubah) &&
            await _hasPinjamanAktif(txn, id)) {
          throw StateError(
            'Stok dan kondisi alat tidak dapat diubah saat masih ada peminjaman aktif.',
          );
        }

        final values = <String, Object?>{
          'kode': normalized.kode,
          'nama': normalized.nama,
          'kategori': normalized.kategori,
          'stok': normalized.stok,
          'kondisi': normalized.kondisi,
        };

        return txn.update(
          DatabaseHelper.tableAlat,
          values,
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
      });
    } on DatabaseException catch (e) {
      throw _mapDatabaseException(e, kode: normalized.kode);
    }
  }

  /// Menghapus alat jika tidak memiliki riwayat pada tabel `peminjaman`.
  Future<int> deleteAlat(int id) async {
    final db = await _database;

    try {
      return await db.transaction((txn) async {
        if (await _hasRiwayatTransaksi(txn, id)) {
          throw StateError(
            'Alat tidak dapat dihapus karena sudah digunakan dalam riwayat peminjaman.',
          );
        }

        final deletedCount = await txn.delete(
          DatabaseHelper.tableAlat,
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
        if (deletedCount == 0) {
          throw StateError('Data alat tidak ditemukan.');
        }

        return deletedCount;
      });
    } on DatabaseException catch (e) {
      throw _mapDatabaseException(e);
    }
  }

  /// Mengembalikan `true` jika alat pernah atau sedang digunakan pada transaksi peminjaman.
  Future<bool> isAlatDipakai(int id) async {
    final db = await _database;
    return _hasRiwayatTransaksi(db, id);
  }

  Alat _normalizeAndValidate(Alat alat, {required bool includeId}) {
    final kode = alat.kode.trim().toUpperCase();
    final nama = alat.nama.trim();
    final kategori = alat.kategori.trim();
    final kondisi = alat.kondisi.trim();

    if (kode.isEmpty) {
      throw StateError('Kode alat wajib diisi.');
    }
    if (nama.isEmpty) {
      throw StateError('Nama alat wajib diisi.');
    }
    if (kategori.isEmpty) {
      throw StateError('Kategori alat wajib diisi.');
    }
    if (alat.stok < 0) {
      throw StateError('Stok alat harus berupa bilangan bulat minimal 0.');
    }
    if (!_kondisiValid.contains(kondisi)) {
      throw StateError('Kondisi alat harus Baik atau Rusak.');
    }

    return Alat(
      id: includeId ? alat.id : null,
      kode: kode,
      nama: nama,
      kategori: kategori,
      stok: alat.stok,
      kondisi: kondisi,
    );
  }

  Future<bool> _isKodeTerpakai(
    DatabaseExecutor executor,
    String kode, {
    int? exceptId,
  }) async {
    final rows = exceptId == null
        ? await executor.query(
            DatabaseHelper.tableAlat,
            columns: const <String>['id'],
            where: 'UPPER(kode) = ?',
            whereArgs: <Object?>[kode],
            limit: 1,
          )
        : await executor.query(
            DatabaseHelper.tableAlat,
            columns: const <String>['id'],
            where: 'UPPER(kode) = ? AND id != ?',
            whereArgs: <Object?>[kode, exceptId],
            limit: 1,
          );
    return rows.isNotEmpty;
  }

  Future<bool> _hasRiwayatTransaksi(DatabaseExecutor executor, int id) async {
    final rows = await executor.query(
      DatabaseHelper.tablePeminjaman,
      columns: const <String>['id'],
      where: 'alat_id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<bool> _hasPinjamanAktif(DatabaseExecutor executor, int id) async {
    final rows = await executor.query(
      DatabaseHelper.tablePeminjaman,
      columns: const <String>['id'],
      where: 'alat_id = ? AND status = ?',
      whereArgs: <Object?>[id, 'Dipinjam'],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  StateError _mapDatabaseException(DatabaseException e, {String? kode}) {
    if (e.isUniqueConstraintError()) {
      final label = kode != null ? ' "$kode"' : '';
      return StateError('Kode alat$label sudah digunakan.');
    }

    final message = e.toString().toUpperCase();
    if (message.contains('FOREIGN KEY')) {
      return StateError(
        'Alat tidak dapat dihapus karena sudah digunakan dalam riwayat peminjaman.',
      );
    }
    if (message.contains('CHECK')) {
      return StateError(
        'Data alat tidak memenuhi ketentuan stok atau kondisi yang valid.',
      );
    }

    return StateError('Gagal memproses data alat di database.');
  }
}
