import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/database/peminjaman_dao.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/models/peminjaman.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/peminjaman_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';
import 'package:peminjaman_alat_lab/widgets/status_badge.dart';

class _FakePeminjamanDao extends PeminjamanDao {
  _FakePeminjamanDao(this._onGetAll, {this.onInsert});

  final Future<List<Map<String, dynamic>>> Function() _onGetAll;
  final Future<int> Function(Peminjaman peminjaman)? onInsert;

  @override
  Future<List<Map<String, dynamic>>> getAllPeminjaman() => _onGetAll();

  @override
  Future<int> insertPeminjaman(Peminjaman peminjaman) async {
    if (onInsert != null) {
      return onInsert!(peminjaman);
    }
    return 1;
  }
}

class _FakeAlatDao extends AlatDao {
  _FakeAlatDao(this._items);

  final List<Alat> _items;

  @override
  Future<List<Alat>> getAllAlat({String? keyword}) async => _items;
}

class _FakePeminjamDao extends PeminjamDao {
  _FakePeminjamDao(this._items);

  final List<Peminjam> _items;

  @override
  Future<List<Peminjam>> getAllPeminjam({String? keyword}) async => _items;
}

void main() {
  group('C2: PeminjamanPage', () {
    testWidgets('menampilkan loading state sebelum data selesai dimuat', (
      WidgetTester tester,
    ) async {
      final completer = Completer<List<Map<String, dynamic>>>();
      final dao = _FakePeminjamanDao(() => completer.future);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PeminjamanPage(dao: dao),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Memuat data peminjaman...'), findsOneWidget);

      completer.complete(const <Map<String, dynamic>>[]);
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('menampilkan empty state yang jelas saat data kosong', (
      WidgetTester tester,
    ) async {
      final dao = _FakePeminjamanDao(
        () async => const <Map<String, dynamic>>[],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PeminjamanPage(dao: dao),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada transaksi peminjaman'), findsOneWidget);
      expect(
        find.text(
          'Daftar transaksi peminjaman alat laboratorium akan tampil di sini.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'menampilkan hasil JOIN nama alat/peminjam, status, keterlambatan, dan tanggal',
      (WidgetTester tester) async {
        final dao = _FakePeminjamanDao(
          () async => <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 1,
              'peminjam_id': 1,
              'alat_id': 1,
              'jumlah': 2,
              'tgl_pinjam': '2026-12-10',
              'batas_kembali': '2026-12-12',
              'tgl_kembali': null,
              'status': 'Dipinjam',
              'nama_alat': 'Mikroskop Digital',
              'nama_peminjam': 'Ni Luh Sari',
            },
            <String, dynamic>{
              'id': 2,
              'peminjam_id': 2,
              'alat_id': 2,
              'jumlah': 1,
              'tgl_pinjam': '2026-12-07',
              'batas_kembali': '2026-12-09',
              'tgl_kembali': null,
              'status': 'Dipinjam',
              'nama_alat': 'Osiloskop',
              'nama_peminjam': 'I Made Putra',
            },
            <String, dynamic>{
              'id': 3,
              'peminjam_id': 3,
              'alat_id': 3,
              'jumlah': 3,
              'tgl_pinjam': '2026-12-01',
              'batas_kembali': '2026-12-05',
              'tgl_kembali': '2026-12-04',
              'status': 'Dikembalikan',
              'nama_alat': 'Multimeter',
              'nama_peminjam': 'Putu Adi',
            },
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: PeminjamanPage(dao: dao, hariIni: DateTime(2026, 12, 11)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mikroskop Digital'), findsOneWidget);
        expect(find.text('Ni Luh Sari'), findsOneWidget);
        expect(find.text('2 unit'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(StatusBadge),
            matching: find.text('Dipinjam'),
          ),
          findsOneWidget,
        );
        expect(find.text('10 Des 2026'), findsOneWidget);
        expect(find.text('12 Des 2026'), findsOneWidget);

        expect(find.text('Osiloskop'), findsOneWidget);
        expect(find.text('I Made Putra'), findsOneWidget);
        expect(find.text('Terlambat 2 hari'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Multimeter'),
          200,
          scrollable: find.descendant(
            of: find.byKey(const Key('list_peminjaman')),
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text('Multimeter'), findsOneWidget);
        expect(find.text('Putu Adi'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(StatusBadge),
            matching: find.text('Dikembalikan'),
          ),
          findsOneWidget,
        );
        expect(find.text('04 Des 2026'), findsOneWidget);

        expect(find.byType(StatusBadge), findsWidgets);
      },
    );

    testWidgets('menampilkan error state dan tombol Coba Lagi memuat ulang', (
      WidgetTester tester,
    ) async {
      var attempts = 0;
      final dao = _FakePeminjamanDao(() async {
        attempts++;
        if (attempts == 1) {
          throw StateError('Koneksi database gagal.');
        }
        return <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'peminjam_id': 1,
            'alat_id': 1,
            'jumlah': 1,
            'tgl_pinjam': '2026-12-11',
            'batas_kembali': '2026-12-14',
            'tgl_kembali': null,
            'status': 'Dipinjam',
            'nama_alat': 'Spektrofotometer',
            'nama_peminjam': 'Kadek Panji',
          },
        ];
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PeminjamanPage(dao: dao, hariIni: DateTime(2026, 12, 11)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat peminjaman'), findsOneWidget);
      expect(find.text('Koneksi database gagal.'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Spektrofotometer'), findsOneWidget);
      expect(find.text('Kadek Panji'), findsOneWidget);
      expect(attempts, 2);
    });

    testWidgets(
      'C4: Tambah peminjaman via FAB menyimpan data, tampil SnackBar sukses, dan refresh daftar',
      (WidgetTester tester) async {
        final rows = <Map<String, dynamic>>[];
        final dao = _FakePeminjamanDao(
          () async => List<Map<String, dynamic>>.from(rows),
          onInsert: (peminjaman) async {
            rows.add(<String, dynamic>{
              'id': 1,
              'peminjam_id': peminjaman.peminjamId,
              'alat_id': peminjaman.alatId,
              'jumlah': peminjaman.jumlah,
              'tgl_pinjam': peminjaman.tglPinjam,
              'batas_kembali': peminjaman.batasKembali,
              'tgl_kembali': null,
              'status': peminjaman.status,
              'nama_alat': 'Mikroskop Digital',
              'nama_peminjam': 'Ni Luh Sari',
            });
            return 1;
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: PeminjamanPage(
              dao: dao,
              alatDao: _FakeAlatDao(const <Alat>[
                Alat(
                  id: 1,
                  kode: 'ALT-001',
                  nama: 'Mikroskop Digital',
                  kategori: 'Optik',
                  stok: 5,
                  kondisi: 'Baik',
                ),
              ]),
              peminjamDao: _FakePeminjamDao(const <Peminjam>[
                Peminjam(
                  id: 10,
                  nim: '2301010001',
                  nama: 'Ni Luh Sari',
                  prodi: 'Sistem Informasi',
                  noHp: '081234567890',
                ),
              ]),
              hariIni: DateTime(2026, 12, 11),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Belum ada transaksi peminjaman'), findsOneWidget);

        await tester.tap(find.byKey(const Key('fab_tambah_peminjaman')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dropdown_peminjam')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ni Luh Sari (2301010001)').last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dropdown_alat')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text('Mikroskop Digital (ALT-001) - Stok 5').last,
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('field_jumlah_pinjam')),
          '2',
        );
        await tester.ensureVisible(
          find.byKey(const Key('button_simpan_peminjaman')),
        );
        await tester.tap(find.byKey(const Key('button_simpan_peminjaman')));
        await tester.pumpAndSettle();

        expect(
          find.text('Transaksi peminjaman berhasil disimpan.'),
          findsOneWidget,
        );
        expect(find.text('Mikroskop Digital'), findsOneWidget);
        expect(find.text('Ni Luh Sari'), findsOneWidget);
        expect(find.text('2 unit'), findsOneWidget);
      },
    );

    testWidgets(
      'C6: Filter status eksklusif (Semua, Dipinjam, Terlambat, Dikembalikan) dan pencarian nama',
      (WidgetTester tester) async {
        final dao = _FakePeminjamanDao(
          () async => <Map<String, dynamic>>[
            // Aktif, tenggat hari ini (2026-12-11) -> masuk Dipinjam (belum terlambat)
            <String, dynamic>{
              'id': 1,
              'peminjam_id': 1,
              'alat_id': 1,
              'jumlah': 1,
              'tgl_pinjam': '2026-12-10',
              'batas_kembali': '2026-12-11',
              'tgl_kembali': null,
              'status': 'Dipinjam',
              'nama_alat': 'Mikroskop Aktif',
              'nama_peminjam': 'Ani Wijaya',
            },
            // Aktif, tenggat kemarin (2026-12-10) -> masuk Terlambat (bukan Dipinjam)
            <String, dynamic>{
              'id': 2,
              'peminjam_id': 2,
              'alat_id': 2,
              'jumlah': 2,
              'tgl_pinjam': '2026-12-08',
              'batas_kembali': '2026-12-10',
              'tgl_kembali': null,
              'status': 'Dipinjam',
              'nama_alat': 'Osiloskop Telat',
              'nama_peminjam': 'Budi Santoso',
            },
            // Sudah dikembalikan walau tenggat lewat -> hanya masuk Dikembalikan
            <String, dynamic>{
              'id': 3,
              'peminjam_id': 3,
              'alat_id': 3,
              'jumlah': 1,
              'tgl_pinjam': '2026-12-01',
              'batas_kembali': '2026-12-05',
              'tgl_kembali': '2026-12-06',
              'status': 'Dikembalikan',
              'nama_alat': 'Multimeter Selesai',
              'nama_peminjam': 'Citra Dewi',
            },
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: PeminjamanPage(dao: dao, hariIni: DateTime(2026, 12, 11)),
          ),
        );
        await tester.pumpAndSettle();

        // Filter Dipinjam: hanya Mikroskop Aktif (tenggat hari ini tidak terlambat)
        await tester.tap(find.byKey(const Key('filter_dipinjam')));
        await tester.pumpAndSettle();
        expect(find.text('Mikroskop Aktif'), findsOneWidget);
        expect(find.text('Osiloskop Telat'), findsNothing);
        expect(find.text('Multimeter Selesai'), findsNothing);

        // Filter Terlambat: hanya Osiloskop Telat (Terlambat 1 hari)
        await tester.tap(find.byKey(const Key('filter_terlambat')));
        await tester.pumpAndSettle();
        expect(find.text('Osiloskop Telat'), findsOneWidget);
        expect(find.text('Terlambat 1 hari'), findsOneWidget);
        expect(find.text('Mikroskop Aktif'), findsNothing);
        expect(find.text('Multimeter Selesai'), findsNothing);

        // Filter Dikembalikan: hanya Multimeter Selesai
        await tester.tap(find.byKey(const Key('filter_dikembalikan')));
        await tester.pumpAndSettle();
        expect(find.text('Multimeter Selesai'), findsOneWidget);
        expect(find.text('Mikroskop Aktif'), findsNothing);
        expect(find.text('Osiloskop Telat'), findsNothing);

        // Kembali ke Semua & uji pencarian nama peminjam
        await tester.tap(find.byKey(const Key('filter_semua')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('search_peminjaman')),
          'budi',
        );
        await tester.pumpAndSettle();
        expect(find.text('Osiloskop Telat'), findsOneWidget);
        expect(find.text('Mikroskop Aktif'), findsNothing);

        // Pencarian tidak cocok -> tampil empty state & Reset Filter
        await tester.enterText(
          find.byKey(const Key('search_peminjaman')),
          'tidak-ada-xyz',
        );
        await tester.pumpAndSettle();
        expect(find.text('Transaksi tidak ditemukan'), findsOneWidget);

        await tester.tap(find.text('Reset Filter'));
        await tester.pumpAndSettle();
        expect(find.text('Mikroskop Aktif'), findsOneWidget);
        expect(find.text('Osiloskop Telat'), findsOneWidget);
      },
    );
  });
}
