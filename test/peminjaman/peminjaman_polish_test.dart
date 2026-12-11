import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/database/peminjaman_dao.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/detail_peminjaman_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/form_peminjaman_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/peminjaman_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

class _FakeAlatDao extends AlatDao {
  const _FakeAlatDao();

  @override
  Future<List<Alat>> getAllAlat({String? keyword}) async => const <Alat>[
    Alat(
      id: 1,
      kode: 'ALT-001',
      nama: 'Spektrofotometer UV-Vis Laboratorium Kimia Dasar',
      kategori: 'Kimia Analitik',
      stok: 5,
      kondisi: 'Baik',
    ),
  ];
}

class _FakePeminjamDao extends PeminjamDao {
  const _FakePeminjamDao();

  @override
  Future<List<Peminjam>> getAllPeminjam({String? keyword}) async =>
      const <Peminjam>[
        Peminjam(
          id: 1,
          nim: '2301010001',
          nama: 'I Gusti Ngurah Made Putra Wijaya',
          prodi: 'Sistem Informasi',
          noHp: '081234567890',
        ),
      ];
}

class _FakePeminjamanDao extends PeminjamanDao {
  const _FakePeminjamanDao(this._rows);

  final List<Map<String, dynamic>> _rows;

  @override
  Future<List<Map<String, dynamic>>> getAllPeminjaman() async => _rows;
}

void main() {
  const sampleRow = <String, dynamic>{
    'id': 1,
    'peminjam_id': 1,
    'alat_id': 1,
    'jumlah': 2,
    'tgl_pinjam': '2026-12-01',
    'batas_kembali': '2026-12-05',
    'tgl_kembali': null,
    'status': 'Dipinjam',
    'nama_alat': 'Spektrofotometer UV-Vis Laboratorium Kimia Dasar',
    'nama_peminjam': 'I Gusti Ngurah Made Putra Wijaya',
  };

  Widget buildSmallScaledApp(Widget home) {
    return MediaQuery(
      data: const MediaQueryData(
        size: Size(320, 568),
        textScaler: TextScaler.linear(1.5),
      ),
      child: MaterialApp(theme: AppTheme.lightTheme, home: home),
    );
  }

  group('C8: Responsivitas layar kecil (320x568) & skala font 1.5x', () {
    testWidgets('PeminjamanPage tampil rapi tanpa overflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildSmallScaledApp(
          PeminjamanPage(
            dao: const _FakePeminjamanDao(<Map<String, dynamic>>[sampleRow]),
            alatDao: const _FakeAlatDao(),
            peminjamDao: const _FakePeminjamDao(),
            hariIni: DateTime(2026, 12, 11),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Terlambat 6 hari'), findsOneWidget);
    });

    testWidgets('FormPeminjamanPage dapat digulir dan tampil tanpa overflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildSmallScaledApp(
          FormPeminjamanPage(
            alatDao: const _FakeAlatDao(),
            peminjamDao: const _FakePeminjamDao(),
            peminjamanDao: const _FakePeminjamanDao(<Map<String, dynamic>>[]),
            hariIni: DateTime(2026, 12, 11),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('button_simpan_peminjaman')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'DetailPeminjamanPage dan dialog konfirmasi tampil tanpa overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildSmallScaledApp(
            DetailPeminjamanPage(
              transaksi: sampleRow,
              dao: const _FakePeminjamanDao(<Map<String, dynamic>>[]),
              hariIni: DateTime(2026, 12, 11),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(
          find.byKey(const Key('button_kembalikan_alat')),
        );
        await tester.tap(find.byKey(const Key('button_kembalikan_alat')));
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi Pengembalian'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
