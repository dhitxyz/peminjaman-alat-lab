import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/pages/peminjam/peminjam_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

class _FakePeminjamDao extends PeminjamDao {
  _FakePeminjamDao({
    this.items = const <Peminjam>[],
    this.errorToThrow,
    this.completer,
  });

  List<Peminjam> items;
  Object? errorToThrow;
  Completer<List<Peminjam>>? completer;
  int getAllCallCount = 0;

  @override
  Future<List<Peminjam>> getAllPeminjam({String? keyword}) async {
    getAllCallCount++;
    if (completer != null) {
      return completer!.future;
    }
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return items;
  }
}

Widget _wrapPage(Widget child) {
  return MaterialApp(theme: AppTheme.lightTheme, home: child);
}

void main() {
  testWidgets('B2: Menampilkan loading state sebelum data selesai dimuat', (
    WidgetTester tester,
  ) async {
    final completer = Completer<List<Peminjam>>();
    final dao = _FakePeminjamDao(completer: completer);

    await tester.pumpWidget(_wrapPage(PeminjamPage(dao: dao)));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Memuat data peminjam...'), findsOneWidget);

    completer.complete(const <Peminjam>[]);
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Belum ada data peminjam'), findsOneWidget);
  });

  testWidgets(
    'B2: Menampilkan daftar peminjam lengkap dengan NIM, nama, prodi, dan nomor HP',
    (WidgetTester tester) async {
      final dao = _FakePeminjamDao(
        items: const <Peminjam>[
          Peminjam(
            id: 1,
            nim: '0023010101',
            nama: 'Andi Pratama',
            prodi: 'Sistem Informasi',
            noHp: '081234567890',
          ),
          Peminjam(
            id: 2,
            nim: '2301010102',
            nama: 'Budi Santoso',
            prodi: 'Teknik Informatika',
            noHp: '085678901234',
          ),
        ],
      );

      await tester.pumpWidget(_wrapPage(PeminjamPage(dao: dao)));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Peminjam'), findsOneWidget);
      expect(find.text('Menampilkan 2 peminjam'), findsOneWidget);
      expect(find.text('NIM: 0023010101'), findsOneWidget);
      expect(find.text('Andi Pratama'), findsOneWidget);
      expect(find.text('Sistem Informasi'), findsOneWidget);
      expect(find.text('081234567890'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Tambah Peminjam'), findsOneWidget);
    },
  );

  testWidgets(
    'B2: Menampilkan empty state yang jelas dan tombol tambah saat data kosong',
    (WidgetTester tester) async {
      final dao = _FakePeminjamDao(items: const <Peminjam>[]);

      await tester.pumpWidget(_wrapPage(PeminjamPage(dao: dao)));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada data peminjam'), findsOneWidget);
      expect(
        find.text(
          'Tambahkan data peminjam laboratorium agar dapat digunakan dalam transaksi peminjaman.',
        ),
        findsOneWidget,
      );
      expect(find.byType(FloatingActionButton), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(
        find.text('Form tambah peminjam akan tersedia pada tahap B4.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'B2: Menampilkan error state dan memuat ulang saat tombol Coba Lagi ditekan',
    (WidgetTester tester) async {
      final dao = _FakePeminjamDao(
        errorToThrow: StateError('Koneksi database gagal.'),
      );

      await tester.pumpWidget(_wrapPage(PeminjamPage(dao: dao)));
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat data peminjam'), findsOneWidget);
      expect(find.text('Koneksi database gagal.'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      dao.errorToThrow = null;
      dao.items = const <Peminjam>[
        Peminjam(
          id: 1,
          nim: '2301010101',
          nama: 'Citra Dewi',
          prodi: 'Sistem Informasi',
          noHp: '081299998888',
        ),
      ];

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(dao.getAllCallCount, 2);
      expect(find.text('Citra Dewi'), findsOneWidget);
    },
  );

  testWidgets(
    'B2: Tombol tambah memicu refresh ketika callback mengembalikan true',
    (WidgetTester tester) async {
      final dao = _FakePeminjamDao(items: const <Peminjam>[]);
      var tapped = false;

      await tester.pumpWidget(
        _wrapPage(
          PeminjamPage(
            dao: dao,
            onTambahPeminjam: (BuildContext context) async {
              tapped = true;
              dao.items = const <Peminjam>[
                Peminjam(
                  id: 1,
                  nim: '2301010555',
                  nama: 'Dewa Putra',
                  prodi: 'Sistem Informasi',
                  noHp: '081355556666',
                ),
              ];
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
      expect(dao.getAllCallCount, 2);
      expect(find.text('Dewa Putra'), findsOneWidget);
    },
  );
}
