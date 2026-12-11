import 'package:sqflite/sqflite.dart';

import '../models/peminjaman.dart';
import '../utils/date_helper.dart';
import 'database_helper.dart';

/// DAO untuk transaksi peminjaman dan pengembalian alat laboratorium secara atomik.
class PeminjamanDao {
  const PeminjamanDao();

  static const String statusDipinjam = 'Dipinjam';
  static const String statusDikembalikan = 'Dikembalikan';

  Future<Database> get _database => DatabaseHelper.instance.database;

  /// Mengambil seluruh transaksi peminjaman beserta `nama_alat` dan `nama_peminjam` via JOIN.
  Future<List<Map<String, dynamic>>> getAllPeminjaman() async {
    final db = await _database;
    final rows = await db.rawQuery('''
      SELECT
        p.id,
        p.peminjam_id,
        p.alat_id,
        p.jumlah,
        p.tgl_pinjam,
        p.batas_kembali,
        p.tgl_kembali,
        p.status,
        a.nama AS nama_alat,
        pm.nama AS nama_peminjam
      FROM ${DatabaseHelper.tablePeminjaman} p
      INNER JOIN ${DatabaseHelper.tableAlat} a ON a.id = p.alat_id
      INNER JOIN ${DatabaseHelper.tablePeminjam} pm ON pm.id = p.peminjam_id
      ORDER BY
        CASE WHEN p.status = 'Dipinjam' THEN 0 ELSE 1 END ASC,
        p.batas_kembali ASC,
        p.id DESC
    ''');

    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  /// Mencatat peminjaman baru dan mengurangi stok alat secara atomik dalam satu transaksi.
  /// Melempar [StateError] jika input, FK, kondisi alat, atau stok tidak valid.
  Future<int> insertPeminjaman(Peminjaman peminjaman) async {
    final normalized = _normalizeAndValidateInsert(peminjaman);
    final db = await _database;

    try {
      return await db.transaction((txn) async {
        final peminjamRows = await txn.query(
          DatabaseHelper.tablePeminjam,
          columns: <String>['id', 'nama'],
          where: 'id = ?',
          whereArgs: <Object?>[normalized.peminjamId],
          limit: 1,
        );
        if (peminjamRows.isEmpty) {
          throw StateError('Data peminjam tidak ditemukan.');
        }

        final alatRows = await txn.query(
          DatabaseHelper.tableAlat,
          columns: <String>['id', 'nama', 'stok', 'kondisi'],
          where: 'id = ?',
          whereArgs: <Object?>[normalized.alatId],
          limit: 1,
        );
        if (alatRows.isEmpty) {
          throw StateError('Data alat tidak ditemukan.');
        }

        final alat = alatRows.first;
        final namaAlat = alat['nama'] as String;
        final stokTersedia = alat['stok'] as int;
        final kondisi = alat['kondisi'] as String;

        if (kondisi != 'Baik') {
          throw StateError(
            'Alat "$namaAlat" berstatus $kondisi dan tidak dapat dipinjam.',
          );
        }

        if (stokTersedia < normalized.jumlah) {
          throw StateError(
            'Stok alat "$namaAlat" tidak mencukupi (tersedia: $stokTersedia, diminta: ${normalized.jumlah}).',
          );
        }

        final updatedAlat = await txn.rawUpdate(
          '''
          UPDATE ${DatabaseHelper.tableAlat}
          SET stok = stok - ?
          WHERE id = ? AND kondisi = 'Baik' AND stok >= ?
          ''',
          <Object?>[normalized.jumlah, normalized.alatId, normalized.jumlah],
        );
        if (updatedAlat != 1) {
          throw StateError(
            'Stok alat "$namaAlat" tidak mencukupi atau kondisi alat tidak layak dipinjam.',
          );
        }

        return txn.insert(DatabaseHelper.tablePeminjaman, normalized.toMap());
      });
    } on DatabaseException catch (e) {
      throw _mapDatabaseException(e);
    }
  }

  /// Memproses pengembalian peminjaman secara atomik: cek status masih Dipinjam,
  /// update bersyarat ke Dikembalikan, dan tambah stok alat tepat satu kali.
  Future<void> kembalikanPeminjaman(int id, {DateTime? tanggalKembali}) async {
    if (id <= 0) {
      throw StateError('ID transaksi peminjaman tidak valid.');
    }

    final tglKembaliIso = DateHelper.formatIso(
      tanggalKembali ?? DateHelper.today(),
    );
    final db = await _database;

    try {
      await db.transaction((txn) async {
        final rows = await txn.query(
          DatabaseHelper.tablePeminjaman,
          columns: <String>[
            'id',
            'alat_id',
            'jumlah',
            'tgl_pinjam',
            'status',
            'tgl_kembali',
          ],
          where: 'id = ?',
          whereArgs: <Object?>[id],
          limit: 1,
        );

        if (rows.isEmpty) {
          throw StateError('Data transaksi peminjaman tidak ditemukan.');
        }

        final row = rows.first;
        final status = row['status'] as String;
        final tglKembaliExisting = row['tgl_kembali'] as String?;
        if (status != statusDipinjam || tglKembaliExisting != null) {
          throw StateError('Transaksi peminjaman ini sudah dikembalikan.');
        }

        final tglPinjam = row['tgl_pinjam'] as String;
        if (!DateHelper.isBatasKembaliValid(tglPinjam, tglKembaliIso)) {
          throw StateError(
            'Tanggal kembali ($tglKembaliIso) tidak boleh sebelum tanggal pinjam ($tglPinjam).',
          );
        }

        final updatedPinjam = await txn.update(
          DatabaseHelper.tablePeminjaman,
          <String, Object?>{
            'status': statusDikembalikan,
            'tgl_kembali': tglKembaliIso,
          },
          where: "id = ? AND status = ? AND tgl_kembali IS NULL",
          whereArgs: <Object?>[id, statusDipinjam],
        );
        if (updatedPinjam != 1) {
          throw StateError('Transaksi peminjaman ini sudah dikembalikan.');
        }

        final alatId = row['alat_id'] as int;
        final jumlah = row['jumlah'] as int;
        final updatedAlat = await txn.rawUpdate(
          'UPDATE ${DatabaseHelper.tableAlat} SET stok = stok + ? WHERE id = ?',
          <Object?>[jumlah, alatId],
        );
        if (updatedAlat != 1) {
          throw StateError('Data alat terkait transaksi tidak ditemukan.');
        }
      });
    } on DatabaseException catch (e) {
      throw _mapDatabaseException(e);
    }
  }

  Peminjaman _normalizeAndValidateInsert(Peminjaman peminjaman) {
    if (peminjaman.peminjamId <= 0) {
      throw StateError('Peminjam wajib dipilih.');
    }
    if (peminjaman.alatId <= 0) {
      throw StateError('Alat wajib dipilih.');
    }
    if (peminjaman.jumlah <= 0) {
      throw StateError('Jumlah pinjam harus berupa bilangan bulat positif.');
    }

    final tglPinjam = peminjaman.tglPinjam.trim();
    final batasKembali = peminjaman.batasKembali.trim();
    final status = peminjaman.status.trim();

    try {
      DateHelper.parseIso(tglPinjam);
      DateHelper.parseIso(batasKembali);
    } on FormatException {
      throw StateError(
        'Format tanggal pinjam dan batas kembali harus yyyy-MM-dd.',
      );
    }

    if (!DateHelper.isBatasKembaliValid(tglPinjam, batasKembali)) {
      throw StateError('Batas kembali tidak boleh sebelum tanggal pinjam.');
    }

    if (status != statusDipinjam) {
      throw StateError('Status transaksi baru harus Dipinjam.');
    }

    if (peminjaman.tglKembali != null) {
      throw StateError(
        'Tanggal kembali harus kosong untuk transaksi peminjaman baru.',
      );
    }

    return Peminjaman(
      peminjamId: peminjaman.peminjamId,
      alatId: peminjaman.alatId,
      jumlah: peminjaman.jumlah,
      tglPinjam: tglPinjam,
      batasKembali: batasKembali,
      tglKembali: null,
      status: statusDipinjam,
    );
  }

  StateError _mapDatabaseException(DatabaseException e) {
    final msg = e.toString().toUpperCase();
    if (msg.contains('FOREIGN KEY')) {
      return StateError('Referensi alat atau peminjam tidak valid.');
    }
    if (msg.contains('CHECK')) {
      return StateError(
        'Data transaksi melanggar aturan validasi (jumlah, stok, atau tanggal).',
      );
    }
    return StateError('Gagal memproses transaksi peminjaman di database.');
  }
}
