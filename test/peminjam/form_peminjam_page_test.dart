import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/pages/peminjam/form_peminjam_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

class _FakeFormPeminjamDao extends PeminjamDao {
  _FakeFormPeminjamDao({this.insertCompleter, this.errorToThrow});

  Completer<int>? insertCompleter;
  Object? errorToThrow;
  Peminjam? insertedPeminjam;
  int insertCallCount = 0;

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
}
