/// Model data master Peminjam sesuai skema tabel `peminjam`.
class Peminjam {
  const Peminjam({
    this.id,
    required this.nim,
    required this.nama,
    required this.prodi,
    required this.noHp,
  });

  final int? id;
  final String nim;
  final String nama;
  final String prodi;
  final String noHp;

  factory Peminjam.fromMap(Map<String, dynamic> map) {
    return Peminjam(
      id: map['id'] as int?,
      nim: map['nim'] as String,
      nama: map['nama'] as String,
      prodi: map['prodi'] as String,
      noHp: map['no_hp'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'nim': nim,
      'nama': nama,
      'prodi': prodi,
      'no_hp': noHp,
    };
  }

  Peminjam copyWith({
    int? id,
    String? nim,
    String? nama,
    String? prodi,
    String? noHp,
  }) {
    return Peminjam(
      id: id ?? this.id,
      nim: nim ?? this.nim,
      nama: nama ?? this.nama,
      prodi: prodi ?? this.prodi,
      noHp: noHp ?? this.noHp,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Peminjam &&
        other.id == id &&
        other.nim == nim &&
        other.nama == nama &&
        other.prodi == prodi &&
        other.noHp == noHp;
  }

  @override
  int get hashCode => Object.hash(id, nim, nama, prodi, noHp);

  @override
  String toString() {
    return 'Peminjam(id: $id, nim: $nim, nama: $nama, prodi: $prodi, noHp: $noHp)';
  }
}
