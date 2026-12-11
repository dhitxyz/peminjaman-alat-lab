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
    this.peminjamWithHistory = const <int>{},
  });

  List<Peminjam> items;
  Object? errorToThrow;
  Completer<List<Peminjam>>? completer;
  Set<int> peminjamWithHistory;
  int getAllCallCount = 0;
  int deleteCallCount = 0;
  String? lastKeyword;

  @override
  Future<List<Peminjam>> getAllPeminjam({String? keyword}) async {
    getAllCallCount++;
    lastKeyword = keyword;
    if (completer != null) {
      return completer!.future;
    }
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    final trimmed = keyword?.trim().toLowerCase() ?? '';
    if (trimmed.isEmpty) {
      return items;
    }
    return items
        .where(
          (Peminjam p) =>
              p.nama.toLowerCase().contains(trimmed) ||
              p.nim.toLowerCase().contains(trimmed),
        )
        .toList();
  }

  @override
  Future<bool> isNimTerpakai(String nim, {int? exceptId}) async {
    final trimmed = nim.trim();
    return items.any(
      (Peminjam item) => item.nim == trimmed && item.id != exceptId,
    );
  }

  @override
  Future<int> insertPeminjam(Peminjam peminjam) async {
    final nextId = items.length + 1;
    items = <Peminjam>[...items, peminjam.copyWith(id: nextId)];
    return nextId;
  }

  @override
  Future<int> updatePeminjam(Peminjam peminjam) async {
    items = items
        .map((Peminjam item) => item.id == peminjam.id ? peminjam : item)
        .toList();
    return 1;
  }

  @override
  Future<bool> isPeminjamPunyaRiwayat(int id) async {
    return peminjamWithHistory.contains(id);
  }

  @override
  Future<int> deletePeminjam(int id) async {
    if (peminjamWithHistory.contains(id)) {
      throw StateError(
        'Peminjam tidak dapat dihapus karena sudah memiliki riwayat peminjaman.',
      );
    }
    deleteCallCount++;
    items = items.where((Peminjam item) => item.id != id).toList();
    return 1;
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

      expect(find.text('Simpan Peminjam'), findsOneWidget);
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
    'B4: Tambah peminjam melalui FormPeminjamPage menyimpan data, tampil SnackBar sukses, dan refresh daftar',
    (WidgetTester tester) async {
      final dao = _FakePeminjamDao(items: const <Peminjam>[]);

      await tester.pumpWidget(_wrapPage(PeminjamPage(dao: dao)));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '2301010555');
      await tester.enterText(fields.at(1), 'Dewa Putra');
      await tester.enterText(fields.at(2), 'Sistem Informasi');
      await tester.enterText(fields.at(3), '081355556666');

      await tester.tap(find.text('Simpan Peminjam'));
      await tester.pumpAndSettle();

      expect(dao.getAllCallCount, 2);
      expect(find.text('Peminjam berhasil ditambahkan.'), findsOneWidget);
      expect(find.text('Dewa Putra'), findsOneWidget);
      expect(find.text('NIM: 2301010555'), findsOneWidget);
    },
  );

  testWidgets(
    'B3: Pencarian berdasarkan nama dan NIM menampilkan hasil cocok serta ringkasan',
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

      // Cari berdasarkan nama
      await tester.enterText(find.byType(TextField), 'andi');
      await tester.pumpAndSettle();

      expect(dao.lastKeyword, 'andi');
      expect(find.text('Ditemukan 1 peminjam untuk "andi"'), findsOneWidget);
      expect(find.text('Andi Pratama'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsNothing);

      // Cari berdasarkan NIM
      await tester.enterText(find.byType(TextField), '010102');
      await tester.pumpAndSettle();

      expect(dao.lastKeyword, '010102');
      expect(find.text('Ditemukan 1 peminjam untuk "010102"'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Andi Pratama'), findsNothing);

      // Hapus pencarian melalui tombol clear pada kolom cari
      await tester.tap(find.byTooltip('Hapus Pencarian'));
      await tester.pumpAndSettle();

      expect(dao.lastKeyword, isNull);
      expect(find.text('Menampilkan 2 peminjam'), findsOneWidget);
      expect(find.text('Andi Pratama'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
    },
  );

  testWidgets(
    'B3: Hasil pencarian kosong menampilkan pesan jelas dan tombol Reset Pencarian',
    (WidgetTester tester) async {
      final dao = _FakePeminjamDao(
        items: const <Peminjam>[
          Peminjam(
            id: 1,
            nim: '2301010101',
            nama: 'Andi Pratama',
            prodi: 'Sistem Informasi',
            noHp: '081234567890',
          ),
        ],
      );

      await tester.pumpWidget(_wrapPage(PeminjamPage(dao: dao)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '999999');
      await tester.pumpAndSettle();

      expect(find.text('Peminjam tidak ditemukan'), findsOneWidget);
      expect(
        find.text('Tidak ada peminjam dengan nama atau NIM "999999".'),
        findsOneWidget,
      );
      expect(find.text('Reset Pencarian'), findsOneWidget);

      await tester.tap(find.text('Reset Pencarian'));
      await tester.pumpAndSettle();

      expect(dao.lastKeyword, isNull);
      expect(find.text('Andi Pratama'), findsOneWidget);
    },
  );

  testWidgets(
    'B5: Ubah peminjam dari daftar membuka FormPeminjamPage, NIM sendiri sah, menyimpan perubahan, dan refresh daftar',
    (WidgetTester tester) async {
      final dao = _FakePeminjamDao(
        items: const <Peminjam>[
          Peminjam(
            id: 1,
            nim: '2301010101',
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

      await tester.tap(find.byTooltip('Ubah Peminjam').first);
      await tester.pumpAndSettle();

      expect(find.text('Ubah Peminjam'), findsOneWidget);

      final fields = find.byType(TextFormField);
      // Coba NIM milik Budi -> ditolak
      await tester.enterText(fields.at(0), '2301010102');
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(
        find.text('NIM "2301010102" sudah digunakan oleh peminjam lain.'),
        findsOneWidget,
      );

      // Kembalikan ke NIM sendiri & ubah nama -> berhasil dan refresh daftar
      await tester.enterText(fields.at(0), '2301010101');
      await tester.enterText(fields.at(1), 'Andi Pratama S.');
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(dao.getAllCallCount, 2);
      expect(find.text('Data peminjam berhasil diperbarui.'), findsOneWidget);
      expect(find.text('Andi Pratama S.'), findsOneWidget);
    },
  );

  testWidgets(
    'B6: Batal tidak menghapus, konfirmasi menghapus tanpa riwayat, dan riwayat ditolak dengan pesan alasan',
    (WidgetTester tester) async {
      final dao = _FakePeminjamDao(
        items: const <Peminjam>[
          Peminjam(
            id: 1,
            nim: '2301010101',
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
        peminjamWithHistory: const <int>{2},
      );

      await tester.pumpWidget(_wrapPage(PeminjamPage(dao: dao)));
      await tester.pumpAndSettle();

      // 1. Batal pada dialog konfirmasi tidak menghapus data
      await tester.tap(find.byTooltip('Hapus Peminjam').first);
      await tester.pumpAndSettle();

      expect(find.text('Hapus Peminjam?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(dao.deleteCallCount, 0);
      expect(find.text('Andi Pratama'), findsOneWidget);

      // 2. Konfirmasi hapus peminjam tanpa riwayat -> terhapus & refresh daftar
      await tester.tap(find.byTooltip('Hapus Peminjam').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(dao.deleteCallCount, 1);
      expect(
        find.text('Peminjam "Andi Pratama" berhasil dihapus.'),
        findsOneWidget,
      );
      expect(find.text('Andi Pratama'), findsNothing);
      expect(find.text('Budi Santoso'), findsOneWidget);

      // 3. Konfirmasi hapus peminjam yang punya riwayat -> ditolak dengan pesan alasan
      await tester.tap(find.byTooltip('Hapus Peminjam').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(dao.deleteCallCount, 1);
      expect(
        find.text(
          'Peminjam "Budi Santoso" tidak dapat dihapus karena sudah memiliki riwayat peminjaman.',
        ),
        findsOneWidget,
      );
      expect(find.text('Budi Santoso'), findsOneWidget);
    },
  );

  testWidgets(
    'B7: PeminjamPage dan dialog hapus tampil rapi pada layar kecil (320x568) dengan skala font 1.5x tanpa overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final dao = _FakePeminjamDao(
        items: const <Peminjam>[
          Peminjam(
            id: 1,
            nim: '0023010199887766',
            nama: 'Muhammad Dewa Pratama Nugraha Putra',
            prodi: 'Sistem Informasi Pagi Fakultas Ilmu Komputer',
            noHp: '081234567890123',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (BuildContext context, Widget? child) {
            return MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            );
          },
          home: PeminjamPage(dao: dao),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Muhammad Dewa Pratama Nugraha Putra'), findsOneWidget);

      await tester.tap(find.byTooltip('Hapus Peminjam').first);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Hapus Peminjam?'), findsOneWidget);
    },
  );

  testWidgets(
    'B7: PeminjamPage dan dialog hapus tampil rapi pada layar kecil (320x568) dengan skala font 1.5x tanpa overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final dao = _FakePeminjamDao(
        items: const <Peminjam>[
          Peminjam(
            id: 1,
            nim: '0023010199887766',
            nama: 'Muhammad Dewa Pratama Nugraha Putra',
            prodi: 'Sistem Informasi Pagi Fakultas Ilmu Komputer',
            noHp: '081234567890123',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (BuildContext context, Widget? child) {
            return MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            );
          },
          home: PeminjamPage(dao: dao),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Muhammad Dewa Pratama Nugraha Putra'), findsOneWidget);

      await tester.tap(find.byTooltip('Hapus Peminjam').first);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Hapus Peminjam?'), findsOneWidget);
    },
  );
}
