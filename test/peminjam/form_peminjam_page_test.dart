import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/pages/peminjam/form_peminjam_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

class _FakeFormPeminjamDao extends PeminjamDao {
  _FakeFormPeminjamDao({
    this.insertCompleter,
    this.errorToThrow,
    this.existingItems = const <Peminjam>[],
  });

  Completer<int>? insertCompleter;
  Object? errorToThrow;
  List<Peminjam> existingItems;
  Peminjam? insertedPeminjam;
  Peminjam? updatedPeminjam;
  int insertCallCount = 0;
  int updateCallCount = 0;
  int? lastCheckedExceptId;

  @override
  Future<bool> isNimTerpakai(String nim, {int? exceptId}) async {
    lastCheckedExceptId = exceptId;
    final trimmed = nim.trim();
    return existingItems.any(
      (Peminjam item) => item.nim == trimmed && item.id != exceptId,
    );
  }

  @override
  Future<int> insertPeminjam(Peminjam peminjam) async {
    insertCallCount++;
    insertedPeminjam = peminjam;
    if (insertCompleter != null) {
      return insertCompleter!.future;
    }
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return 1;
  }

  @override
  Future<int> updatePeminjam(Peminjam peminjam) async {
    updateCallCount++;
    updatedPeminjam = peminjam;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return 1;
  }
}

Widget _wrapPage(Widget child) {
  return MaterialApp(theme: AppTheme.lightTheme, home: child);
}

void main() {
  testWidgets('B4: Field wajib kosong dan NIM/HP non-angka ditolak validator', (
    WidgetTester tester,
  ) async {
    final dao = _FakeFormPeminjamDao();

    await tester.pumpWidget(_wrapPage(FormPeminjamPage(dao: dao)));

    // Submit saat semua field kosong
    await tester.tap(find.text('Simpan Peminjam'));
    await tester.pumpAndSettle();

    expect(find.text('NIM wajib diisi.'), findsOneWidget);
    expect(find.text('Nama peminjam wajib diisi.'), findsOneWidget);
    expect(find.text('Program studi wajib diisi.'), findsOneWidget);
    expect(find.text('Nomor HP wajib diisi.'), findsOneWidget);
    expect(dao.insertCallCount, 0);

    // Masukkan NIM dan nomor HP non-angka
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '23SI001');
    await tester.enterText(fields.at(1), 'Andi Pratama');
    await tester.enterText(fields.at(2), 'Sistem Informasi');
    await tester.enterText(fields.at(3), '0812-3456-789');

    await tester.tap(find.text('Simpan Peminjam'));
    await tester.pumpAndSettle();

    expect(
      find.text('NIM harus berupa angka tanpa huruf atau simbol.'),
      findsOneWidget,
    );
    expect(
      find.text('Nomor HP harus berupa angka tanpa huruf atau simbol.'),
      findsOneWidget,
    );
    expect(dao.insertCallCount, 0);
  });

  testWidgets(
    'B4: Simpan valid men-trim input, menjaga NIM/HP sebagai String, menonaktifkan tombol saat proses, dan pop(true)',
    (WidgetTester tester) async {
      final completer = Completer<int>();
      final dao = _FakeFormPeminjamDao(insertCompleter: completer);
      bool? popResult;

      await tester.pumpWidget(
        _wrapPage(
          Builder(
            builder: (BuildContext context) {
              return Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      popResult = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (BuildContext context) =>
                              FormPeminjamPage(dao: dao),
                        ),
                      );
                    },
                    child: const Text('Buka Form'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '  0023010101  ');
      await tester.enterText(fields.at(1), '  Andi Pratama  ');
      await tester.enterText(fields.at(2), '  Sistem Informasi  ');
      await tester.enterText(fields.at(3), '  081234567890  ');

      await tester.tap(find.text('Simpan Peminjam'));
      await tester.pump();

      // Tombol disabled selama proses & tidak memicu insert ganda
      expect(find.text('Menyimpan...'), findsOneWidget);
      await tester.tap(find.text('Menyimpan...'));
      await tester.pump();
      expect(dao.insertCallCount, 1);

      expect(dao.insertedPeminjam?.nim, '0023010101');
      expect(dao.insertedPeminjam?.nama, 'Andi Pratama');
      expect(dao.insertedPeminjam?.prodi, 'Sistem Informasi');
      expect(dao.insertedPeminjam?.noHp, '081234567890');

      completer.complete(1);
      await tester.pumpAndSettle();

      expect(popResult, isTrue);
      expect(find.text('Buka Form'), findsOneWidget);
    },
  );

  testWidgets(
    'B4: Error DAO (misal NIM duplikat) ditampilkan via SnackBar dan tombol aktif kembali',
    (WidgetTester tester) async {
      final dao = _FakeFormPeminjamDao(
        errorToThrow: StateError('NIM "2301010001" sudah digunakan.'),
      );

      await tester.pumpWidget(_wrapPage(FormPeminjamPage(dao: dao)));

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '2301010001');
      await tester.enterText(fields.at(1), 'Andi Pratama');
      await tester.enterText(fields.at(2), 'Sistem Informasi');
      await tester.enterText(fields.at(3), '081234567890');

      await tester.tap(find.text('Simpan Peminjam'));
      await tester.pumpAndSettle();

      expect(find.text('NIM "2301010001" sudah digunakan.'), findsOneWidget);
      expect(find.text('Simpan Peminjam'), findsOneWidget);
    },
  );

  testWidgets(
    'B5: Mode edit mengisi data awal, mengizinkan NIM sendiri (exceptId dikirim), dan memanggil updatePeminjam',
    (WidgetTester tester) async {
      const existing = Peminjam(
        id: 7,
        nim: '2301010007',
        nama: 'Andi Pratama',
        prodi: 'Sistem Informasi',
        noHp: '081234567890',
      );
      final dao = _FakeFormPeminjamDao(
        existingItems: const <Peminjam>[existing],
      );
      bool? popResult;

      await tester.pumpWidget(
        _wrapPage(
          Builder(
            builder: (BuildContext context) {
              return Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      popResult = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (BuildContext context) =>
                              FormPeminjamPage(peminjam: existing, dao: dao),
                        ),
                      );
                    },
                    child: const Text('Buka Edit'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Buka Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Ubah Peminjam'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      expect(find.text('2301010007'), findsOneWidget);
      expect(find.text('Andi Pratama'), findsOneWidget);

      // Ubah nama tetapi pertahankan NIM sendiri
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(1), 'Andi Pratama Putra');

      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(dao.lastCheckedExceptId, 7);
      expect(dao.updateCallCount, 1);
      expect(dao.updatedPeminjam?.id, 7);
      expect(dao.updatedPeminjam?.nim, '2301010007');
      expect(dao.updatedPeminjam?.nama, 'Andi Pratama Putra');
      expect(popResult, isTrue);
    },
  );

  testWidgets(
    'B5: Mode edit menolak NIM milik peminjam lain dan menampilkan SnackBar error',
    (WidgetTester tester) async {
      const target = Peminjam(
        id: 1,
        nim: '2301010001',
        nama: 'Andi Pratama',
        prodi: 'Sistem Informasi',
        noHp: '081234567890',
      );
      const other = Peminjam(
        id: 2,
        nim: '2301010002',
        nama: 'Budi Santoso',
        prodi: 'Teknik Informatika',
        noHp: '085678901234',
      );
      final dao = _FakeFormPeminjamDao(
        existingItems: const <Peminjam>[target, other],
      );

      await tester.pumpWidget(
        _wrapPage(FormPeminjamPage(peminjam: target, dao: dao)),
      );

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '2301010002');

      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(dao.lastCheckedExceptId, 1);
      expect(dao.updateCallCount, 0);
      expect(
        find.text('NIM "2301010002" sudah digunakan oleh peminjam lain.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'B5: Mode edit mengisi data awal, mengizinkan NIM sendiri (exceptId dikirim), dan memanggil updatePeminjam',
    (WidgetTester tester) async {
      const existing = Peminjam(
        id: 7,
        nim: '2301010007',
        nama: 'Andi Pratama',
        prodi: 'Sistem Informasi',
        noHp: '081234567890',
      );
      final dao = _FakeFormPeminjamDao(
        existingItems: const <Peminjam>[existing],
      );
      bool? popResult;

      await tester.pumpWidget(
        _wrapPage(
          Builder(
            builder: (BuildContext context) {
              return Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      popResult = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (BuildContext context) =>
                              FormPeminjamPage(peminjam: existing, dao: dao),
                        ),
                      );
                    },
                    child: const Text('Buka Edit'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Buka Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Ubah Peminjam'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      expect(find.text('2301010007'), findsOneWidget);
      expect(find.text('Andi Pratama'), findsOneWidget);

      // Ubah nama tetapi pertahankan NIM sendiri
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(1), 'Andi Pratama Putra');

      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(dao.lastCheckedExceptId, 7);
      expect(dao.updateCallCount, 1);
      expect(dao.updatedPeminjam?.id, 7);
      expect(dao.updatedPeminjam?.nim, '2301010007');
      expect(dao.updatedPeminjam?.nama, 'Andi Pratama Putra');
      expect(popResult, isTrue);
    },
  );

  testWidgets(
    'B5: Mode edit menolak NIM milik peminjam lain dan menampilkan SnackBar error',
    (WidgetTester tester) async {
      const target = Peminjam(
        id: 1,
        nim: '2301010001',
        nama: 'Andi Pratama',
        prodi: 'Sistem Informasi',
        noHp: '081234567890',
      );
      const other = Peminjam(
        id: 2,
        nim: '2301010002',
        nama: 'Budi Santoso',
        prodi: 'Teknik Informatika',
        noHp: '085678901234',
      );
      final dao = _FakeFormPeminjamDao(
        existingItems: const <Peminjam>[target, other],
      );

      await tester.pumpWidget(
        _wrapPage(FormPeminjamPage(peminjam: target, dao: dao)),
      );

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '2301010002');

      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(dao.lastCheckedExceptId, 1);
      expect(dao.updateCallCount, 0);
      expect(
        find.text('NIM "2301010002" sudah digunakan oleh peminjam lain.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'B7: FormPeminjamPage dapat di-scroll dan tampil rapi pada layar kecil (320x568) dengan skala font 1.5x tanpa overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final dao = _FakeFormPeminjamDao();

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
          home: FormPeminjamPage(dao: dao),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final submitFinder = find.text('Simpan Peminjam');
      await tester.ensureVisible(submitFinder);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('NIM wajib diisi.'), findsOneWidget);
    },
  );
}
