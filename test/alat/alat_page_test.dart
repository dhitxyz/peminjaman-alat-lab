import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/pages/alat/alat_page.dart';
import 'package:peminjaman_alat_lab/pages/alat/form_alat_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';
import 'package:peminjaman_alat_lab/widgets/status_badge.dart';

class _StubAlatDao extends AlatDao {
  _StubAlatDao({
    required this.onGetAll,
    this.onInsert,
    this.onUpdate,
    this.onDelete,
    this.onIsDipakai,
  });

  Future<List<Alat>> Function({String? keyword}) onGetAll;
  Future<int> Function(Alat alat)? onInsert;
  Future<int> Function(Alat alat)? onUpdate;
  Future<int> Function(int id)? onDelete;
  Future<bool> Function(int id)? onIsDipakai;

  @override
  Future<List<Alat>> getAllAlat({String? keyword}) {
    return onGetAll(keyword: keyword);
  }

  @override
  Future<int> insertAlat(Alat alat) {
    final handler = onInsert;
    if (handler == null) {
      return Future<int>.value(1);
    }
    return handler(alat);
  }

  @override
  Future<int> updateAlat(Alat alat) {
    final handler = onUpdate;
    if (handler == null) {
      return Future<int>.value(1);
    }
    return handler(alat);
  }

  @override
  Future<int> deleteAlat(int id) {
    final handler = onDelete;
    if (handler == null) {
      return Future<int>.value(1);
    }
    return handler(id);
  }

  @override
  Future<bool> isAlatDipakai(int id) {
    final handler = onIsDipakai;
    if (handler == null) {
      return Future<bool>.value(false);
    }
    return handler(id);
  }
}

Widget _wrapWithApp(Widget child) {
  return MaterialApp(theme: AppTheme.lightTheme, home: child);
}

void main() {
  testWidgets('A2: Menampilkan loading state sebelum data selesai dimuat', (
    WidgetTester tester,
  ) async {
    final completer = Completer<List<Alat>>();
    final dao = _StubAlatDao(onGetAll: ({String? keyword}) => completer.future);

    await tester.pumpWidget(_wrapWithApp(AlatPage(dao: dao)));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Memuat data alat...'), findsOneWidget);

    completer.complete(const <Alat>[]);
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Belum ada data alat'), findsOneWidget);
  });

  testWidgets(
    'A2: Menampilkan daftar alat lengkap dengan badge kondisi & stok kosong',
    (WidgetTester tester) async {
      final dao = _StubAlatDao(
        onGetAll: ({String? keyword}) async => const <Alat>[
          Alat(
            id: 1,
            kode: 'ALT-001',
            nama: 'Mikroskop Binokuler',
            kategori: 'Optik',
            stok: 4,
            kondisi: 'Baik',
          ),
          Alat(
            id: 2,
            kode: 'ALT-002',
            nama: 'Osiloskop Digital',
            kategori: 'Elektronika',
            stok: 0,
            kondisi: 'Rusak',
          ),
        ],
      );

      await tester.pumpWidget(_wrapWithApp(AlatPage(dao: dao)));
      await tester.pumpAndSettle();

      expect(find.text('ALT-001'), findsOneWidget);
      expect(find.text('Mikroskop Binokuler'), findsOneWidget);
      expect(find.text('Optik'), findsOneWidget);
      expect(find.text('Stok: 4 unit'), findsOneWidget);

      expect(find.text('ALT-002'), findsOneWidget);
      expect(find.text('Osiloskop Digital'), findsOneWidget);
      expect(find.text('Elektronika'), findsOneWidget);
      expect(find.text('Stok: 0 unit'), findsOneWidget);

      expect(find.byType(StatusBadge), findsNWidgets(3));
      expect(find.text('Baik'), findsOneWidget);
      expect(find.text('Rusak'), findsOneWidget);
      expect(find.text('Stok Kosong'), findsOneWidget);

      // Tombol tambah tersedia
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.text('Tambah Alat'), findsOneWidget);
    },
  );

  testWidgets('A2: Menampilkan empty state yang jelas ketika daftar kosong', (
    WidgetTester tester,
  ) async {
    final dao = _StubAlatDao(
      onGetAll: ({String? keyword}) async => const <Alat>[],
    );

    await tester.pumpWidget(_wrapWithApp(AlatPage(dao: dao)));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada data alat'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(FormAlatPage), findsOneWidget);
  });

  testWidgets(
    'A2: Menangani error dan berhasil memuat ulang saat Coba Lagi ditekan',
    (WidgetTester tester) async {
      var shouldFail = true;
      final dao = _StubAlatDao(
        onGetAll: ({String? keyword}) async {
          if (shouldFail) {
            throw StateError('Koneksi database gagal.');
          }
          return const <Alat>[
            Alat(
              id: 1,
              kode: 'ALT-010',
              nama: 'Multimeter',
              kategori: 'Elektronika',
              stok: 3,
              kondisi: 'Baik',
            ),
          ];
        },
      );

      await tester.pumpWidget(_wrapWithApp(AlatPage(dao: dao)));
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat data alat'), findsOneWidget);
      expect(find.text('Koneksi database gagal.'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('ALT-010'), findsOneWidget);
      expect(find.text('Multimeter'), findsOneWidget);
    },
  );

  testWidgets(
    'A3: Pencarian langsung menyaring nama/kode dan menampilkan pesan saat hasil kosong',
    (WidgetTester tester) async {
      const semuaAlat = <Alat>[
        Alat(
          id: 1,
          kode: 'ALT-001',
          nama: 'Mikroskop Binokuler',
          kategori: 'Optik',
          stok: 4,
          kondisi: 'Baik',
        ),
        Alat(
          id: 2,
          kode: 'ALT-002',
          nama: 'Osiloskop Digital',
          kategori: 'Elektronika',
          stok: 2,
          kondisi: 'Baik',
        ),
      ];

      final dao = _StubAlatDao(
        onGetAll: ({String? keyword}) async {
          final q = keyword?.trim().toLowerCase() ?? '';
          if (q.isEmpty) return semuaAlat;
          return semuaAlat
              .where(
                (item) =>
                    item.nama.toLowerCase().contains(q) ||
                    item.kode.toLowerCase().contains(q),
              )
              .toList();
        },
      );

      await tester.pumpWidget(_wrapWithApp(AlatPage(dao: dao)));
      await tester.pumpAndSettle();

      // Awal tampil semua
      expect(find.text('Mikroskop Binokuler'), findsOneWidget);
      expect(find.text('Osiloskop Digital'), findsOneWidget);

      // Cari berdasarkan nama
      await tester.enterText(find.byType(TextField), 'mikroskop');
      await tester.pumpAndSettle();
      expect(find.text('Mikroskop Binokuler'), findsOneWidget);
      expect(find.text('Osiloskop Digital'), findsNothing);

      // Cari berdasarkan kode
      await tester.enterText(find.byType(TextField), 'ALT-002');
      await tester.pumpAndSettle();
      expect(find.text('Mikroskop Binokuler'), findsNothing);
      expect(find.text('Osiloskop Digital'), findsOneWidget);

      // Pencarian tidak cocok -> tampil pesan kosong khusus pencarian
      await tester.enterText(find.byType(TextField), 'spektrometer');
      await tester.pumpAndSettle();
      expect(find.text('Alat tidak ditemukan'), findsOneWidget);
      expect(
        find.text('Tidak ada alat dengan nama atau kode "spektrometer".'),
        findsOneWidget,
      );

      // Tekan Reset Pencarian -> kembali tampil semua
      await tester.tap(find.text('Reset Pencarian'));
      await tester.pumpAndSettle();
      expect(find.text('Mikroskop Binokuler'), findsOneWidget);
      expect(find.text('Osiloskop Digital'), findsOneWidget);
    },
  );

  testWidgets(
    'A4: Tambah alat melalui FormAlatPage menyimpan data, tampil SnackBar sukses, dan refresh daftar',
    (WidgetTester tester) async {
      final storage = <Alat>[];
      final dao = _StubAlatDao(
        onGetAll: ({String? keyword}) async => List<Alat>.from(storage),
        onInsert: (Alat alat) async {
          storage.add(alat.copyWith(id: storage.length + 1));
          return storage.length;
        },
      );

      await tester.pumpWidget(_wrapWithApp(AlatPage(dao: dao)));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada data alat'), findsOneWidget);

      // Buka FormAlatPage dari FAB
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.byType(FormAlatPage), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kode Alat'),
        'alt-401',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Alat'),
        'Spektrofotometer',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kategori'),
        'Kimia',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Stok'),
        '0',
      );

      await tester.tap(find.text('Simpan Alat'));
      await tester.pumpAndSettle();

      // Kembali ke AlatPage, tampil SnackBar sukses, dan daftar otomatis refresh
      expect(find.byType(AlatPage), findsOneWidget);
      expect(find.text('Alat berhasil ditambahkan.'), findsOneWidget);
      expect(find.text('ALT-401'), findsOneWidget);
      expect(find.text('Spektrofotometer'), findsOneWidget);
      expect(find.text('Stok Kosong'), findsOneWidget);
    },
  );

  testWidgets(
    'A5: Ubah alat dari daftar membuka FormAlatPage, menyimpan perubahan, dan me-refresh daftar',
    (WidgetTester tester) async {
      final storage = <Alat>[
        const Alat(
          id: 1,
          kode: 'ALT-501',
          nama: 'Centrifuge Lama',
          kategori: 'Biologi',
          stok: 3,
          kondisi: 'Baik',
        ),
      ];

      final dao = _StubAlatDao(
        onGetAll: ({String? keyword}) async => List<Alat>.from(storage),
        onUpdate: (Alat alat) async {
          final index = storage.indexWhere((Alat item) => item.id == alat.id);
          if (index != -1) {
            storage[index] = alat;
          }
          return 1;
        },
      );

      await tester.pumpWidget(_wrapWithApp(AlatPage(dao: dao)));
      await tester.pumpAndSettle();

      expect(find.text('Centrifuge Lama'), findsOneWidget);

      await tester.tap(find.byTooltip('Ubah Alat'));
      await tester.pumpAndSettle();
      expect(find.byType(FormAlatPage), findsOneWidget);
      expect(find.text('Ubah Alat'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Alat'),
        'Centrifuge Digital',
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(find.byType(AlatPage), findsOneWidget);
      expect(find.text('Data alat berhasil diperbarui.'), findsOneWidget);
      expect(find.text('Centrifuge Digital'), findsOneWidget);
      expect(find.text('Centrifuge Lama'), findsNothing);
    },
  );

  testWidgets(
    'A6: Batal tidak menghapus, konfirmasi menghapus tanpa riwayat, dan riwayat ditolak dengan pesan alasan',
    (WidgetTester tester) async {
      final storage = <Alat>[
        const Alat(
          id: 1,
          kode: 'ALT-601',
          nama: 'Alat Bebas',
          kategori: 'Umum',
          stok: 2,
          kondisi: 'Baik',
        ),
        const Alat(
          id: 2,
          kode: 'ALT-602',
          nama: 'Alat Beriwayat',
          kategori: 'Optik',
          stok: 3,
          kondisi: 'Baik',
        ),
      ];
      final dipakaiIds = <int>{2};

      final dao = _StubAlatDao(
        onGetAll: ({String? keyword}) async => List<Alat>.from(storage),
        onIsDipakai: (int id) async => dipakaiIds.contains(id),
        onDelete: (int id) async {
          if (dipakaiIds.contains(id)) {
            throw StateError(
              'Alat tidak dapat dihapus karena sudah digunakan dalam riwayat peminjaman.',
            );
          }
          storage.removeWhere((Alat item) => item.id == id);
          return 1;
        },
      );

      await tester.pumpWidget(_wrapWithApp(AlatPage(dao: dao)));
      await tester.pumpAndSettle();

      // 1. Tekan hapus pada Alat Bebas lalu Batal -> data tetap ada
      await tester.tap(find.byTooltip('Hapus Alat').first);
      await tester.pumpAndSettle();
      expect(find.text('Hapus Alat?'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Alat Bebas'), findsOneWidget);

      // 2. Tekan hapus pada Alat Bebas lalu konfirmasi Hapus -> terhapus & refresh
      await tester.tap(find.byTooltip('Hapus Alat').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Alat "Alat Bebas" berhasil dihapus.'), findsOneWidget);
      expect(find.text('Alat Bebas'), findsNothing);
      expect(find.text('Alat Beriwayat'), findsOneWidget);

      // 3. Tekan hapus pada Alat Beriwayat lalu konfirmasi Hapus -> ditolak dengan pesan alasan
      await tester.tap(find.byTooltip('Hapus Alat').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Alat "Alat Beriwayat" tidak dapat dihapus karena sudah digunakan dalam riwayat peminjaman.',
        ),
        findsOneWidget,
      );
      expect(find.text('Alat Beriwayat'), findsOneWidget);
    },
  );

  testWidgets(
    'A7: AlatPage dan dialog hapus tampil rapi pada layar kecil (320x568) dengan skala font 1.5x tanpa overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final dao = _StubAlatDao(
        onGetAll: ({String? keyword}) async => const <Alat>[
          Alat(
            id: 1,
            kode: 'ALT-PANJANG-001',
            nama: 'Spektrofotometer UV-Vis Laboratorium Kimia Dasar',
            kategori: 'Instrumentasi Kimia',
            stok: 0,
            kondisi: 'Rusak',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(1.5),
            ),
            child: AlatPage(dao: dao),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Menampilkan 1 alat'), findsOneWidget);
      expect(find.text('ALT-PANJANG-001'), findsOneWidget);
      expect(find.text('Rusak'), findsOneWidget);
      expect(find.text('Stok Kosong'), findsOneWidget);

      // Buka dialog konfirmasi hapus pada layar kecil & font besar
      await tester.tap(find.byTooltip('Hapus Alat'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Hapus Alat?'), findsOneWidget);
    },
  );
}
