# Dokumentasi Modul Data Alat

- **Pemilik Modul**: Dodi
- **Branch**: `feat/alat`
- **Cakupan**: Pengelolaan data master alat laboratorium (`AlatDao`, `AlatPage`, `FormAlatPage`, pengujian otomatis, dan dokumentasi modul).

---

## 1. Struktur File Modul

| File | Peran |
|---|---|
| `lib/database/alat_dao.dart` | DAO operasi CRUD tabel `alat` (`getAllAlat`, `insertAlat`, `updateAlat`, `deleteAlat`, `isAlatDipakai`) memakai `DatabaseHelper.instance` dan parameterized query. |
| `lib/pages/alat/alat_page.dart` | Halaman Daftar Alat (`AlatPage`): daftar kartu alat, pencarian langsung nama/kode, loading/error/empty state, pull-to-refresh, navigasi tambah/ubah, dan hapus dengan konfirmasi. |
| `lib/pages/alat/form_alat_page.dart` | Halaman Form Alat (`FormAlatPage`): mode Tambah dan Ubah memakai `Form`, `TextFormField`, validator, dropdown kondisi, tombol simpan nonaktif selama proses, dan notifikasi error. |
| `test/alat/alat_page_test.dart` | Widget test untuk A2, A3, A4, A5, A6, dan A7 (layar kecil `320x568` & skala font `1.5x`). |
| `test/alat/form_alat_page_test.dart` | Widget test untuk validasi A4, mode edit & proteksi A5, dan responsivitas A7. |
| `integration_test/alat/alat_dao_test.dart` | Integration test SQLite Android (database uji terisolasi `test_a1_alat_dao.db`) untuk A1 serta proteksi DAO A5/A6. |
| `integration_test/alat/alat_page_test.dart` | Integration test SQLite Android (database uji terisolasi `test_a2_alat_page.db`) untuk alur UI A2–A6. |

---

## 2. Kontrak `AlatDao` & Aturan Bisnis

`AlatDao` memiliki constructor tanpa argumen (`const AlatDao()`) dan seluruh method mengembalikan `Future`:

- `getAllAlat({String? keyword}) -> Future<List<Alat>>`
  - Menampilkan seluruh alat terurut berdasarkan `nama` lalu `kode` (case-insensitive).
  - Bila `keyword` diisi, menyaring berdasarkan `LOWER(nama) LIKE ? OR LOWER(kode) LIKE ?`.
- `insertAlat(Alat alat) -> Future<int>`
  - Melakukan `trim()` pada semua teks dan mengubah `kode` menjadi huruf kapital (`UPPERCASE`).
  - Menolak field kosong (`kode`, `nama`, `kategori`), `stok < 0`, atau `kondisi` di luar `Baik`/`Rusak` dengan `StateError`.
  - Nilai `stok = 0` diizinkan.
  - Menolak `kode` duplikat dengan `StateError`.
- `updateAlat(Alat alat) -> Future<int>`
  - Kode milik alat sendiri tetap sah; kode milik alat lain (`id != alat.id`) ditolak dengan `StateError`.
  - Jika alat masih memiliki transaksi dengan `status = 'Dipinjam'`, perubahan `stok` atau `kondisi` ditolak dengan `StateError`, sedangkan perubahan metadata lain (`nama`, `kategori`, `kode` unik) tetap diizinkan.
  - Setelah transaksi selesai (`Dikembalikan`), `stok` dan `kondisi` dapat diubah kembali.
- `isAlatDipakai(int id) -> Future<bool>`
  - Mengembalikan `true` jika `alat_id` pernah tercatat pada tabel `peminjaman` (baik `Dipinjam` maupun `Dikembalikan`).
- `deleteAlat(int id) -> Future<int>`
  - Menolak penghapusan alat yang memiliki riwayat transaksi di `peminjaman` (`StateError` dan proteksi `ON DELETE RESTRICT` di SQLite).

---

## 3. Cara Penggunaan

1. **Melihat Daftar Alat (`AlatPage`)**
   - Buka tab **Alat** pada `NavigationBar`.
   - Setiap kartu menampilkan **Kode** (huruf kapital), badge **Kondisi** (`Baik` hijau / `Rusak` merah), badge **Stok Kosong** (abu-abu bila stok `0`), **Nama Alat**, **Kategori**, dan **Jumlah Stok**.
   - Tarik layar ke bawah (*pull-to-refresh*) atau tekan ikon muat ulang di kanan atas untuk menyegarkan data.
   - Bila terjadi kegagalan memuat data, tekan tombol **Coba Lagi**.
2. **Mencari Alat**
   - Ketik nama atau kode alat pada kolom **Cari nama atau kode alat...** untuk menyaring daftar secara langsung.
   - Tekan ikon **X** pada kolom pencarian atau tombol **Reset Pencarian** pada tampilan hasil kosong untuk mengembalikan seluruh daftar.
3. **Menambah Alat (`FormAlatPage`)**
   - Tekan tombol **Tambah Alat** (FAB atau tombol pada empty state).
   - Isi **Kode Alat**, **Nama Alat**, **Kategori**, **Jumlah Stok** (bilangan bulat `>= 0`), dan pilih **Kondisi** (`Baik`/`Rusak`).
   - Tekan **Simpan Alat**. Selama proses penyimpanan tombol dinonaktifkan agar tidak terjadi pengiriman ganda. Setelah berhasil, halaman kembali ke daftar dengan notifikasi sukses dan data otomatis ter-refresh.
4. **Mengubah Alat (`FormAlatPage` Mode Edit)**
   - Ketuk kartu alat atau ikon **Ubah Alat** (ikon pensil).
   - Perbarui data lalu tekan **Simpan Perubahan**.
   - Jika kode bentrok dengan alat lain atau `stok`/`kondisi` diubah saat alat masih berstatus `Dipinjam`, pesan penolakan ditampilkan melalui `SnackBar`.
5. **Menghapus Alat**
   - Ketuk ikon **Hapus Alat** (ikon tempat sampah) pada kartu alat.
   - Pilih **Batal** untuk membatalkan, atau **Hapus** untuk mengonfirmasi.
   - Alat tanpa riwayat transaksi akan terhapus dan daftar ter-refresh; alat yang sudah pernah dipakai dalam transaksi peminjaman akan ditolak disertai pesan alasan.

---

## 4. Hasil Pengujian Aktual (A1–A7)

### Perintah yang Dijalankan pada Tahap A7
| Perintah | Hasil Aktual | Status |
|---|---|---|
| `dart format lib/pages/alat/alat_page.dart lib/pages/alat/form_alat_page.dart test/alat/alat_page_test.dart test/alat/form_alat_page_test.dart` | `Formatted 4 files (0 changed) in 0.06 seconds.` | **LULUS** |
| `flutter analyze` | `No issues found! (ran in 5.6s)` | **LULUS** |
| `flutter test` | `30/30 All tests passed!` (termasuk seluruh test fondasi dan A2–A7) | **LULUS** |
| `flutter test integration_test -d 8XFA4PE6WKEYKFHE` | Perangkat Android `8XFA4PE6WKEYKFHE` terputus saat perintah dijalankan (`No supported devices found`) | **BELUM DIUJI** |

### Ringkasan Matriks Pengujian Modul Alat
| ID | Skenario | Unit / Widget Test (`flutter test`) | Integration Test Android (`integration_test`) | Catatan Aktual |
|---|---|---|---|---|
| **A1** | DAO alat (kode unik, duplikat ditolak, stok negatif ditolak, proteksi pinjaman aktif & riwayat) | N/A (SQLite native) | **LULUS** (teruji di Android `24094RAD4G` / `8XFA4PE6WKEYKFHE` pada tahap A1 & A2; re-run tahap A7 belum diuji) | Database uji terisolasi `test_a1_alat_dao.db` |
| **A2** | Daftar alat (data tampil, loading, empty state, error + retry) | **LULUS** (`alat_page_test.dart`) | **LULUS** (teruji di Android `8XFA4PE6WKEYKFHE` pada tahap A2; re-run tahap A7 belum diuji) | Database uji terisolasi `test_a2_alat_page.db` |
| **A3** | Pencarian langsung nama/kode & pesan hasil kosong | **LULUS** (`alat_page_test.dart`) | **BELUM DIUJI** (perangkat Android terputus saat eksekusi) | Test tersedia di `integration_test/alat/alat_page_test.dart` |
| **A4** | Tambah alat (validator kosong/angka salah, stok `0` sah, tombol disabled, refresh) | **LULUS** (`form_alat_page_test.dart` & `alat_page_test.dart`) | **BELUM DIUJI** (perangkat Android terputus saat eksekusi) | Test tersedia di `integration_test/alat/alat_page_test.dart` |
| **A5** | Ubah alat (kode sendiri sah, kode lain ditolak, stok/kondisi saat pinjaman aktif ditolak) | **LULUS** (`form_alat_page_test.dart` & `alat_page_test.dart`) | **BELUM DIUJI** (perangkat Android terputus saat eksekusi) | Test tersedia di `integration_test/alat/alat_page_test.dart` |
| **A6** | Hapus alat (batal aman, konfirmasi hapus tanpa riwayat, riwayat ditolak dengan alasan) | **LULUS** (`alat_page_test.dart`) | **BELUM DIUJI** (perangkat Android terputus saat eksekusi) | Test tersedia di `integration_test/alat/alat_page_test.dart` |
| **A7** | Polish UI (loading/error/empty, layar kecil `320x568` & font `1.5x` tanpa overflow, dokumentasi) | **LULUS** (`alat_page_test.dart` & `form_alat_page_test.dart`) | **BELUM DIUJI** (uji visual langsung di perangkat Android dilakukan manual) | Dokumentasi tersedia pada file ini |

---

## 5. Langkah Verifikasi Manual pada Perangkat Android

1. Sambungkan HP Android (USB debugging aktif) atau jalankan emulator, lalu periksa ID perangkat:
   ```powershell
   flutter devices
   ```
2. Jalankan seluruh integration test SQLite (menggunakan database uji terisolasi, tidak menyentuh data produksi):
   ```powershell
   flutter test integration_test -d ID_PERANGKAT
   ```
3. Jalankan aplikasi secara langsung untuk verifikasi visual & persistensi:
   ```powershell
   flutter run -d ID_PERANGKAT
   ```
   - Uji seluruh alur A2–A6 pada tab **Alat** (tambah alat stok `0` dan stok `> 0`, cari nama/kode, ubah data, batal/konfirmasi hapus).
   - Tutup penuh aplikasi lalu buka ulang untuk memastikan data alat tetap persisten di SQLite.
   - Uji pada ukuran font sistem yang diperbesar untuk memastikan tidak ada teks terpotong atau overflow.
