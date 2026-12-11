import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/alat_dao.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/pages/alat/form_alat_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

class _StubFormAlatDao extends AlatDao {
  _StubFormAlatDao({this.onInsert, this.onUpdate});

  Future<int> Function(Alat alat)? onInsert;
  Future<int> Function(Alat alat)? onUpdate;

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
}

Widget _wrapWithApp(Widget child) {
  return MaterialApp(theme: AppTheme.lightTheme, home: child);
}

void main() {
  testWidgets('A4: Field kosong dan angka stok salah ditolak validator', (
    WidgetTester tester,
  ) async {
    var insertDipanggil = false;
    final dao = _StubFormAlatDao(
      onInsert: (Alat alat) async {
        insertDipanggil = true;
        return 1;
      },
    );

    await tester.pumpWidget(_wrapWithApp(FormAlatPage(dao: dao)));
    await tester.pumpAndSettle();

    // Tekan simpan saat seluruh field kosong
    await tester.tap(find.text('Simpan Alat'));
    await tester.pumpAndSettle();

    expect(find.text('Kode alat wajib diisi.'), findsOneWidget);
    expect(find.text('Nama alat wajib diisi.'), findsOneWidget);
    expect(find.text('Kategori wajib diisi.'), findsOneWidget);
    expect(find.text('Jumlah stok wajib diisi.'), findsOneWidget);
    expect(insertDipanggil, isFalse);

    // Isi field teks dan stok bukan angka
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kode Alat'),
      'alt-01',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Alat'),
      'Mikroskop',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kategori'),
      'Optik',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jumlah Stok'),
      'abc',
    );

    await tester.tap(find.text('Simpan Alat'));
    await tester.pumpAndSettle();
    expect(
      find.text('Jumlah stok harus berupa bilangan bulat yang valid.'),
      findsOneWidget,
    );
    expect(insertDipanggil, isFalse);

    // Isi stok negatif
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jumlah Stok'),
      '-3',
    );
    await tester.tap(find.text('Simpan Alat'));
    await tester.pumpAndSettle();
    expect(find.text('Jumlah stok tidak boleh kurang dari 0.'), findsOneWidget);
    expect(insertDipanggil, isFalse);
  });

  testWidgets(
    'A4: Stok 0 sah, tombol simpan disabled saat proses, dan pop(true) setelah berhasil',
    (WidgetTester tester) async {
      final completer = Completer<int>();
      Alat? savedAlat;
      bool? popResult;

      final dao = _StubFormAlatDao(
        onInsert: (Alat alat) {
          savedAlat = alat;
          return completer.future;
        },
      );

      await tester.pumpWidget(
        _wrapWithApp(
          Builder(
            builder: (BuildContext context) {
              return Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      popResult = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (_) => FormAlatPage(dao: dao),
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

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kode Alat'),
        '  alt-000  ',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Alat'),
        '  Multimeter Analog  ',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kategori'),
        '  Elektronika  ',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Stok'),
        '0',
      );

      await tester.tap(find.text('Simpan Alat'));
      await tester.pump();

      // Tombol disabled selama proses penyimpanan
      expect(find.text('Menyimpan...'), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      completer.complete(1);
      await tester.pumpAndSettle();

      expect(popResult, isTrue);
      expect(savedAlat, isNotNull);
      expect(savedAlat!.kode, 'ALT-000');
      expect(savedAlat!.nama, 'Multimeter Analog');
      expect(savedAlat!.kategori, 'Elektronika');
      expect(savedAlat!.stok, 0);
      expect(savedAlat!.kondisi, 'Baik');
    },
  );

  testWidgets(
    'A4: Error DAO (misal kode duplikat) ditampilkan melalui SnackBar',
    (WidgetTester tester) async {
      final dao = _StubFormAlatDao(
        onInsert: (Alat alat) async {
          throw StateError('Kode alat "ALT-001" sudah digunakan.');
        },
      );

      await tester.pumpWidget(_wrapWithApp(FormAlatPage(dao: dao)));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kode Alat'),
        'ALT-001',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Alat'),
        'Osiloskop',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kategori'),
        'Elektronika',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Stok'),
        '2',
      );

      await tester.tap(find.text('Simpan Alat'));
      await tester.pumpAndSettle();

      expect(find.text('Kode alat "ALT-001" sudah digunakan.'), findsOneWidget);
      expect(find.text('Simpan Alat'), findsOneWidget);
    },
  );

  testWidgets(
    'A5: Mode edit mengisi data awal, mengizinkan kode sendiri, dan memanggil updateAlat dengan ID',
    (WidgetTester tester) async {
      Alat? updatedAlat;
      bool? popResult;

      const existing = Alat(
        id: 7,
        kode: 'ALT-007',
        nama: 'Mikroskop Lama',
        kategori: 'Optik',
        stok: 5,
        kondisi: 'Baik',
      );

      final dao = _StubFormAlatDao(
        onUpdate: (Alat alat) async {
          updatedAlat = alat;
          return 1;
        },
      );

      await tester.pumpWidget(
        _wrapWithApp(
          Builder(
            builder: (BuildContext context) {
              return Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      popResult = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (_) =>
                              FormAlatPage(alat: existing, dao: dao),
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

      expect(find.text('Ubah Alat'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      expect(find.text('ALT-007'), findsOneWidget);
      expect(find.text('Mikroskop Lama'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Alat'),
        'Mikroskop Baru',
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(popResult, isTrue);
      expect(updatedAlat, isNotNull);
      expect(updatedAlat!.id, 7);
      expect(updatedAlat!.kode, 'ALT-007');
      expect(updatedAlat!.nama, 'Mikroskop Baru');
    },
  );

  testWidgets(
    'A5: Error kode milik alat lain atau proteksi pinjaman aktif tampil via SnackBar',
    (WidgetTester tester) async {
      const existing = Alat(
        id: 8,
        kode: 'ALT-008',
        nama: 'Osiloskop',
        kategori: 'Elektronika',
        stok: 4,
        kondisi: 'Baik',
      );

      final dao = _StubFormAlatDao(
        onUpdate: (Alat alat) async {
          throw StateError(
            'Stok dan kondisi alat tidak dapat diubah saat masih ada peminjaman aktif.',
          );
        },
      );

      await tester.pumpWidget(
        _wrapWithApp(FormAlatPage(alat: existing, dao: dao)),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Stok'),
        '10',
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Stok dan kondisi alat tidak dapat diubah saat masih ada peminjaman aktif.',
        ),
        findsOneWidget,
      );
      expect(find.text('Simpan Perubahan'), findsOneWidget);
    },
  );

  testWidgets(
    'A7: FormAlatPage dapat digulir dan tampil rapi pada layar kecil (320x568) dengan skala font 1.5x tanpa overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const existing = Alat(
        id: 1,
        kode: 'ALT-701',
        nama: 'Mikroskop Binokuler',
        kategori: 'Optik',
        stok: 4,
        kondisi: 'Baik',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(1.5),
            ),
            child: FormAlatPage(alat: existing, dao: _StubFormAlatDao()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Ubah Alat'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Simpan Perubahan'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
    },
  );
}
