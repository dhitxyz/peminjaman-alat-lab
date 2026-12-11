/// Model data transaksi Peminjaman sesuai skema tabel `peminjaman`.
/// Nama hasil JOIN (`nama_alat`, `nama_peminjam`) bukan kolom transaksi.
class Peminjaman {
  const Peminjaman({
    this.id,
    required this.peminjamId,
    required this.alatId,
    required this.jumlah,
    required this.tglPinjam,
    required this.batasKembali,
    this.tglKembali,
    required this.status,
  });

  final int? id;
  final int peminjamId;
  final int alatId;
  final int jumlah;
  final String tglPinjam;
  final String batasKembali;
  final String? tglKembali;
  final String status;

  factory Peminjaman.fromMap(Map<String, dynamic> map) {
    return Peminjaman(
      id: map['id'] as int?,
      peminjamId: map['peminjam_id'] as int,
      alatId: map['alat_id'] as int,
      jumlah: map['jumlah'] as int,
      tglPinjam: map['tgl_pinjam'] as String,
      batasKembali: map['batas_kembali'] as String,
      tglKembali: map['tgl_kembali'] as String?,
      status: map['status'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'peminjam_id': peminjamId,
      'alat_id': alatId,
      'jumlah': jumlah,
      'tgl_pinjam': tglPinjam,
      'batas_kembali': batasKembali,
      'tgl_kembali': tglKembali,
      'status': status,
    };
  }

  Peminjaman copyWith({
    int? id,
    int? peminjamId,
    int? alatId,
    int? jumlah,
    String? tglPinjam,
    String? batasKembali,
    String? tglKembali,
    bool clearTglKembali = false,
    String? status,
  }) {
    return Peminjaman(
      id: id ?? this.id,
      peminjamId: peminjamId ?? this.peminjamId,
      alatId: alatId ?? this.alatId,
      jumlah: jumlah ?? this.jumlah,
      tglPinjam: tglPinjam ?? this.tglPinjam,
      batasKembali: batasKembali ?? this.batasKembali,
      tglKembali: clearTglKembali ? null : (tglKembali ?? this.tglKembali),
      status: status ?? this.status,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Peminjaman &&
        other.id == id &&
        other.peminjamId == peminjamId &&
        other.alatId == alatId &&
        other.jumlah == jumlah &&
        other.tglPinjam == tglPinjam &&
        other.batasKembali == batasKembali &&
        other.tglKembali == tglKembali &&
        other.status == status;
  }

  @override
  int get hashCode => Object.hash(
    id,
    peminjamId,
    alatId,
    jumlah,
    tglPinjam,
    batasKembali,
    tglKembali,
    status,
  );

  @override
  String toString() {
    return 'Peminjaman(id: $id, peminjamId: $peminjamId, alatId: $alatId, jumlah: $jumlah, tglPinjam: $tglPinjam, batasKembali: $batasKembali, tglKembali: $tglKembali, status: $status)';
  }
}
