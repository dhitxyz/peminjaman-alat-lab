# Dokumentasi Modul Transaksi Peminjaman

- **Pemilik Modul**: Panji
- **Branch**: `feat/peminjaman`
- **Cakupan**: Transaksi peminjaman dan pengembalian alat laboratorium (`PeminjamanDao`, `PeminjamanPage`, `FormPeminjamanPage`, `DetailPeminjamanPage`, pembaruan status tampilan di `DateHelper`, pengujian otomatis C1–C8, dan dokumentasi modul).

---

## 1. Struktur File Modul

| File | Peran |
|---|---|
| `lib/database/peminjaman_dao.dart` | DAO transaksi (`getAllPeminjaman`, `insertPeminjaman`, `kembalikanPeminjaman`) dengan JOIN `alat` & `peminjam`, transaksi atomik memakai `txn`, dan proteksi stok/status. |
| `lib/pages/peminjaman/peminjaman_page.dart` | Halaman Daftar Peminjaman (`PeminjamanPage`): daftar transaksi hasil JOIN, badge status & hari keterlambatan, pencarian nama alat/peminjam, filter eksklusif (`Semua`, `Dipinjam`, `Terlambat`, `Dikembalikan`), loading/error/empty state, pull-to-refresh, tombol muat ulang, dan navigasi ke form/detail. |
| `lib/pages/peminjaman/form_peminjaman_page.dart` | Halaman Form Peminjaman (`FormPeminjamanPage`): memuat master asli (`AlatDao` & `PeminjamDao`), menyaring hanya alat `Baik` dengan `stok > 0`, dropdown peminjam & alat, validasi jumlah bulat positif & tanggal `yyyy-MM-dd` (`batas_kembali >= tgl_pinjam`), proteksi double tap, dan penanganan error via `SnackBar`. |
| `lib/pages/peminjaman/detail_peminjaman_page.dart` | Halaman Detail & Pengembalian (`DetailPeminjamanPage`): informasi transaksi lengkap, status tampilan & keterlambatan berbasis `DateHelper`, dialog konfirmasi pengembalian, proteksi pengembalian ganda, dan `Navigator.pop(context, true)`. |
| `lib/utils/date_helper.dart` | Tambahan `DateHelper.statusTampilan` dan `DateHelper.labelStatusTampilan` untuk menghitung status tampilan (`Dipinjam`, `Terlambat N hari`, `Dikembalikan`) dari komponen tanggal tanpa jam. |
| `test/peminjaman/peminjaman_dao_validation_test.dart` | Unit test validasi input `PeminjamanDao` sebelum akses database (C1). |
| `test/peminjaman/peminjaman_page_test.dart` | Widget test daftar transaksi, JOIN, tambah via FAB + refresh, dan filter eksklusif + pencarian (C2, C4, C6). |
| `test/peminjaman/form_peminjaman_page_test.dart` | Widget test master kosong, filter alat `Baik` stok `> 0`, validator jumlah/tanggal, error DAO `SnackBar`, dan proteksi double tap (C3, C4). |
| `test/peminjaman/detail_peminjaman_page_test.dart` | Widget test detail, batal aman, konfirmasi + proteksi ganda, error `SnackBar`, dan status `Dikembalikan` (C5). |
| `test/peminjaman/keterlambatan_test.dart` | Unit & widget test aturan keterlambatan C7 pada `DateHelper`, `PeminjamanPage`, dan `DetailPeminjamanPage`. |
| `test/peminjaman/peminjaman_polish_test.dart` | Widget test responsivitas layar kecil `320x568` & skala font `1.5x` tanpa overflow pada ketiga halaman + dialog konfirmasi (C8). |
| `integration_test/peminjaman/peminjaman_dao_test.dart` | Integration test SQLite Android terisolasi (`test_c1_peminjaman_dao.db`) untuk C1 & proteksi pengembalian. |
| `integration_test/peminjaman/peminjaman_page_test.dart` | Integration test SQLite Android terisolasi (`test_c2_peminjaman_page.db`) untuk C2 & C6. |
| `integration_test/peminjaman/form_peminjaman_page_test.dart` | Integration test SQLite Android terisolasi (`test_c3_form_peminjaman_page.db`) untuk C3. |
| `integration_test/peminjaman/simpan_peminjaman_test.dart` | Integration test SQLite Android terisolasi (`test_c4_simpan_peminjaman.db`) untuk C4. |
| `integration_test/peminjaman/pengembalian_test.dart` | Integration test SQLite Android terisolasi (`test_c5_pengembalian.db`) untuk C5. |

---

## 2. Kontrak `PeminjamanDao` & Aturan Bisnis

`PeminjamanDao` memiliki constructor tanpa argumen (`const PeminjamanDao()`), memakai `DatabaseHelper.instance`, dan seluruh method mengembalikan `Future`:

- `getAllPeminjaman() -> Future<List<Map<String, dynamic>>>`
  - Mengembalikan seluruh kolom tabel `peminjaman` (`id`, `peminjam_id`, `alat_id`, `jumlah`, `tgl_pinjam`, `batas_kembali`, `tgl_kembali`, `status`) ditambah `nama_alat` dan `nama_peminjam` hasil `INNER JOIN` dengan `alat` dan `peminjam`.
  - Transaksi aktif (`Dipinjam`) diurutkan lebih dulu berdasarkan `batas_kembali ASC`.
- `insertPeminjaman(Peminjaman peminjaman) -> Future<int>`
  - Memvalidasi `peminjamId > 0`, `alatId > 0`, `jumlah > 0`, format tanggal lokal `yyyy-MM-dd`, `batas_kembali >= tgl_pinjam`, status awal `Dipinjam`, dan `tgl_kembali == null`.
  - Dalam satu `db.transaction` menggunakan `txn`: memeriksa peminjam dan alat ada, kondisi alat `Baik`, stok mencukupi (`stok >= jumlah`), mengurangi stok secara bersyarat (`WHERE id = ? AND kondisi = 'Baik' AND stok >= ?`), lalu menyisipkan baris transaksi.
  - Jika gagal (stok kurang, alat `Rusak`, FK tidak valid), melempar `StateError` dengan pesan jelas dan SQLite melakukan rollback sehingga stok tidak berubah.
- `kembalikanPeminjaman(int id, {DateTime? tanggalKembali}) -> Future<void>`
  - Dalam satu `db.transaction` menggunakan `txn`: memeriksa transaksi ada dan masih berstatus `Dipinjam` (`tgl_kembali IS NULL`), memvalidasi `tgl_kembali >= tgl_pinjam`, melakukan update bersyarat ke `Dikembalikan` dengan tanggal lokal `yyyy-MM-dd`, lalu menambah stok alat tepat satu kali (`stok = stok + jumlah`).
  - Pengembalian kedua pada transaksi yang sudah `Dikembalikan` ditolak dengan `StateError` tanpa menambah stok.
- **Aturan Keterlambatan (`DateHelper`)**
  - Status `Terlambat` tidak disimpan di database; dihitung dari komponen tanggal tanpa jam.
  - Tenggat hari ini: `0` hari (`Dipinjam`).
  - Tenggat kemarin: `1` hari (`Terlambat 1 hari`).
  - Transaksi sudah `Dikembalikan`: selalu `0` hari (`Dikembalikan`, tidak pernah berlabel `Terlambat`).
- **Kebersihan Produksi**: Tidak ada data seed/dummy atau log debug produksi pada kode `lib/`.

---

## 3. Cara Penggunaan

1. **Melihat, Mencari, dan Menyaring Daftar Transaksi (`PeminjamanPage`)**
   - Buka tab **Peminjaman** pada `NavigationBar`.
   - Ketik nama alat atau nama peminjam pada kolom **Cari nama alat atau peminjam...** untuk menyaring daftar secara langsung.
   - Pilih chip filter eksklusif: **Semua**, **Dipinjam** (aktif belum melewati tenggat), **Terlambat** (aktif sudah melewati tenggat), atau **Dikembalikan**.
   - Jika pencarian/filter tidak menemukan hasil, tekan **Reset Filter**.
2. **Mencatat Peminjaman Baru (`FormPeminjamanPage`)**
   - Tekan tombol **Pinjam** (FAB) atau **Tambah Peminjaman** pada empty state.
   - Jika data peminjam atau alat layak (`Baik` & `stok > 0`) masih kosong, halaman menampilkan pesan panduan dan tombol **Muat Ulang**.
   - Pilih **Peminjam**, pilih **Alat Laboratorium** (hanya alat `Baik` stok `> 0`), isi **Jumlah Pinjam** (bulat positif tidak melebihi stok), serta **Tanggal Pinjam** dan **Batas Kembali** (`yyyy-MM-dd`, dapat memilih lewat ikon kalender).
   - Tekan **Simpan Peminjaman**. Tombol nonaktif selama proses agar double tap tidak membuat transaksi ganda; setelah sukses, daftar otomatis ter-refresh dengan `SnackBar` sukses.
3. **Melihat Detail & Mengembalikan Alat (`DetailPeminjamanPage`)**
   - Ketuk kartu transaksi pada daftar.
   - Periksa rincian alat, peminjam, jumlah, tanggal, status tampilan, dan jumlah hari keterlambatan.
   - Untuk transaksi berstatus `Dipinjam`, tekan **Kembalikan Alat** lalu pilih **Batal** (aman tanpa perubahan) atau **Ya, Kembalikan** untuk memproses pengembalian atomik.
   - Setelah berhasil, daftar kembali ter-refresh, status berubah menjadi `Dikembalikan`, tanggal kembali tersimpan, dan stok alat bertambah otomatis.

---

## 4. Hasil Pengujian Aktual (C1–C8)

### Perintah yang Dijalankan pada Tahap C8
| Perintah | Hasil Aktual | Status |
|---|---|---|
| `dart format lib/pages/peminjaman/peminjaman_page.dart lib/pages/peminjaman/detail_peminjaman_page.dart test/peminjaman/peminjaman_polish_test.dart` | `Formatted 3 files (0 changed) in 0.04 seconds.` | **LULUS** |
| `flutter analyze` | `No issues found! (ran in 1.6s)` | **LULUS** |
| `flutter test` | `79/79 All tests passed!` (seluruh test fondasi, alat, peminjam, dan C1–C8) | **LULUS** |
| `flutter test integration_test/peminjaman -d emulator-5554` | `5/5 All tests passed!` pada emulator Android `emulator-5554` (database uji terisolasi) | **LULUS** |

### Ringkasan Matriks Pengujian Modul Transaksi
| ID | Skenario | Unit / Widget Test (`flutter test`) | Integration Test Android (`emulator-5554`) | Catatan Aktual |
|---|---|---|---|---|
| **C1** | DAO transaksi: pinjam 2 dari stok 5 -> 3; gagal stok kurang/rusak/FK invalid tanpa perubahan stok; kembali atomik | **LULUS** (`peminjaman_dao_validation_test.dart`) | **LULUS** (`peminjaman_dao_test.dart`) | Database uji terisolasi `test_c1_peminjaman_dao.db` |
| **C2** | Daftar transaksi: JOIN `nama_alat`/`nama_peminjam` benar; status & tanggal tampil; empty/error jelas | **LULUS** (`peminjaman_page_test.dart`) | **LULUS** (`peminjaman_page_test.dart`) | Database uji terisolasi `test_c2_peminjaman_page.db` |
| **C3** | Form pinjam: hanya alat `Baik` stok `> 0`; jumlah positif; batas `>=` tanggal pinjam; master kosong diberi pesan | **LULUS** (`form_peminjaman_page_test.dart`) | **LULUS** (`form_peminjaman_page_test.dart`) | Database uji terisolasi `test_c3_form_peminjaman_page.db` |
| **C4** | Simpan pinjam: simpan valid & refresh; stok kurang ditolak; double tap tidak membuat transaksi ganda | **LULUS** (`form_peminjaman_page_test.dart`, `peminjaman_page_test.dart`) | **LULUS** (`simpan_peminjaman_test.dart`) | Database uji terisolasi `test_c4_simpan_peminjaman.db` |
| **C5** | Pengembalian: stok 3 -> 5; kembali kedua ditolak; batal aman; tanggal kembali tersimpan | **LULUS** (`detail_peminjaman_page_test.dart`) | **LULUS** (`pengembalian_test.dart`) | Database uji terisolasi `test_c5_pengembalian.db` |
| **C6** | Filter eksklusif (`Semua`, `Dipinjam`, `Terlambat`, `Dikembalikan`) & pencarian nama | **LULUS** (`peminjaman_page_test.dart`) | **LULUS** (`peminjaman_page_test.dart`) | Terverifikasi pada data SQLite nyata |
| **C7** | Keterlambatan: tenggat hari ini = 0; kemarin = 1 hari; sudah kembali tidak berlabel `Terlambat` | **LULUS** (`keterlambatan_test.dart`) | **LULUS** (`peminjaman_page_test.dart`) | Terpusat di `DateHelper` untuk daftar & detail |
| **C8** | Polish transaksi: tanpa seed/debug produksi, responsif `320x568` & font `1.5x` tanpa overflow, dokumentasi lengkap | **LULUS** (`peminjaman_polish_test.dart`) | **LULUS** (5/5 suite `integration_test/peminjaman` lulus) | Audit grep `lib/` bersih dari seed/dummy/print debug |

---

## 5. Langkah Verifikasi Manual pada Perangkat Android

1. Pastikan emulator atau HP Android aktif lalu cek ID perangkat:
   ```bash
   flutter devices
   ```
2. Jalankan suite integration test modul peminjaman (database uji terisolasi, tidak menyentuh data produksi):
   ```bash
   flutter test integration_test/peminjaman -d ID_PERANGKAT
   ```
3. Jalankan aplikasi secara langsung untuk pemeriksaan visual:
   ```bash
   flutter run -d ID_PERANGKAT
   ```
   - Uji alur peminjaman baru, pencarian nama, perpindahan 4 chip filter, detail transaksi, batal & konfirmasi pengembalian.
   - Periksa tampilan di layar kecil atau ukuran font sistem diperbesar.
   - Tutup penuh aplikasi lalu buka kembali untuk memverifikasi persistensi data transaksi dan stok di SQLite.
