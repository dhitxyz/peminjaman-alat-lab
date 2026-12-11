import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/utils/date_helper.dart';

void main() {
  group('DateHelper', () {
    test('formatIso dan parseIso round-trip yyyy-MM-dd tanpa jam', () {
      final dateWithTime = DateTime(2026, 12, 11, 23, 59, 59);
      final iso = DateHelper.formatIso(dateWithTime);
      expect(iso, '2026-12-11');

      final parsed = DateHelper.parseIso(iso);
      expect(parsed, DateTime(2026, 12, 11));
      expect(parsed.hour, 0);
      expect(parsed.minute, 0);
    });

    test('parseIso menolak format dan tanggal kalender tidak valid', () {
      expect(() => DateHelper.parseIso('11-12-2026'), throwsFormatException);
      expect(() => DateHelper.parseIso('2026-02-30'), throwsFormatException);
      expect(() => DateHelper.parseIso('invalid'), throwsFormatException);
    });

    test('formatDisplay menampilkan tanggal ramah baca', () {
      expect(DateHelper.formatDisplay('2026-12-11'), '11 Des 2026');
      expect(DateHelper.formatDisplay('2026-05-03'), '03 Mei 2026');
    });

    test(
      'hitungHariTerlambat: tenggat hari ini 0, kemarin 1, kembali selalu 0',
      () {
        final hariIni = DateTime(2026, 12, 11, 22, 30);

        // Tenggat hari ini: belum terlambat
        expect(
          DateHelper.hitungHariTerlambat(
            '2026-12-11',
            status: 'Dipinjam',
            hariIni: hariIni,
          ),
          0,
        );
        expect(
          DateHelper.isTerlambat(
            '2026-12-11',
            status: 'Dipinjam',
            hariIni: hariIni,
          ),
          isFalse,
        );

        // Tenggat kemarin: terlambat 1 hari
        expect(
          DateHelper.hitungHariTerlambat(
            '2026-12-10',
            status: 'Dipinjam',
            hariIni: hariIni,
          ),
          1,
        );
        expect(
          DateHelper.isTerlambat(
            '2026-12-10',
            status: 'Dipinjam',
            hariIni: hariIni,
          ),
          isTrue,
        );

        // Tenggat 5 hari lalu: terlambat 5 hari
        expect(
          DateHelper.hitungHariTerlambat(
            '2026-12-06',
            status: 'Dipinjam',
            hariIni: hariIni,
          ),
          5,
        );

        // Sudah dikembalikan: tidak pernah terlambat
        expect(
          DateHelper.hitungHariTerlambat(
            '2026-12-01',
            status: 'Dikembalikan',
            hariIni: hariIni,
          ),
          0,
        );
        expect(
          DateHelper.isTerlambat(
            '2026-12-01',
            status: 'Dikembalikan',
            hariIni: hariIni,
          ),
          isFalse,
        );
      },
    );

    test('isBatasKembaliValid memeriksa batas >= tanggal pinjam', () {
      expect(
        DateHelper.isBatasKembaliValid('2026-12-11', '2026-12-11'),
        isTrue,
      );
      expect(
        DateHelper.isBatasKembaliValid('2026-12-11', '2026-12-15'),
        isTrue,
      );
      expect(
        DateHelper.isBatasKembaliValid('2026-12-11', '2026-12-10'),
        isFalse,
      );
    });
  });
}
