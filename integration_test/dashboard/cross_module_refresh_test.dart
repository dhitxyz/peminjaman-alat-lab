import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:peminjaman_alat_lab/database/database_helper.dart';
import 'package:peminjaman_alat_lab/main.dart';
import 'package:peminjaman_alat_lab/widgets/status_badge.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testDbName = 'test_d2_cross_module_refresh.db';

  setUp(() async {
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
    await DatabaseHelper.instance.configureForTest(databaseName: testDbName);
  });

  tearDown(() async {
    await DatabaseHelper.instance.resetForTest(deleteFile: true);
  });

  Future<void> tapNavTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectDashboardValues({
    required String jenisAlat,
    required String unitDipinjam,
    required String terlambat,
  }) {
    expect(
      find.descendant(
        of: find.byKey(const Key('card_total_jenis_alat')),
        matching: find.text(jenisAlat),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('card_total_unit_dipinjam')),
        matching: find.text(unitDipinjam),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('card_total_terlambat')),
        matching: find.text(terlambat),
      ),
      findsOneWidget,
    );
  }

  testWidgets(
    'D2: Alur lintas modul tambah/edit alat, tambah peminjam, pinjam, kembali, dan pindah tab selalu aktual',
    (WidgetTester tester) async {
      await tester.pumpWidget(MyApp(hariIni: DateTime(2026, 12, 11)));
      await tester.pumpAndSettle();

      // 1. Dashboard awal: 0 / 0 / 0
      expectDashboardValues(jenisAlat: '0', unitDipinjam: '0', terlambat: '0');

      // 2. Tab Alat -> Tambah Alat baru (stok 5)
      await tapNavTab(tester, 'Alat');
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kode Alat'),
        'ALT-901',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Alat'),
        'Mikroskop Integrasi',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kategori'),
        'Optik',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Stok'),
        '5',
      );
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('Mikroskop Integrasi'), findsOneWidget);
      expect(find.textContaining('5'), findsWidgets);

      // Edit Alat: ubah nama & stok 5 -> 6
      await tester.tap(find.byTooltip('Ubah Alat'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Alat'),
        'Mikroskop Pro',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Stok'),
        '6',
      );
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('Mikroskop Pro'), findsOneWidget);

      // Pindah ke Dashboard -> totalJenisAlat otomatis jadi 1
      await tapNavTab(tester, 'Dashboard');
      expectDashboardValues(jenisAlat: '1', unitDipinjam: '0', terlambat: '0');

      // 3. Tab Peminjam -> Tambah Peminjam baru
      await tapNavTab(tester, 'Peminjam');
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'NIM'),
        '2301010999',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Lengkap'),
        'Panji Integrasi',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Program Studi'),
        'Sistem Informasi',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nomor HP'),
        '081234560999',
      );
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('Panji Integrasi'), findsOneWidget);

      // 4. Tab Peminjaman -> Pinjam 2 unit dengan tenggat kemarin (2026-12-10)
      await tapNavTab(tester, 'Peminjaman');
      await tester.tap(find.byKey(const Key('fab_tambah_peminjaman')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dropdown_peminjam')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Panji Integrasi (2301010999)').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dropdown_alat')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mikroskop Pro (ALT-901) - Stok 6').last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('field_jumlah_pinjam')), '2');
      await tester.enterText(
        find.byKey(const Key('field_tgl_pinjam')),
        '2026-12-09',
      );
      await tester.enterText(
        find.byKey(const Key('field_batas_kembali')),
        '2026-12-10',
      );
      await tester.ensureVisible(
        find.byKey(const Key('button_simpan_peminjaman')),
      );
      await tester.tap(find.byKey(const Key('button_simpan_peminjaman')));
      await tester.pumpAndSettle();

      expect(find.text('Mikroskop Pro'), findsOneWidget);
      expect(find.text('Terlambat 1 hari'), findsOneWidget);

      // Pindah ke Tab Alat -> stok otomatis berkurang 6 -> 4
      await tapNavTab(tester, 'Alat');
      expect(find.text('Mikroskop Pro'), findsOneWidget);
      expect(find.textContaining('Stok: 4'), findsOneWidget);

      // Pindah ke Tab Dashboard -> 1 jenis, 2 unit dipinjam, 1 terlambat
      await tapNavTab(tester, 'Dashboard');
      expectDashboardValues(jenisAlat: '1', unitDipinjam: '2', terlambat: '1');

      // 5. Tab Peminjaman -> Detail -> Kembalikan alat
      await tapNavTab(tester, 'Peminjaman');
      await tester.tap(find.text('Mikroskop Pro'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('button_kembalikan_alat')),
      );
      await tester.tap(find.byKey(const Key('button_kembalikan_alat')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('button_konfirmasi_kembali')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(StatusBadge),
          matching: find.text('Dikembalikan'),
        ),
        findsOneWidget,
      );

      // Pindah ke Tab Alat -> stok otomatis kembali 4 -> 6
      await tapNavTab(tester, 'Alat');
      expect(find.textContaining('Stok: 6'), findsOneWidget);

      // Pindah ke Tab Dashboard -> 1 jenis, 0 unit dipinjam, 0 terlambat
      await tapNavTab(tester, 'Dashboard');
      expectDashboardValues(jenisAlat: '1', unitDipinjam: '0', terlambat: '0');
    },
  );
}
