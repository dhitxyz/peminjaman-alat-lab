import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/peminjaman_dao.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/detail_peminjaman_page.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/peminjaman_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';
import 'package:peminjaman_alat_lab/utils/date_helper.dart';
import 'package:peminjaman_alat_lab/widgets/status_badge.dart';

class _FakePeminjamanDao extends PeminjamanDao {
  _FakePeminjamanDao(this._rows);

  final List<Map<String, dynamic>> _rows;

  @override
  Future<List<Map<String, dynamic>>> getAllPeminjaman() async => _rows;
}

void main() {
  final hariIniMalam = DateTime(2026, 12, 11, 23, 59);

  const transaksiTenggatHariIni = <String, dynamic>{
    'id': 1,
    'peminjam_id': 1,
    'alat_id': 1,
    'jumlah': 1,
    'tgl_pinjam': '2026-12-09',
    'batas_kembali': '2026-12-11',
    'tgl_kembali': null,
    'status': 'Dipinjam',
    'nama_alat': 'Alat Tenggat Hari Ini',
    'nama_peminjam': 'Peminjam Satu',
  };

  const transaksiTenggatKemarin = <String, dynamic>{
    'id': 2,
    'peminjam_id': 2,
    'alat_id': 2,
    'jumlah': 1,
    'tgl_pinjam': '2026-12-08',
    'batas_kembali': '2026-12-10',
    'tgl_kembali': null,
    'status': 'Dipinjam',
    'nama_alat': 'Alat Tenggat Kemarin',
    'nama_peminjam': 'Peminjam Dua',
  };

  const transaksiSudahKembaliLewatTenggat = <String, dynamic>{
    'id': 3,
    'peminjam_id': 3,
    'alat_id': 3,
    'jumlah': 1,
    'tgl_pinjam': '2026-12-01',
    'batas_kembali': '2026-12-05',
    'tgl_kembali': '2026-12-07',
    'status': 'Dikembalikan',
    'nama_alat': 'Alat Sudah Kembali',
    'nama_peminjam': 'Peminjam Tiga',
  };

  group('C7: DateHelper status tampilan & hari terlambat', () {
    test('tenggat hari ini tidak terlambat meski jam 23:59', () {
      expect(
        DateHelper.hitungHariTerlambat(
          '2026-12-11',
          status: 'Dipinjam',
          hariIni: hariIniMalam,
        ),
        0,
      );
      expect(
        DateHelper.statusTampilan(
          status: 'Dipinjam',
          batasKembali: '2026-12-11',
          hariIni: hariIniMalam,
        ),
        'Dipinjam',
      );
      expect(
        DateHelper.labelStatusTampilan(
          status: 'Dipinjam',
          batasKembali: '2026-12-11',
          hariIni: hariIniMalam,
        ),
        'Dipinjam',
      );
    });

    test('tenggat kemarin dihitung terlambat tepat 1 hari', () {
      expect(
        DateHelper.hitungHariTerlambat(
          '2026-12-10',
          status: 'Dipinjam',
          hariIni: hariIniMalam,
        ),
        1,
      );
      expect(
        DateHelper.statusTampilan(
          status: 'Dipinjam',
          batasKembali: '2026-12-10',
          hariIni: hariIniMalam,
        ),
        'Terlambat',
      );
      expect(
        DateHelper.labelStatusTampilan(
          status: 'Dipinjam',
          batasKembali: '2026-12-10',
          hariIni: hariIniMalam,
        ),
        'Terlambat 1 hari',
      );
    });

    test('transaksi sudah Dikembalikan tidak pernah berlabel Terlambat', () {
      expect(
        DateHelper.hitungHariTerlambat(
          '2026-12-05',
          status: 'Dikembalikan',
          hariIni: hariIniMalam,
        ),
        0,
      );
      expect(
        DateHelper.statusTampilan(
          status: 'Dikembalikan',
          batasKembali: '2026-12-05',
          hariIni: hariIniMalam,
        ),
        'Dikembalikan',
      );
      expect(
        DateHelper.labelStatusTampilan(
          status: 'Dikembalikan',
          batasKembali: '2026-12-05',
          hariIni: hariIniMalam,
        ),
        'Dikembalikan',
      );
    });
  });

  group('C7: Tampilan keterlambatan pada Daftar & Detail', () {
    testWidgets(
      'PeminjamanPage menampilkan Dipinjam untuk tenggat hari ini, Terlambat 1 hari untuk kemarin, dan Dikembalikan tanpa label Terlambat',
      (WidgetTester tester) async {
        final dao = _FakePeminjamanDao(const <Map<String, dynamic>>[
          transaksiTenggatHariIni,
          transaksiTenggatKemarin,
          transaksiSudahKembaliLewatTenggat,
        ]);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: PeminjamanPage(dao: dao, hariIni: hariIniMalam),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(StatusBadge),
            matching: find.text('Dipinjam'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(StatusBadge),
            matching: find.text('Terlambat 1 hari'),
          ),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.text('Alat Sudah Kembali'),
          200,
          scrollable: find.descendant(
            of: find.byKey(const Key('list_peminjaman')),
            matching: find.byType(Scrollable),
          ),
        );
        expect(
          find.descendant(
            of: find.byType(StatusBadge),
            matching: find.text('Dikembalikan'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'DetailPeminjamanPage konsisten untuk tenggat hari ini, kemarin (1 hari), dan sudah dikembalikan',
      (WidgetTester tester) async {
        // 1. Tenggat hari ini -> Dipinjam, tidak terlambat
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: DetailPeminjamanPage(
              transaksi: transaksiTenggatHariIni,
              hariIni: hariIniMalam,
            ),
          ),
        );
        expect(find.text('Dipinjam'), findsNWidgets(2));
        expect(find.textContaining('Terlambat'), findsNothing);

        // 2. Tenggat kemarin -> Terlambat 1 hari, status Terlambat, keterlambatan 1 hari
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: DetailPeminjamanPage(
              key: const ValueKey<String>('kemarin'),
              transaksi: transaksiTenggatKemarin,
              hariIni: hariIniMalam,
            ),
          ),
        );
        expect(find.text('Terlambat 1 hari'), findsOneWidget);
        expect(find.text('Terlambat'), findsOneWidget);
        expect(find.text('1 hari'), findsOneWidget);

        // 3. Sudah kembali lewat tenggat -> Dikembalikan, tidak berlabel Terlambat
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: DetailPeminjamanPage(
              key: const ValueKey<String>('kembali'),
              transaksi: transaksiSudahKembaliLewatTenggat,
              hariIni: hariIniMalam,
            ),
          ),
        );
        expect(find.text('Dikembalikan'), findsNWidgets(2));
        expect(find.textContaining('Terlambat'), findsNothing);
      },
    );
  });
}
