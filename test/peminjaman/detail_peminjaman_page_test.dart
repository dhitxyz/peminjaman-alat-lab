import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/peminjaman_dao.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/detail_peminjaman_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

class _FakePeminjamanDao extends PeminjamanDao {
  _FakePeminjamanDao({this.onKembalikan});

  final Future<void> Function(int id, {DateTime? tanggalKembali})? onKembalikan;

  @override
  Future<void> kembalikanPeminjaman(int id, {DateTime? tanggalKembali}) async {
    if (onKembalikan != null) {
      await onKembalikan!(id, tanggalKembali: tanggalKembali);
    }
  }
}

void main() {
  const transaksiAktifTerlambat = <String, dynamic>{
    'id': 7,
    'peminjam_id': 1,
    'alat_id': 2,
    'jumlah': 2,
    'tgl_pinjam': '2026-12-08',
    'batas_kembali': '2026-12-10',
    'tgl_kembali': null,
    'status': 'Dipinjam',
    'nama_alat': 'Mikroskop Digital',
    'nama_peminjam': 'Ni Luh Sari',
  };

  const transaksiSudahKembali = <String, dynamic>{
    'id': 8,
    'peminjam_id': 1,
    'alat_id': 2,
    'jumlah': 2,
    'tgl_pinjam': '2026-12-08',
    'batas_kembali': '2026-12-10',
    'tgl_kembali': '2026-12-11',
    'status': 'Dikembalikan',
    'nama_alat': 'Mikroskop Digital',
    'nama_peminjam': 'Ni Luh Sari',
  };

  group('C5: DetailPeminjamanPage', () {
    testWidgets(
      'menampilkan detail lengkap, keterlambatan, dan batal pada dialog konfirmasi aman',
      (WidgetTester tester) async {
        var calls = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: DetailPeminjamanPage(
              transaksi: transaksiAktifTerlambat,
              dao: _FakePeminjamanDao(
                onKembalikan: (_, {tanggalKembali}) async {
                  calls++;
                },
              ),
              hariIni: DateTime(2026, 12, 11),
            ),
          ),
        );

        expect(find.text('Mikroskop Digital'), findsWidgets);
        expect(find.text('Ni Luh Sari'), findsOneWidget);
        expect(find.text('Terlambat 1 hari'), findsOneWidget);
        expect(find.text('08 Des 2026'), findsOneWidget);
        expect(find.text('10 Des 2026'), findsOneWidget);
        expect(find.text('Belum dikembalikan'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('button_kembalikan_alat')),
        );
        await tester.tap(find.byKey(const Key('button_kembalikan_alat')));
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi Pengembalian'), findsOneWidget);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        expect(calls, 0);
        expect(find.text('Detail Peminjaman'), findsOneWidget);
      },
    );

    testWidgets(
      'konfirmasi pengembalian memanggil DAO sekali dengan proteksi ganda lalu pop(true)',
      (WidgetTester tester) async {
        final completer = Completer<void>();
        var calls = 0;
        bool? popResult;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (BuildContext context) {
                return Scaffold(
                  body: FilledButton(
                    onPressed: () async {
                      popResult = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (_) => DetailPeminjamanPage(
                            transaksi: transaksiAktifTerlambat,
                            dao: _FakePeminjamanDao(
                              onKembalikan: (id, {tanggalKembali}) {
                                calls++;
                                expect(id, 7);
                                return completer.future;
                              },
                            ),
                            hariIni: DateTime(2026, 12, 11),
                          ),
                        ),
                      );
                    },
                    child: const Text('Buka Detail'),
                  ),
                );
              },
            ),
          ),
        );

        await tester.tap(find.text('Buka Detail'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('button_kembalikan_alat')),
        );
        await tester.tap(find.byKey(const Key('button_kembalikan_alat')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('button_konfirmasi_kembali')));
        await tester.pump();
        await tester.tap(
          find.byKey(const Key('button_kembalikan_alat')),
          warnIfMissed: false,
        );
        await tester.pump();

        expect(calls, 1);
        expect(find.text('Memproses...'), findsOneWidget);

        completer.complete();
        await tester.pumpAndSettle();
        expect(popResult, isTrue);
      },
    );

    testWidgets(
      'error pengembalian ganda dari DAO ditampilkan lewat SnackBar dan status Dikembalikan tidak tampilkan tombol',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: DetailPeminjamanPage(
              transaksi: transaksiAktifTerlambat,
              dao: _FakePeminjamanDao(
                onKembalikan: (_, {tanggalKembali}) async {
                  throw StateError(
                    'Transaksi peminjaman ini sudah dikembalikan.',
                  );
                },
              ),
              hariIni: DateTime(2026, 12, 11),
            ),
          ),
        );

        await tester.ensureVisible(
          find.byKey(const Key('button_kembalikan_alat')),
        );
        await tester.tap(find.byKey(const Key('button_kembalikan_alat')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('button_konfirmasi_kembali')));
        await tester.pumpAndSettle();

        expect(
          find.text('Transaksi peminjaman ini sudah dikembalikan.'),
          findsOneWidget,
        );

        // Transaksi sudah dikembalikan -> tombol Kembalikan Alat tidak tampil
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: DetailPeminjamanPage(
              key: const ValueKey<String>('sudah_kembali'),
              transaksi: transaksiSudahKembali,
              dao: _FakePeminjamanDao(),
              hariIni: DateTime(2026, 12, 11),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('button_kembalikan_alat')), findsNothing);
        expect(find.text('Dikembalikan'), findsWidgets);
        expect(find.text('11 Des 2026'), findsOneWidget);
      },
    );
  });
}
