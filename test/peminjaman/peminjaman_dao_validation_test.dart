import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/peminjaman_dao.dart';
import 'package:peminjaman_alat_lab/models/peminjaman.dart';

void main() {
  const dao = PeminjamanDao();

  group('C1: Validasi PeminjamanDao sebelum akses database', () {
    test('menolak jumlah pinjam nol atau negatif', () async {
      const zeroJumlah = Peminjaman(
        peminjamId: 1,
        alatId: 1,
        jumlah: 0,
        tglPinjam: '2026-12-11',
        batasKembali: '2026-12-13',
        status: 'Dipinjam',
      );
      const negativeJumlah = Peminjaman(
        peminjamId: 1,
        alatId: 1,
        jumlah: -2,
        tglPinjam: '2026-12-11',
        batasKembali: '2026-12-13',
        status: 'Dipinjam',
      );

      await expectLater(
        () => dao.insertPeminjaman(zeroJumlah),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        () => dao.insertPeminjaman(negativeJumlah),
        throwsA(isA<StateError>()),
      );
    });

    test(
      'menolak batas kembali sebelum tanggal pinjam atau format salah',
      () async {
        const batasSebelumPinjam = Peminjaman(
          peminjamId: 1,
          alatId: 1,
          jumlah: 1,
          tglPinjam: '2026-12-11',
          batasKembali: '2026-12-10',
          status: 'Dipinjam',
        );
        const formatSalah = Peminjaman(
          peminjamId: 1,
          alatId: 1,
          jumlah: 1,
          tglPinjam: '11-12-2026',
          batasKembali: '2026-12-13',
          status: 'Dipinjam',
        );

        await expectLater(
          () => dao.insertPeminjaman(batasSebelumPinjam),
          throwsA(isA<StateError>()),
        );
        await expectLater(
          () => dao.insertPeminjaman(formatSalah),
          throwsA(isA<StateError>()),
        );
      },
    );

    test(
      'menolak status awal bukan Dipinjam atau tglKembali sudah terisi',
      () async {
        const statusSalah = Peminjaman(
          peminjamId: 1,
          alatId: 1,
          jumlah: 1,
          tglPinjam: '2026-12-11',
          batasKembali: '2026-12-13',
          status: 'Dikembalikan',
        );
        const adaTglKembali = Peminjaman(
          peminjamId: 1,
          alatId: 1,
          jumlah: 1,
          tglPinjam: '2026-12-11',
          batasKembali: '2026-12-13',
          tglKembali: '2026-12-12',
          status: 'Dipinjam',
        );

        await expectLater(
          () => dao.insertPeminjaman(statusSalah),
          throwsA(isA<StateError>()),
        );
        await expectLater(
          () => dao.insertPeminjaman(adaTglKembali),
          throwsA(isA<StateError>()),
        );
      },
    );

    test(
      'menolak ID peminjam, alat, atau pengembalian yang tidak positif',
      () async {
        const invalidMasterId = Peminjaman(
          peminjamId: 0,
          alatId: 1,
          jumlah: 1,
          tglPinjam: '2026-12-11',
          batasKembali: '2026-12-13',
          status: 'Dipinjam',
        );

        await expectLater(
          () => dao.insertPeminjaman(invalidMasterId),
          throwsA(isA<StateError>()),
        );
        await expectLater(
          () => dao.kembalikanPeminjaman(0),
          throwsA(isA<StateError>()),
        );
      },
    );
  });
}
