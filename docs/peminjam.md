# Dokumentasi Modul Data Peminjam

- **Pemilik Modul**: Dewa
- **Branch**: `feat/peminjam`
- **Cakupan**: Pengelolaan data master peminjam laboratorium (`PeminjamDao`, `PeminjamPage`, `FormPeminjamPage`, pengujian otomatis, dan dokumentasi modul).

---

## 1. Struktur File Modul

| File | Peran |
|---|---|
| `lib/database/peminjam_dao.dart` | DAO operasi CRUD tabel `peminjam` (`getAllPeminjam`, `insertPeminjam`, `updatePeminjam`, `deletePeminjam`, `isNimTerpakai`, `isPeminjamPunyaRiwayat`) memakai `DatabaseHelper.instance` dan parameterized query. |
| `lib/pages/peminjam/peminjam_page.dart` | Halaman Daftar Peminjam (`PeminjamPage`): daftar kartu peminjam, pencarian langsung nama/NIM, loading/error/empty state, pull-to-refresh, navigasi tambah/ubah, dan hapus dengan konfirmasi serta proteksi riwayat. |
| `lib/pages/peminjam/form_peminjam_page.dart` | Halaman Form Peminjam (`FormPeminjamPage`): mode Tambah dan Ubah memakai `Form`, `TextFormField`, validator wajib dan angka (`String`) untuk NIM/No. HP, pengecekan NIM unik (`exceptId` pada mode edit), tombol simpan nonaktif selama proses, dan notifikasi error. |
| `test/peminjam/peminjam_dao_validation_test.dart` | Unit test validasi input `PeminjamDao` sebelum akses SQLite (field wajib kosong, NIM/No. HP non-angka, ID null pada update). |
| `test/peminjam/peminjam_page_test.dart` | Widget test untuk B2, B3, B4, B5, B6, dan B7 (layar kecil `320x568` & skala font `1.5x`). |
| `test/peminjam/form_peminjam_page_test.dart` | Widget test untuk validasi B4, mode edit & NIM sendiri B5, dan responsivitas B7. |
| `integration_test/peminjam/peminjam_dao_test.dart` | Integration test SQLite Android (database uji terisolasi `test_b1_peminjam_dao.db`) untuk B1 serta proteksi DAO B5/B6. |
| `integration_test/peminjam/peminjam_page_test.dart` | Integration test SQLite Android (database uji terisolasi `test_b2_peminjam_page.db`) untuk alur UI B2–B6. |

---

## 2. Kontrak `PeminjamDao` & Aturan Bisnis

`PeminjamDao` memiliki constructor tanpa argumen (`const PeminjamDao()`) dan seluruh method mengembalikan `Future`:

- `getAllPeminjam({String? keyword}) -> Future<List<Peminjam>>`
  - Menampilkan seluruh peminjam terurut berdasarkan `nama` lalu `nim` (case-insensitive).
  - Bila `keyword` diisi, menyaring berdasarkan `LOWER(nama) LIKE ? OR LOWER(nim) LIKE ?`.
- `insertPeminjam(Peminjam peminjam) -> Future<int>`
  - Melakukan `trim()` pada semua teks (`nim`, `nama`, `prodi`, `noHp`).
  - Menyimpan `nim` dan `no_hp` sebagai `String` (bukan `int`), sehingga angka berawalan nol (mis. `0023010101` / `081234567890`) tetap terjaga.
  - Menolak field wajib kosong serta `nim` atau `noHp` non-angka dengan `StateError`.
  - Menolak `nim` duplikat dengan `StateError` di dalam transaksi dan memetakan pelanggaran `UNIQUE` SQLite.
- `updatePeminjam(Peminjam peminjam) -> Future<int>`
  - Memastikan `id` tersedia dan data ditemukan.
  - NIM milik peminjam sendiri tetap sah (`exceptId: id`); NIM milik peminjam lain (`id != peminjam.id`) ditolak dengan `StateError`.
- `isNimTerpakai(String nim, {int? exceptId}) -> Future<bool>`
  - Mengecek apakah `nim` (setelah `trim()`) sudah terdaftar pada tabel `peminjam`, dengan pengecualian opsional `id != exceptId` untuk mode edit.
- `isPeminjamPunyaRiwayat(int id) -> Future<bool>`
  - Mengembalikan `true` jika `peminjam_id` pernah tercatat pada tabel `peminjaman` (baik `Dipinjam` maupun `Dikembalikan`).
- `deletePeminjam(int id) -> Future<int>`
  - Menolak penghapusan peminjam yang memiliki riwayat transaksi di `peminjaman` (`StateError` dan proteksi `ON DELETE RESTRICT` di SQLite).

---

## 3. Cara Penggunaan

1. **Melihat Daftar Peminjam (`PeminjamPage`)**
   - Buka tab **Peminjam** pada `NavigationBar`.
   - Setiap kartu menampilkan **NIM**, **Nama Lengkap**, **Program Studi**, dan **Nomor HP**, beserta tombol **Ubah Peminjam** dan **Hapus Peminjam**.
   - Tarik layar ke bawah (*pull-to-refresh*) atau tekan ikon muat ulang di kanan atas untuk menyegarkan data.
   - Bila terjadi kegagalan memuat data, tekan tombol **Coba Lagi**.
2. **Mencari Peminjam**
   - Ketik nama atau NIM peminjam pada kolom **Cari nama atau NIM peminjam...** untuk menyaring daftar secara langsung.
   - Tekan ikon **X** pada kolom pencarian atau tombol **Reset Pencarian** pada tampilan hasil kosong untuk mengembalikan seluruh daftar.
3. **Menambah Peminjam (`FormPeminjamPage`)**
   - Tekan tombol **Tambah Peminjam** (FAB atau tombol pada empty state).
   - Isi **NIM** (angka unik), **Nama Lengkap**, **Program Studi**, dan **Nomor HP** (hanya angka).
   - Tekan **Simpan Peminjam**. Selama proses penyimpanan tombol dinonaktifkan agar tidak terjadi pengiriman ganda. Setelah berhasil, halaman kembali ke daftar dengan notifikasi sukses dan data otomatis ter-refresh.
4. **Mengubah Peminjam (`FormPeminjamPage` Mode Edit)**
   - Ketuk kartu peminjam atau ikon **Ubah Peminjam** (ikon pensil).
   - Perbarui data lalu tekan **Simpan Perubahan**.
   - Mempertahankan NIM sendiri diperbolehkan; jika mengganti NIM menjadi NIM milik peminjam lain, pesan penolakan ditampilkan melalui `SnackBar`.
5. **Menghapus Peminjam**
   - Ketuk ikon **Hapus Peminjam** (ikon tempat sampah) pada kartu peminjam.
   - Pilih **Batal** untuk membatalkan, atau **Hapus** untuk mengonfirmasi.
   - Peminjam tanpa riwayat transaksi akan terhapus dan daftar ter-refresh; peminjam yang sudah pernah tercatat dalam transaksi peminjaman akan ditolak disertai pesan alasan.

---

## 4. Hasil Pengujian Aktual (B1–B7)

### Perintah yang Dijalankan pada Tahap B7
| Perintah | Hasil Aktual | Status |
|---|---|---|
| `flutter devices` | Hanya terdeteksi `Windows (desktop)` dan `Edge (web)`; tidak ada perangkat/emulator Android terhubung. | Info |
| `dart format lib/database/peminjam_dao.dart lib/pages/peminjam/peminjam_page.dart lib/pages/peminjam/form_peminjam_page.dart test/peminjam/peminjam_dao_validation_test.dart test/peminjam/peminjam_page_test.dart test/peminjam/form_peminjam_page_test.dart integration_test/peminjam/peminjam_dao_test.dart integration_test/peminjam/peminjam_page_test.dart` | `Formatted 8 files (3 changed) in 0.08 seconds.` | **LULUS** |
| `flutter analyze` | `No issues found! (ran in 5.1s)` | **LULUS** |
| `flutter test` | `53/53 All tests passed!` (termasuk seluruh test fondasi, modul alat, serta seluruh unit/widget test peminjam B1–B7) | **LULUS** |
| `flutter test integration_test/peminjam -d ID_PERANGKAT` | Belum dapat dijalankan karena tidak ada emulator/HP Android yang terhubung saat sesi pengujian. | **BELUM DIUJI** |

### Ringkasan Matriks Pengujian Modul Peminjam
| ID | Skenario | Unit / Widget Test (`flutter test`) | Integration Test Android (`integration_test`) | Catatan Aktual |
|---|---|---|---|---|
| **B1** | DAO peminjam (NIM unik, duplikat ditolak, NIM/HP tersimpan sebagai `String`, proteksi riwayat) | **LULUS** (`peminjam_dao_validation_test.dart` untuk validasi pra-SQLite) | **BELUM DIUJI** (perangkat Android belum terhubung) | Test tersedia di `integration_test/peminjam/peminjam_dao_test.dart` (`test_b1_peminjam_dao.db`) |
| **B2** | Daftar peminjam (data tampil, loading, empty state, error + retry, tombol tambah) | **LULUS** (`peminjam_page_test.dart`) | **BELUM DIUJI** (perangkat Android belum terhubung) | Test tersedia di `integration_test/peminjam/peminjam_page_test.dart` (`test_b2_peminjam_page.db`) |
| **B3** | Cari peminjam (nama/NIM cocok, hasil kosong jelas + reset) | **LULUS** (`peminjam_page_test.dart`) | **BELUM DIUJI** (perangkat Android belum terhubung) | Test tersedia di `integration_test/peminjam/peminjam_page_test.dart` |
| **B4** | Tambah peminjam (field kosong & NIM/HP non-angka ditolak, valid berhasil + refresh) | **LULUS** (`form_peminjam_page_test.dart` & `peminjam_page_test.dart`) | **BELUM DIUJI** (perangkat Android belum terhubung) | Test tersedia di `integration_test/peminjam/peminjam_page_test.dart` |
| **B5** | Ubah peminjam (NIM sendiri sah, NIM lain ditolak, daftar refresh) | **LULUS** (`form_peminjam_page_test.dart` & `peminjam_page_test.dart`) | **BELUM DIUJI** (perangkat Android belum terhubung) | Test tersedia di `integration_test/peminjam/peminjam_page_test.dart` |
| **B6** | Hapus peminjam (batal aman, tanpa riwayat terhapus, dengan riwayat ditolak) | **LULUS** (`peminjam_page_test.dart`) | **BELUM DIUJI** (perangkat Android belum terhubung) | Test tersedia di `integration_test/peminjam/peminjam_page_test.dart` |
| **B7** | Polish peminjam (loading/error/empty, layar kecil `320x568` & font `1.5x` tanpa overflow, dokumentasi) | **LULUS** (`peminjam_page_test.dart` & `form_peminjam_page_test.dart`) | **BELUM DIUJI** (uji visual langsung di perangkat Android dilakukan manual) | Dokumentasi tersedia pada file ini |

---

## 5. Langkah Verifikasi Manual pada Perangkat Android

1. Sambungkan HP Android (USB debugging aktif) atau jalankan emulator, lalu periksa ID perangkat:
   ```powershell
   flutter devices
   ```
2. Jalankan seluruh integration test modul Peminjam (menggunakan database uji terisolasi, tidak menyentuh data produksi):
   ```powershell
   flutter test integration_test/peminjam -d ID_PERANGKAT
   ```
3. Jalankan aplikasi secara langsung untuk verifikasi visual & persistensi:
   ```powershell
   flutter run -d ID_PERANGKAT
   ```
   - Uji seluruh alur B2–B6 pada tab **Peminjam** (tambah peminjam dengan NIM/No. HP berawalan nol, uji penolakan NIM duplikat, cari nama/NIM, ubah data dengan NIM sendiri & NIM orang lain, batal/konfirmasi hapus).
   - Tutup penuh aplikasi lalu buka ulang untuk memastikan data peminjam tetap persisten di SQLite.
   - Uji pada ukuran font sistem yang diperbesar untuk memastikan tidak ada teks terpotong atau overflow.
