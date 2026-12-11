import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/dashboard_dao.dart';
import 'package:peminjaman_alat_lab/pages/dashboard/dashboard_page.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';

class _FakeDashboardDao extends DashboardDao {
  _FakeDashboardDao(this._onGetRingkasan);

  final Future<Map<String, int>> Function({DateTime? hariIni}) _onGetRingkasan;

  @override
  Future<Map<String, int>> getRingkasan({DateTime? hariIni}) =>
      _onGetRingkasan(hariIni: hariIni);
}

void main() {
  group('D1: DashboardPage', () {
    testWidgets('menampilkan loading state sebelum ringkasan selesai dimuat', (
      WidgetTester tester,
    ) async {
      final completer = Completer<Map<String, int>>();
      final dao = _FakeDashboardDao(({hariIni}) => completer.future);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DashboardPage(dao: dao),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Memuat ringkasan dashboard...'), findsOneWidget);

      completer.complete(const <String, int>{
        'totalJenisAlat': 0,
        'totalUnitDipinjam': 0,
        'totalTerlambat': 0,
      });
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets(
      'menampilkan 3 kartu ringkasan dan empty state saat semua data masih kosong',
      (WidgetTester tester) async {
        final dao = _FakeDashboardDao(
          ({hariIni}) async => const <String, int>{
            'totalJenisAlat': 0,
            'totalUnitDipinjam': 0,
            'totalTerlambat': 0,
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: DashboardPage(dao: dao),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('card_total_jenis_alat')), findsOneWidget);
        expect(
          find.byKey(const Key('card_total_unit_dipinjam')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('card_total_terlambat')), findsOneWidget);
        expect(find.text('Belum ada data laboratorium'), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan angka ringkasan akurat pada 3 kartu sesuai kontrak',
      (WidgetTester tester) async {
        final dao = _FakeDashboardDao(
          ({hariIni}) async => const <String, int>{
            'totalJenisAlat': 6,
            'totalUnitDipinjam': 9,
            'totalTerlambat': 2,
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: DashboardPage(dao: dao),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const Key('card_total_jenis_alat')),
            matching: find.text('6'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('card_total_unit_dipinjam')),
            matching: find.text('9'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('card_total_terlambat')),
            matching: find.text('2'),
          ),
          findsOneWidget,
        );
        expect(find.text('Belum ada data laboratorium'), findsNothing);
      },
    );

    testWidgets('menampilkan error state dan tombol Coba Lagi memuat ulang', (
      WidgetTester tester,
    ) async {
      var attempts = 0;
      final dao = _FakeDashboardDao(({hariIni}) async {
        attempts++;
        if (attempts == 1) {
          throw StateError('Gagal membaca ringkasan.');
        }
        return const <String, int>{
          'totalJenisAlat': 3,
          'totalUnitDipinjam': 4,
          'totalTerlambat': 1,
        };
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DashboardPage(dao: dao),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat dashboard'), findsOneWidget);
      expect(find.text('Gagal membaca ringkasan.'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(attempts, 2);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets(
      'tampil rapi tanpa overflow pada layar kecil (320x568) & skala font 1.5x',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final dao = _FakeDashboardDao(
          ({hariIni}) async => const <String, int>{
            'totalJenisAlat': 12,
            'totalUnitDipinjam': 18,
            'totalTerlambat': 3,
          },
        );

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(1.5),
            ),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: DashboardPage(dao: dao),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });
}
