import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_alat_lab/models/alat.dart';
import 'package:peminjaman_alat_lab/models/peminjam.dart';
import 'package:peminjaman_alat_lab/models/peminjaman.dart';
import 'package:peminjaman_alat_lab/utils/date_helper.dart';

void main() {
  group('F3: Model Alat', () {
    test('toMap/fromMap round-trip dengan id nullable sebelum insert', () {
      const alatBaru = Alat(
        kode: 'ALT-001',
        nama: 'Mikroskop Digital',
        kategori: 'Optik',
        stok: 5,
        kondisi: 'Baik',
      );

      final map = alatBaru.toMap();
      expect(map.containsKey('id'), isFalse);
      expect(map, <String, dynamic>{
        'kode': 'ALT-001',
        'nama': 'Mikroskop Digital',
        'kategori': 'Optik',
        'stok': 5,
        'kondisi': 'Baik',
      });
      expect(Alat.fromMap(map), alatBaru);
    });

    test('toMap/fromMap round-trip dengan id terisi dan copyWith', () {
      const alat = Alat(
        id: 10,
        kode: 'ALT-002',
        nama: 'Osiloskop',
        kategori: 'Elektronika',
        stok: 0,
        kondisi: 'Rusak',
      );

      final map = alat.toMap();
      expect(map['id'], 10);
      expect(Alat.fromMap(map), alat);

      final updated = alat.copyWith(stok: 3, kondisi: 'Baik');
      expect(updated.id, 10);
      expect(updated.stok, 3);
      expect(updated.kondisi, 'Baik');
    });
  });

  group('F3: Model Peminjam', () {
    test('toMap/fromMap round-trip menjaga nim dan no_hp sebagai String', () {
      const peminjam = Peminjam(
        nim: '0023010001',
        nama: 'Ni Luh Sari',
        prodi: 'Sistem Informasi',
        noHp: '081234567890',
      );

      final map = peminjam.toMap();
      expect(map.containsKey('id'), isFalse);
      expect(map, <String, dynamic>{
        'nim': '0023010001',
        'nama': 'Ni Luh Sari',
        'prodi': 'Sistem Informasi',
        'no_hp': '081234567890',
      });
      expect(map['nim'], isA<String>());
      expect(map['no_hp'], isA<String>());

      final decoded = Peminjam.fromMap(map);
      expect(decoded, peminjam);
      expect(decoded.nim, '0023010001');
      expect(decoded.noHp, '081234567890');
    });

    test('toMap/fromMap round-trip dengan id terisi dan copyWith', () {
      const peminjam = Peminjam(
        id: 7,
        nim: '2301010042',
        nama: 'I Made Putra',
        prodi: 'Sistem Informasi',
        noHp: '085611223344',
      );

      expect(Peminjam.fromMap(peminjam.toMap()), peminjam);
      final updated = peminjam.copyWith(prodi: 'Teknik Informatika');
      expect(updated.id, 7);
      expect(updated.prodi, 'Teknik Informatika');
    });
  });

  group('F3: Model Peminjaman', () {
    test(
      'toMap/fromMap round-trip status Dipinjam dengan tanggal yyyy-MM-dd',
      () {
        final tglPinjam = DateHelper.formatIso(DateTime(2026, 12, 11, 14, 30));
        final batasKembali = DateHelper.formatIso(DateTime(2026, 12, 14, 8, 0));

        final peminjaman = Peminjaman(
          peminjamId: 1,
          alatId: 2,
          jumlah: 2,
          tglPinjam: tglPinjam,
          batasKembali: batasKembali,
          status: 'Dipinjam',
        );

        final map = peminjaman.toMap();
        expect(map.containsKey('id'), isFalse);
        expect(map.containsKey('nama_alat'), isFalse);
        expect(map.containsKey('nama_peminjam'), isFalse);
        expect(map, <String, dynamic>{
          'peminjam_id': 1,
          'alat_id': 2,
          'jumlah': 2,
          'tgl_pinjam': '2026-12-11',
          'batas_kembali': '2026-12-14',
          'tgl_kembali': null,
          'status': 'Dipinjam',
        });

        final decoded = Peminjaman.fromMap(map);
        expect(decoded, peminjaman);
        expect(DateHelper.parseIso(decoded.tglPinjam), DateTime(2026, 12, 11));
        expect(
          DateHelper.parseIso(decoded.batasKembali),
          DateTime(2026, 12, 14),
        );
        expect(decoded.tglKembali, isNull);
      },
    );

    test('toMap/fromMap round-trip status Dikembalikan dan copyWith', () {
      const peminjaman = Peminjaman(
        id: 5,
        peminjamId: 1,
        alatId: 2,
        jumlah: 1,
        tglPinjam: '2026-12-11',
        batasKembali: '2026-12-14',
        tglKembali: '2026-12-13',
        status: 'Dikembalikan',
      );

      final map = peminjaman.toMap();
      expect(map['id'], 5);
      expect(map['tgl_kembali'], '2026-12-13');
      expect(Peminjaman.fromMap(map), peminjaman);
      expect(
        DateHelper.parseIso(peminjaman.tglKembali!),
        DateTime(2026, 12, 13),
      );

      final reset = peminjaman.copyWith(
        status: 'Dipinjam',
        clearTglKembali: true,
      );
      expect(reset.tglKembali, isNull);
      expect(reset.status, 'Dipinjam');
    });
  });
}
