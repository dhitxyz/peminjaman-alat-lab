import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/database/peminjaman_dao.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/models/peminjaman.dart';
import 'package:peminjaman_alat_lab/pages/peminjaman/form_peminjaman_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

class _FakeAlatDao extends AlatDao {
  _FakeAlatDao(this._onGetAll);

  final Future<List<Alat>> Function() _onGetAll;

  @override
  Future<List<Alat>> getAllAlat({String? keyword}) => _onGetAll();
}

class _FakePeminjamDao extends PeminjamDao {
  _FakePeminjamDao(this._onGetAll);

  final Future<List<Peminjam>> Function() _onGetAll;

  @override
  Future<List<Peminjam>> getAllPeminjam({String? keyword}) => _onGetAll();
}

class _FakePeminjamanDao extends PeminjamanDao {
  _FakePeminjamanDao({this.onInsert});

  final Future<int> Function(Peminjaman peminjaman)? onInsert;

  @override
  Future<int> insertPeminjaman(Peminjaman peminjaman) async {
    if (onInsert != null) {
      return onInsert!(peminjaman);
    }
    return 1;
  }
}

void main() {
  const sampleAlat = <Alat>[
    Alat(
      id: 1,
      kode: 'ALT-001',
      nama: 'Mikroskop Digital',
      kategori: 'Optik',
      stok: 4,
      kondisi: 'Baik',
    ),
    Alat(
      id: 2,
      kode: 'ALT-002',
      nama: 'Osiloskop Rusak',
      kategori: 'Elektronika',
      stok: 5,
      kondisi: 'Rusak',
    ),
    Alat(
      id: 3,
      kode: 'ALT-003',
      nama: 'Multimeter Kosong',
      kategori: 'Elektronika',
      stok: 0,
      kondisi: 'Baik',
    ),
  ];

  const samplePeminjam = <Peminjam>[
    Peminjam(
      id: 10,
      nim: '2301010001',
      nama: 'Ni Luh Sari',
      prodi: 'Sistem Informasi',
      noHp: '081234567890',
    ),
  ];

  group('C3: FormPeminjamanPage', () {
    testWidgets(
      'menampilkan pesan jelas saat data master kosong (keduanya, peminjam, atau alat layak)',
      (WidgetTester tester) async {
        // Keduanya kosong
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: FormPeminjamanPage(
              alatDao: _FakeAlatDao(() async => const <Alat>[]),
              peminjamDao: _FakePeminjamDao(() async => const <Peminjam>[]),
              peminjamanDao: _FakePeminjamanDao(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Data master belum tersedia'), findsOneWidget);

        // Hanya peminjam kosong
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: FormPeminjamanPage(
              key: const ValueKey<String>('peminjam_kosong'),
              alatDao: _FakeAlatDao(() async => sampleAlat),
              peminjamDao: _FakePeminjamDao(() async => const <Peminjam>[]),
              peminjamanDao: _FakePeminjamanDao(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Data peminjam masih kosong'), findsOneWidget);

        // Hanya alat rusak/stok 0 -> tidak ada alat layak
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: FormPeminjamanPage(
              key: const ValueKey<String>('alat_tidak_layak'),
              alatDao: _FakeAlatDao(() async => sampleAlat.sublist(1)),
              peminjamDao: _FakePeminjamDao(() async => samplePeminjam),
              peminjamanDao: _FakePeminjamanDao(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tidak ada alat yang siap dipinjam'), findsOneWidget);
      },
    );

    testWidgets(
      'dropdown alat hanya menampilkan alat Baik stok > 0 dan menolak jumlah/tanggal invalid',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: FormPeminjamanPage(
              alatDao: _FakeAlatDao(() async => sampleAlat),
              peminjamDao: _FakePeminjamDao(() async => samplePeminjam),
              peminjamanDao: _FakePeminjamanDao(),
              hariIni: DateTime(2026, 12, 11),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Buka dropdown alat: hanya Mikroskop Digital yang tampil
        await tester.tap(find.byKey(const Key('dropdown_alat')));
        await tester.pumpAndSettle();
        expect(find.text('Mikroskop Digital (ALT-001) - Stok 4'), findsWidgets);
        expect(find.textContaining('Osiloskop Rusak'), findsNothing);
        expect(find.textContaining('Multimeter Kosong'), findsNothing);

        // Pilih Mikroskop Digital
        await tester.tap(
          find.text('Mikroskop Digital (ALT-001) - Stok 4').last,
        );
        await tester.pumpAndSettle();

        // Submit tanpa memilih peminjam & jumlah kosong -> validator aktif
        await tester.ensureVisible(
          find.byKey(const Key('button_simpan_peminjaman')),
        );
        await tester.tap(find.byKey(const Key('button_simpan_peminjaman')));
        await tester.pumpAndSettle();
        expect(find.text('Peminjam wajib dipilih.'), findsOneWidget);
        expect(find.text('Jumlah pinjam wajib diisi.'), findsOneWidget);

        // Jumlah 0 dan negatif ditolak
        await tester.enterText(
          find.byKey(const Key('field_jumlah_pinjam')),
          '0',
        );
        await tester.pumpAndSettle();
        expect(find.text('Jumlah pinjam harus lebih dari 0.'), findsOneWidget);

        // Jumlah melebihi stok 4 ditolak
        await tester.enterText(
          find.byKey(const Key('field_jumlah_pinjam')),
          '5',
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Jumlah pinjam melebihi stok tersedia (4).'),
          findsOneWidget,
        );

        // Batas kembali sebelum tanggal pinjam ditolak
        await tester.enterText(
          find.byKey(const Key('field_tgl_pinjam')),
          '2026-12-11',
        );
        await tester.enterText(
          find.byKey(const Key('field_batas_kembali')),
          '2026-12-10',
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Batas kembali tidak boleh sebelum tanggal pinjam.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'input valid dengan batas == tanggal pinjam lolos validasi dan mengirim model sesuai kontrak',
      (WidgetTester tester) async {
        Peminjaman? saved;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: FormPeminjamanPage(
              alatDao: _FakeAlatDao(() async => sampleAlat),
              peminjamDao: _FakePeminjamDao(() async => samplePeminjam),
              peminjamanDao: _FakePeminjamanDao(
                onInsert: (peminjaman) async {
                  saved = peminjaman;
                  return 1;
                },
              ),
              hariIni: DateTime(2026, 12, 11),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dropdown_peminjam')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ni Luh Sari (2301010001)').last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dropdown_alat')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text('Mikroskop Digital (ALT-001) - Stok 4').last,
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('field_jumlah_pinjam')),
          '2',
        );
        await tester.enterText(
          find.byKey(const Key('field_tgl_pinjam')),
          '2026-12-11',
        );
        await tester.enterText(
          find.byKey(const Key('field_batas_kembali')),
          '2026-12-11',
        );

        await tester.ensureVisible(
          find.byKey(const Key('button_simpan_peminjaman')),
        );
        await tester.tap(find.byKey(const Key('button_simpan_peminjaman')));
        await tester.pumpAndSettle();

        expect(saved, isNotNull);
        expect(saved!.peminjamId, 10);
        expect(saved!.alatId, 1);
        expect(saved!.jumlah, 2);
        expect(saved!.tglPinjam, '2026-12-11');
        expect(saved!.batasKembali, '2026-12-11');
        expect(saved!.tglKembali, isNull);
        expect(saved!.status, 'Dipinjam');
      },
    );

    testWidgets(
      'C4: Error DAO (stok kurang) tampil via SnackBar dan form tetap terbuka',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: FormPeminjamanPage(
              alatDao: _FakeAlatDao(() async => sampleAlat),
              peminjamDao: _FakePeminjamDao(() async => samplePeminjam),
              peminjamanDao: _FakePeminjamanDao(
                onInsert: (_) async {
                  throw StateError(
                    'Stok alat "Mikroskop Digital" tidak mencukupi (tersedia: 1, diminta: 2).',
                  );
                },
              ),
              hariIni: DateTime(2026, 12, 11),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dropdown_peminjam')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ni Luh Sari (2301010001)').last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dropdown_alat')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text('Mikroskop Digital (ALT-001) - Stok 4').last,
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
          find.text(
            'Stok alat "Mikroskop Digital" tidak mencukupi (tersedia: 1, diminta: 2).',
          ),
          findsOneWidget,
        );
        expect(find.text('Simpan Peminjaman'), findsOneWidget);
      },
    );

    testWidgets(
      'C4: Double tap tombol simpan tidak membuat transaksi ganda dan pop(true) setelah selesai',
      (WidgetTester tester) async {
        final completer = Completer<int>();
        var insertCalls = 0;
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
                          builder: (_) => FormPeminjamanPage(
                            alatDao: _FakeAlatDao(() async => sampleAlat),
                            peminjamDao: _FakePeminjamDao(
                              () async => samplePeminjam,
                            ),
                            peminjamanDao: _FakePeminjamanDao(
                              onInsert: (_) {
                                insertCalls++;
                                return completer.future;
                              },
                            ),
                            hariIni: DateTime(2026, 12, 11),
                          ),
                        ),
                      );
                    },
                    child: const Text('Buka Form'),
                  ),
                );
              },
            ),
          ),
        );

        await tester.tap(find.text('Buka Form'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dropdown_peminjam')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ni Luh Sari (2301010001)').last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dropdown_alat')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text('Mikroskop Digital (ALT-001) - Stok 4').last,
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('field_jumlah_pinjam')),
          '2',
        );
        await tester.ensureVisible(
          find.byKey(const Key('button_simpan_peminjaman')),
        );

        // Tap pertama & kedua beruntun saat proses simpan masih berjalan
        await tester.tap(find.byKey(const Key('button_simpan_peminjaman')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('button_simpan_peminjaman')));
        await tester.pump();

        expect(insertCalls, 1);
        expect(find.text('Menyimpan...'), findsOneWidget);
        final button = tester.widget<FilledButton>(
          find.byKey(const Key('button_simpan_peminjaman')),
        );
        expect(button.onPressed, isNull);

        completer.complete(1);
        await tester.pumpAndSettle();
        expect(popResult, isTrue);
      },
    );
  });
}
