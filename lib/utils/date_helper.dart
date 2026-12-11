import 'package:intl/intl.dart';

/// Utilitas tanggal lokal berformat yyyy-MM-dd dan perhitungan keterlambatan tanpa jam.
class DateHelper {
  DateHelper._();

  static final DateFormat _isoFormat = DateFormat('yyyy-MM-dd');
  static final RegExp _isoPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static const List<String> _bulanSingkat = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Mengembalikan tanggal lokal tanpa komponen jam.
  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Mengembalikan tanggal hari ini (lokal, tanpa jam).
  static DateTime today({DateTime? now}) {
    return dateOnly(now ?? DateTime.now());
  }

  /// Memformat [DateTime] menjadi string lokal `yyyy-MM-dd`.
  static String formatIso(DateTime date) {
    return _isoFormat.format(dateOnly(date));
  }

  /// Mengembalikan tanggal hari ini dalam format `yyyy-MM-dd`.
  static String todayIso({DateTime? now}) {
    return formatIso(today(now: now));
  }

  /// Mengurai string `yyyy-MM-dd` menjadi [DateTime] lokal tanpa jam.
  /// Melempar [FormatException] jika format atau kalender tidak valid.
  static DateTime parseIso(String value) {
    final trimmed = value.trim();
    if (!_isoPattern.hasMatch(trimmed)) {
      throw FormatException('Format tanggal harus yyyy-MM-dd: $value');
    }
    final parts = trimmed.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);

    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      throw FormatException('Tanggal kalender tidak valid: $value');
    }
    return parsed;
  }

  /// Memformat string `yyyy-MM-dd` menjadi tampilan ramah baca, mis. `11 Des 2026`.
  static String formatDisplay(String isoDate) {
    final date = parseIso(isoDate);
    return formatDisplayDate(date);
  }

  /// Memformat [DateTime] menjadi tampilan ramah baca, mis. `11 Des 2026`.
  static String formatDisplayDate(DateTime date) {
    final d = dateOnly(date);
    final day = d.day.toString().padLeft(2, '0');
    final month = _bulanSingkat[d.month - 1];
    return '$day $month ${d.year}';
  }

  /// Menghitung selisih hari kalender `(end - start)` tanpa dipengaruhi jam/DST.
  static int selisihHari(DateTime start, DateTime end) {
    final utcStart = DateTime.utc(start.year, start.month, start.day);
    final utcEnd = DateTime.utc(end.year, end.month, end.day);
    return utcEnd.difference(utcStart).inDays;
  }

  /// Menghitung jumlah hari keterlambatan dari komponen tanggal tanpa jam.
  /// - Jika [status] bukan `'Dipinjam'` (mis. `'Dikembalikan'`), hasil selalu `0`.
  /// - Jika tenggat hari ini atau di masa depan, hasil `0`.
  /// - Jika tenggat kemarin, hasil `1`.
  static int hitungHariTerlambat(
    String batasKembali, {
    required String status,
    DateTime? hariIni,
  }) {
    if (status.trim() != 'Dipinjam') {
      return 0;
    }
    final batas = parseIso(batasKembali);
    final sekarang = today(now: hariIni);
    final selisih = selisihHari(batas, sekarang);
    return selisih > 0 ? selisih : 0;
  }

  /// Mengembalikan `true` jika pinjaman aktif sudah melewati [batasKembali].
  static bool isTerlambat(
    String batasKembali, {
    required String status,
    DateTime? hariIni,
  }) {
    return hitungHariTerlambat(batasKembali, status: status, hariIni: hariIni) >
        0;
  }

  /// Menghitung status tampilan transaksi tanpa menyimpan status `Terlambat` ke database:
  /// - `'Dikembalikan'` jika status transaksi `'Dikembalikan'` (tidak pernah `'Terlambat'`)
  /// - `'Terlambat'` jika status `'Dipinjam'` dan melewati [batasKembali]
  /// - `'Dipinjam'` jika status `'Dipinjam'` dan belum melewati [batasKembali] (termasuk tenggat hari ini)
  static String statusTampilan({
    required String status,
    required String batasKembali,
    DateTime? hariIni,
  }) {
    final normalizedStatus = status.trim();
    if (normalizedStatus == 'Dikembalikan') {
      return 'Dikembalikan';
    }
    try {
      final hariTerlambat = hitungHariTerlambat(
        batasKembali,
        status: normalizedStatus,
        hariIni: hariIni,
      );
      return hariTerlambat > 0 ? 'Terlambat' : 'Dipinjam';
    } on FormatException {
      return normalizedStatus.isEmpty ? 'Dipinjam' : normalizedStatus;
    }
  }

  /// Menghasilkan label tampilan lengkap termasuk jumlah hari keterlambatan (`Terlambat N hari`).
  static String labelStatusTampilan({
    required String status,
    required String batasKembali,
    DateTime? hariIni,
  }) {
    final normalizedStatus = status.trim();
    if (normalizedStatus == 'Dikembalikan') {
      return 'Dikembalikan';
    }
    try {
      final hariTerlambat = hitungHariTerlambat(
        batasKembali,
        status: normalizedStatus,
        hariIni: hariIni,
      );
      if (hariTerlambat > 0) {
        return 'Terlambat $hariTerlambat hari';
      }
      return 'Dipinjam';
    } on FormatException {
      return normalizedStatus.isEmpty ? 'Dipinjam' : normalizedStatus;
    }
  }

  /// Memeriksa apakah [batasKembali] >= [tglPinjam] berdasarkan tanggal kalender.
  static bool isBatasKembaliValid(String tglPinjam, String batasKembali) {
    final pinjam = parseIso(tglPinjam);
    final batas = parseIso(batasKembali);
    return selisihHari(pinjam, batas) >= 0;
  }
}
