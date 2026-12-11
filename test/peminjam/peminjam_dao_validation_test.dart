import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/database/peminjam_dao.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';

void main() {
  const dao = PeminjamDao();

  group('PeminjamDao validasi input sebelum akses SQLite', () {
    test('insertPeminjam menolak NIM kosong atau non-angka', () async {
      await expectLater(
        () => dao.insertPeminjam(
          const Peminjam(
            nim: '   ',
            nama: 'Andi',
            prodi: 'Sistem Informasi',
            noHp: '081234567890',
          ),
        ),
        throwsA(isA<StateError>()),
      );

      await expectLater(
        () => dao.insertPeminjam(
          const Peminjam(
            nim: '23SI001',
            nama: 'Andi',
            prodi: 'Sistem Informasi',
            noHp: '081234567890',
          ),
        ),
        throwsA(isA<StateError>()),
      );
    });

    test(
      'insertPeminjam menolak nama/prodi kosong dan noHp non-angka',
      () async {
        await expectLater(
          () => dao.insertPeminjam(
            const Peminjam(
              nim: '2301010001',
              nama: '   ',
              prodi: 'Sistem Informasi',
              noHp: '081234567890',
            ),
          ),
          throwsA(isA<StateError>()),
        );

        await expectLater(
          () => dao.insertPeminjam(
            const Peminjam(
              nim: '2301010001',
              nama: 'Andi',
              prodi: '',
              noHp: '081234567890',
            ),
          ),
          throwsA(isA<StateError>()),
        );

        await expectLater(
          () => dao.insertPeminjam(
            const Peminjam(
              nim: '2301010001',
              nama: 'Andi',
              prodi: 'Sistem Informasi',
              noHp: '+6281234567890',
            ),
          ),
          throwsA(isA<StateError>()),
        );
      },
    );

    test('updatePeminjam menolak id null', () async {
      await expectLater(
        () => dao.updatePeminjam(
          const Peminjam(
            nim: '2301010001',
            nama: 'Andi',
            prodi: 'Sistem Informasi',
            noHp: '081234567890',
          ),
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('isNimTerpakai mengembalikan false untuk input kosong', () async {
      expect(await dao.isNimTerpakai('   '), isFalse);
    });
  });
}
