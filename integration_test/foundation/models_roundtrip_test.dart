import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/models/peminjaman.dart';
import 'package:peminjaman_alat_lab/utils/date_helper.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_f3_models_roundtrip.db';

  setUp(() async {
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
  });

  tearDown(() async {
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
  });

  testWidgets('F3: Tiga model round-trip toMap/fromMap di SQLite Android', (
    WidgetTester tester,
  ) async {
    final db = await DatabaseHelper.instance.database;

    const alatInput = Alat(
      kode: 'ALT-101',
      nama: 'Multimeter Digital',
      kategori: 'Elektronika',
      stok: 4,
      kondisi: 'Baik',
    );
    final alatId = await db.insert(DatabaseHelper.tableAlat, alatInput.toMap());
    final alatRows = await db.query(
      DatabaseHelper.tableAlat,
      where: 'id = ?',
      whereArgs: <Object?>[alatId],
    );
    final alatLoaded = Alat.fromMap(alatRows.first);
    expect(alatLoaded, alatInput.copyWith(id: alatId));

    const peminjamInput = Peminjam(
      nim: '0023010099',
      nama: 'Putu Adi',
      prodi: 'Sistem Informasi',
      noHp: '081999888777',
    );
    final peminjamId = await db.insert(
      DatabaseHelper.tablePeminjam,
      peminjamInput.toMap(),
    );
    final peminjamRows = await db.query(
      DatabaseHelper.tablePeminjam,
      where: 'id = ?',
      whereArgs: <Object?>[peminjamId],
    );
    final peminjamLoaded = Peminjam.fromMap(peminjamRows.first);
    expect(peminjamLoaded, peminjamInput.copyWith(id: peminjamId));
    expect(peminjamLoaded.nim, '0023010099');
    expect(peminjamLoaded.noHp, '081999888777');

    final tglPinjam = DateHelper.formatIso(DateTime(2026, 12, 11));
    final batasKembali = DateHelper.formatIso(DateTime(2026, 12, 14));
    final pinjamInput = Peminjaman(
      peminjamId: peminjamId,
      alatId: alatId,
      jumlah: 2,
      tglPinjam: tglPinjam,
      batasKembali: batasKembali,
      status: 'Dipinjam',
    );
    final pinjamId = await db.insert(
      DatabaseHelper.tablePeminjaman,
      pinjamInput.toMap(),
    );
    final pinjamRows = await db.query(
      DatabaseHelper.tablePeminjaman,
      where: 'id = ?',
      whereArgs: <Object?>[pinjamId],
    );
    final pinjamLoaded = Peminjaman.fromMap(pinjamRows.first);
    expect(pinjamLoaded, pinjamInput.copyWith(id: pinjamId));
    expect(DateHelper.parseIso(pinjamLoaded.tglPinjam), DateTime(2026, 12, 11));
    expect(
      DateHelper.parseIso(pinjamLoaded.batasKembali),
      DateTime(2026, 12, 14),
    );
  });
}
