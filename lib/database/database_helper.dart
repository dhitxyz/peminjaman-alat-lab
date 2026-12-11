import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Pengelola koneksi dan skema SQLite lokal (versi 1) untuk seluruh DAO.
class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const String defaultDatabaseName = 'peminjaman_alat_lab.db';
  static const int databaseVersion = 1;

  static const String tableAlat = 'alat';
  static const String tablePeminjam = 'peminjam';
  static const String tablePeminjaman = 'peminjaman';

  Database? _database;
  Future<Database>? _openingDatabase;
  String _databaseName = defaultDatabaseName;
  String? _customPath;

  /// Mengembalikan instance [Database] aktif, membuka dan menginisialisasi jika belum terbuka.
  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    _openingDatabase ??= _initDatabase();
    try {
      _database = await _openingDatabase!;
      return _database!;
    } finally {
      _openingDatabase = null;
    }
  }

  /// Menghitung path database yang digunakan saat ini.
  Future<String> resolveDatabasePath() async {
    if (_customPath != null) {
      return _customPath!;
    }
    final databasesDir = await getDatabasesPath();
    return p.join(databasesDir, _databaseName);
  }

  Future<Database> _initDatabase() async {
    final dbPath = await resolveDatabasePath();
    return openDatabase(
      dbPath,
      version: databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE alat(
        id INTEGER PRIMARY KEY,
        kode TEXT UNIQUE NOT NULL,
        nama TEXT NOT NULL,
        kategori TEXT NOT NULL,
        stok INTEGER NOT NULL CHECK(stok >= 0),
        kondisi TEXT NOT NULL CHECK(kondisi IN ('Baik','Rusak'))
      )
    ''');

    await db.execute('''
      CREATE TABLE peminjam(
        id INTEGER PRIMARY KEY,
        nim TEXT UNIQUE NOT NULL,
        nama TEXT NOT NULL,
        prodi TEXT NOT NULL,
        no_hp TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE peminjaman(
        id INTEGER PRIMARY KEY,
        peminjam_id INTEGER NOT NULL REFERENCES peminjam(id) ON DELETE RESTRICT,
        alat_id INTEGER NOT NULL REFERENCES alat(id) ON DELETE RESTRICT,
        jumlah INTEGER NOT NULL CHECK(jumlah > 0),
        tgl_pinjam TEXT NOT NULL,
        batas_kembali TEXT NOT NULL,
        tgl_kembali TEXT,
        status TEXT NOT NULL CHECK(status IN ('Dipinjam','Dikembalikan')),
        CHECK(batas_kembali >= tgl_pinjam),
        CHECK(
          (status = 'Dipinjam' AND tgl_kembali IS NULL) OR
          (status = 'Dikembalikan' AND tgl_kembali IS NOT NULL AND tgl_kembali >= tgl_pinjam)
        )
      )
    ''');

    await db.execute('CREATE INDEX idx_pinjam_alat ON peminjaman(alat_id)');
    await db.execute(
      'CREATE INDEX idx_pinjam_peminjam ON peminjaman(peminjam_id)',
    );
    await db.execute(
      'CREATE INDEX idx_pinjam_status_tanggal ON peminjaman(status,batas_kembali)',
    );
  }

  /// Menutup koneksi database yang sedang terbuka.
  Future<void> close() async {
    final db = _database;
    _database = null;
    _openingDatabase = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  /// Konfigurasi database uji terisolasi sebelum dibuka (khusus integration_test).
  /// Tidak pernah menyentuh file database produksi.
  Future<void> configureForTest({
    String? databaseName,
    String? customPath,
  }) async {
    if (databaseName == null && customPath == null) {
      throw ArgumentError(
        'Harus mengisi databaseName atau customPath untuk database uji.',
      );
    }
    if (databaseName == defaultDatabaseName && customPath == null) {
      throw ArgumentError(
        'Database uji tidak boleh memakai nama database produksi.',
      );
    }
    await close();
    _customPath = customPath;
    _databaseName = databaseName ?? defaultDatabaseName;
  }

  /// Menghapus database uji terisolasi saat ini dan mengembalikan konfigurasi ke default.
  Future<void> resetForTest({bool deleteFile = true}) async {
    final isIsolatedTestDb =
        _customPath != null || _databaseName != defaultDatabaseName;
    final pathToDelete = (deleteFile && isIsolatedTestDb)
        ? await resolveDatabasePath()
        : null;

    await close();

    if (pathToDelete != null && pathToDelete != inMemoryDatabasePath) {
      await deleteDatabase(pathToDelete);
    }

    _customPath = null;
    _databaseName = defaultDatabaseName;
  }
}
