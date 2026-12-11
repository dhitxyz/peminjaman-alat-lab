/// Model data master Alat Laboratorium sesuai skema tabel `alat`.
class Alat {
  const Alat({
    this.id,
    required this.kode,
    required this.nama,
    required this.kategori,
    required this.stok,
    required this.kondisi,
  });

  final int? id;
  final String kode;
  final String nama;
  final String kategori;
  final int stok;
  final String kondisi;

  factory Alat.fromMap(Map<String, dynamic> map) {
    return Alat(
      id: map['id'] as int?,
      kode: map['kode'] as String,
      nama: map['nama'] as String,
      kategori: map['kategori'] as String,
      stok: map['stok'] as int,
      kondisi: map['kondisi'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'kode': kode,
      'nama': nama,
      'kategori': kategori,
      'stok': stok,
      'kondisi': kondisi,
    };
  }

  Alat copyWith({
    int? id,
    String? kode,
    String? nama,
    String? kategori,
    int? stok,
    String? kondisi,
  }) {
    return Alat(
      id: id ?? this.id,
      kode: kode ?? this.kode,
      nama: nama ?? this.nama,
      kategori: kategori ?? this.kategori,
      stok: stok ?? this.stok,
      kondisi: kondisi ?? this.kondisi,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Alat &&
        other.id == id &&
        other.kode == kode &&
        other.nama == nama &&
        other.kategori == kategori &&
        other.stok == stok &&
        other.kondisi == kondisi;
  }

  @override
  int get hashCode => Object.hash(id, kode, nama, kategori, stok, kondisi);

  @override
  String toString() {
    return 'Alat(id: $id, kode: $kode, nama: $nama, kategori: $kategori, stok: $stok, kondisi: $kondisi)';
  }
}
