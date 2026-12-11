import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/theme/app_theme.dart';
import 'package:peminjaman_alat_lab/widgets/empty_state.dart';
import 'package:peminjaman_alat_lab/widgets/status_badge.dart';

void main() {
  group('EmptyState', () {
    testWidgets('menampilkan judul, pesan, dan menjalankan aksi tombol', (
      WidgetTester tester,
    ) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: EmptyState(
              icon: Icons.inbox_outlined,
              title: 'Belum ada data',
              message: 'Silakan tambahkan data terlebih dahulu.',
              actionLabel: 'Tambah',
              onAction: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Belum ada data'), findsOneWidget);
      expect(
        find.text('Silakan tambahkan data terlebih dahulu.'),
        findsOneWidget,
      );
      expect(find.text('Tambah'), findsOneWidget);

      await tester.tap(find.text('Tambah'));
      expect(tapped, isTrue);
    });

    testWidgets('preset error menampilkan tombol Coba Lagi', (
      WidgetTester tester,
    ) async {
      var retried = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: EmptyState.error(
              message: 'Gagal memuat data.',
              onAction: () => retried = true,
            ),
          ),
        ),
      );

      expect(find.text('Terjadi kesalahan'), findsOneWidget);
      expect(find.text('Gagal memuat data.'), findsOneWidget);
      await tester.tap(find.text('Coba Lagi'));
      expect(retried, isTrue);
    });
  });

  group('StatusBadge', () {
    testWidgets('menampilkan teks dan warna sesuai kontrak status', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Wrap(
              children: <Widget>[
                const StatusBadge.baik(),
                const StatusBadge.dikembalikan(),
                const StatusBadge.dipinjam(),
                const StatusBadge.terlambat(label: 'Terlambat 2 hari'),
                const StatusBadge.rusak(),
                const StatusBadge.stokKosong(),
                StatusBadge.fromStatus('Dipinjam', label: 'Sedang Dipinjam'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Baik'), findsOneWidget);
      expect(find.text('Dikembalikan'), findsOneWidget);
      expect(find.text('Dipinjam'), findsOneWidget);
      expect(find.text('Terlambat 2 hari'), findsOneWidget);
      expect(find.text('Rusak'), findsOneWidget);
      expect(find.text('Stok Kosong'), findsOneWidget);
      expect(find.text('Sedang Dipinjam'), findsOneWidget);

      final baikBadge = tester.widget<StatusBadge>(
        find.byWidgetPredicate((w) => w is StatusBadge && w.label == 'Baik'),
      );
      expect(baikBadge.foregroundColor, AppTheme.successColor);

      final dipinjamBadge = tester.widget<StatusBadge>(
        find.byWidgetPredicate(
          (w) => w is StatusBadge && w.label == 'Dipinjam',
        ),
      );
      expect(dipinjamBadge.foregroundColor, AppTheme.infoColor);

      final terlambatBadge = tester.widget<StatusBadge>(
        find.byWidgetPredicate(
          (w) => w is StatusBadge && w.label == 'Terlambat 2 hari',
        ),
      );
      expect(terlambatBadge.foregroundColor, AppTheme.dangerColor);

      final kosongBadge = tester.widget<StatusBadge>(
        find.byWidgetPredicate(
          (w) => w is StatusBadge && w.label == 'Stok Kosong',
        ),
      );
      expect(kosongBadge.foregroundColor, AppTheme.neutralColor);
    });
  });
}
