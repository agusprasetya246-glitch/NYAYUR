# Nyayur

Nyayur adalah aplikasi Android yang mempertemukan petani sayur skala kecil dengan pembeli di sekitarnya. Petani menjual dengan harga sendiri serta mengelola produk, stok, dan pesanan. Pembeli mencari sayur dari petani terdekat, memesan dari satu atau beberapa petani, lalu mengambil sendiri di lokasi pengambilan dan membayar tunai. Tidak ada kurir maupun pembayaran online.

Aplikasi dibuat dengan Flutter, Provider untuk state, dan Supabase (Auth, Database dengan RLS, Storage) sebagai backend. Proyek ini adalah UAS Pemrograman Mobile dengan 16 screen fungsional yang dibagi ke empat modul.

## Fitur

**Petani**

- Mengatur satu lokasi pengambilan di peta, lewat GPS atau dipilih manual, beserta patokan dan jam operasional.
- Menambah, mengubah, menonaktifkan, dan mengarsipkan produk dengan 1–3 foto dari kamera atau galeri, harga, satuan, dan stok.
- Mengubah stok dengan cepat dari halaman detail produk.
- Menerima atau menolak pesanan, menandai siap diambil dan selesai, membatalkan dengan alasan, serta menghubungi pembeli lewat WhatsApp.

**Pembeli**

- Mencari sayur di katalog per kategori, diurutkan dari petani terdekat.
- Melihat peta petani terdekat dan profil toko petani.
- Mengisi keranjang dari beberapa petani. Checkout membuat satu pesanan per petani.
- Memantau status pesanan, membatalkan pesanan yang masih menunggu, dan menghubungi petani lewat WhatsApp.

**Semua pengguna**

- Daftar dan masuk dengan email dan password, Akun Saya, Edit Profil, Tentang Aplikasi, dan keluar.

## Tim

| Nama | NIM | Peran | Modul |
| --- | --- | --- | --- |
| Agus Prasetya | 2415051039 | Ketua | Modul 1 Akun & Profil + fondasi |
| I Wayan Agus Wredhi Putra | 2415051007 | Anggota | Modul 2 Produk Petani |
| Ni Putu Sapna Maharani | 2415051024 | Anggota | Modul 3 Katalog Pembeli |
| Putu Krisna Wiryatama | 2415051099 | Anggota | Modul 4 Pesanan |

## Dokumen

| Dokumen | Isi |
| --- | --- |
| [docs/PRD.md](docs/PRD.md) | Kebutuhan, user story, dan kriteria penerimaan |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Aturan bisnis, spesifikasi screen, desain, rancangan teknis, alur Git, pengujian, dan rilis |
| [docs/TASKS.md](docs/TASKS.md) | Daftar task, pemilik, dan urutan pengerjaan |
| [docs/test-plan.md](docs/test-plan.md) | Skenario uji manual di HP |
| [AGENTS.md](AGENTS.md) | Aturan kerja agen AI di repository ini |
| [docs/ai-log/](docs/ai-log/) | Catatan pemakaian AI per anggota, satu berkas per NIM |

## Persiapan

Semua perintah di README ini dijalankan di **PowerShell** pada Windows. Simpan repository di folder yang path-nya **tidak mengandung tanda `$`**, karena `flutter test` gagal dimuat dari path seperti itu.

### 1. Perangkat dan Flutter

- **Flutter 3.50.x.** Tim memakai Flutter 3.50.3 (Dart 3.14.3), dan konfigurasi Gradle di `android/` sudah disesuaikan dengan versi ini ([T27](docs/TASKS.md#t27-penyesuaian-flutter-3503)). Versi ini menerima file `.env` pada `--dart-define-from-file`, sedangkan versi Flutter lama hanya menerima JSON. Periksa versi dengan perintah berikut.

  ```powershell
  flutter --version
  ```

- Android SDK yang terdeteksi oleh `flutter doctor`, serta HP Android dengan **USB debugging** aktif.
- Peta memakai ubin OpenStreetMap, jadi **tidak perlu API key peta**. HP cukup terhubung ke internet dan mengizinkan akses lokasi saat diminta.

### 2. Clone repository

Salin URL repository dari tombol **Code** di GitHub, lalu jalankan perintah berikut di folder induk tempat repository akan disimpan.

```powershell
git clone <URL repository>
cd NYAYUR
```

### 3. Supabase

1. Buat project baru di dashboard Supabase.
2. Di **Authentication → Sign In / Providers**, pastikan provider **Email** aktif dan opsi **Confirm email** dimatikan. Dengan begitu pengguna langsung masuk setelah mendaftar (AK-01).
3. Buka **SQL Editor**, lalu jalankan lima file migrasi di [supabase/migrations/](supabase/migrations/) secara berurutan. Setiap file ditempel ke query baru lalu dijalankan dengan **Run**:
   1. [20261213000001_enums_tables.sql](supabase/migrations/20261213000001_enums_tables.sql)
   2. [20261213000002_functions_triggers.sql](supabase/migrations/20261213000002_functions_triggers.sql)
   3. [20261213000003_rls_storage.sql](supabase/migrations/20261213000003_rls_storage.sql)
   4. [20261213000004_grants.sql](supabase/migrations/20261213000004_grants.sql)
   5. [20261213000005_seed_categories.sql](supabase/migrations/20261213000005_seed_categories.sql)

   Saat file 1 dijalankan, SQL Editor dapat memperingatkan bahwa tabel baru belum memakai RLS. Pilih **Run without RLS** hanya jika file 2 sampai 5 langsung dijalankan sesudahnya. RLS baru aktif di file 3, jadi sampai file itu dijalankan, tabel di skema `public` belum terlindungi.
4. Setelah file 5, periksa bahwa RLS aktif di semua tabel dengan menjalankan query berikut di SQL Editor.

   ```sql
   select tablename, rowsecurity from pg_tables where schemaname = 'public';
   ```

   Hasilnya 6 baris: `profiles`, `pickup_locations`, `categories`, `products`, `orders`, dan `order_items`. Kolom `rowsecurity` harus bernilai `true` di semua baris. Jika ada yang `false`, jangan lanjut dulu. Periksa apakah file 3 sudah berjalan tanpa error, lalu laporkan ke ketua.
5. Migrasi sudah membuat 7 kategori serta bucket Storage `product-photos` dan `avatars` beserta kebijakannya, jadi bucket tidak perlu dibuat manual. Periksa di menu **Storage** bahwa kedua bucket sudah ada.

### 4. File env

File env disimpan di luar repository, satu tingkat di atas folder `NYAYUR`, dengan nama `nyayur.env` ([ARCHITECTURE 4.7](docs/ARCHITECTURE.md#47-konfigurasi-dan-data)).

1. Salin [env.example](env.example) dari dalam folder repository dengan perintah berikut.

   ```powershell
   Copy-Item env.example ..\nyayur.env
   ```

2. Buka `..\nyayur.env`, lalu isi kedua kunci dengan **Project URL** dan **anon key** project Supabase Anda. Keduanya ada di dashboard Supabase, lewat tombol **Connect** atau menu **Project Settings**.

   ```text
   SUPABASE_URL=<Project URL>
   SUPABASE_ANON_KEY=<anon key>
   ```

   Jangan pernah memakai service_role key. Jangan mengisi nilai di `env.example`, dan jangan menyalin isi `nyayur.env` ke repository, chat, Pull Request, maupun ai-log.

## Menjalankan Aplikasi

Sambungkan HP Android, lalu jalankan perintah berikut dari folder repository.

```powershell
flutter pub get
```

```powershell
flutter devices
```

```powershell
flutter run --dart-define-from-file=..\nyayur.env
```

Aplikasi terbuka di layar Masuk. Jika dijalankan tanpa `--dart-define-from-file`, aplikasi menampilkan pesan bahwa env belum diisi.

## Akun Uji

| Akun | Peran | Dipakai untuk |
| --- | --- | --- |
| P1, P2 | Petani | Data contoh dari `seed_dev.sql`, uji RLS, dan skenario test-plan |
| B1, B2 | Pembeli | Katalog, keranjang, pesanan, uji RLS, dan skenario test-plan |

Email dan password akun uji tidak ditulis di repository. Simpan sendiri di luar repository, misalnya di pengelola password.

### Membuat akun lewat layar Daftar

1. Jalankan aplikasi seperti di [Menjalankan Aplikasi](#menjalankan-aplikasi). Di layar **Masuk**, ketuk **Belum punya akun? Daftar**.
2. Pilih peran **Pembeli** untuk B1 dan B2, atau **Petani** untuk P1 dan P2.
3. Isi nama (3–50 karakter), nomor HP (diawali 08, 10–13 digit), email, password (minimal 8 karakter), dan konfirmasi password, lalu ketuk **Daftar**.
4. Akun langsung masuk. Pembeli diarahkan ke Beranda, sedangkan petani diarahkan ke **Lokasi Pengambilan**. Lokasi P1 dan P2 tidak perlu diisi manual, karena diisi oleh `seed_dev.sql` di langkah berikutnya.
5. Untuk mendaftarkan akun berikutnya, buka tab **Akun**, ketuk **Keluar**, lalu ulangi dari langkah 1.

### Data contoh petani (`seed_dev.sql`)

[supabase/seed_dev.sql](supabase/seed_dev.sql) mengisi profil, lokasi pengambilan, dan 8 produk contoh untuk P1 dan P2. Satu produk berstok 0 dan satu produk nonaktif. Langkah lengkapnya ada di [ARCHITECTURE 4.7](docs/ARCHITECTURE.md#47-konfigurasi-dan-data).

1. Pastikan P1 dan P2 sudah terdaftar sebagai **Petani**. Seed berhenti dengan pesan error jika email tidak ditemukan atau akun terdaftar sebagai pembeli, dan tidak ada data yang berubah.
2. Di **Storage → product-photos**, buat folder `seed`, lalu unggah foto contoh dengan nama file yang tercantum di bagian atas `seed_dev.sql`.
3. Di **SQL Editor**, tempel seluruh isi `seed_dev.sql` ke query baru. Ganti nilai contoh di bagian atasnya (email, nama, nomor HP, dan koordinat P1 serta P2) **di SQL Editor**, bukan di file repository, agar file tetap berisi contoh.
4. Jalankan dengan **Run**. Nama dan nomor HP P1 dan P2 diganti dengan nilai di seed. Seed boleh dijalankan ulang kapan saja untuk mengembalikan data contoh ke kondisi awal.
5. Tutup lalu buka ulang aplikasi. P1 dan P2 kini masuk ke **Produk Saya**, dan produk contoh tampil di Beranda akun pembeli.

### Lupa password

**Jangan hapus akun uji.** Profil, lokasi pengambilan, produk, dan pesanan akun tersebut ikut terhapus, dan UUID akun baru berbeda sehingga isian uji RLS harus diganti. Ganti passwordnya lewat SQL Editor:

1. Salin UUID akun dari **Authentication → Users**.
2. Di **SQL Editor**, buat query baru berisi perintah berikut. Ganti `<password-baru>` dengan password minimal 8 karakter dan `<uuid-akun>` dengan UUID tadi.

   ```sql
   update auth.users
   set encrypted_password = extensions.crypt('<password-baru>', extensions.gen_salt('bf', 10))
   where id = '<uuid-akun>';
   ```

3. Jalankan dengan **Run**, lalu masuk ke aplikasi dengan password baru.

> **Peringatan:** setelah dijalankan, hapus query tersebut dari SQL Editor, termasuk tab query dan snippet yang tersimpan, karena password baru tertulis apa adanya di sana. Jangan menyalin query yang sudah berisi password ke repository, chat, Pull Request, maupun ai-log.

## Pengujian

Ringkasan strategi pengujian ada di [ARCHITECTURE bagian 7](docs/ARCHITECTURE.md#7-strategi-pengujian).

### Analisis statis, unit test, dan widget test

```powershell
flutter analyze
```

```powershell
flutter test
```

`flutter analyze` harus menampilkan `No issues found!` dan semua test harus lulus. Test memakai fake repository, sehingga tidak membutuhkan Supabase maupun internet.

### Uji RLS dan fungsi pesanan

[supabase/tests/rls_test.sql](supabase/tests/rls_test.sql) menguji hak akses antarakun serta fungsi `place_orders` dan `update_order_status` langsung di database.

1. Pastikan migrasi sudah dijalankan, P1 dan P2 terdaftar sebagai petani, B1 dan B2 terdaftar sebagai pembeli, dan `seed_dev.sql` sudah dijalankan.
2. Salin UUID keempat akun dari **Authentication → Users**.
3. Di **SQL Editor**, tempel seluruh isi `rls_test.sql` ke query baru. Ganti keempat nilai `GANTI-DENGAN-UUID-...` di bagian atasnya **di SQL Editor**, bukan di file repository.
4. Jalankan dengan **Run**. SQL Editor memperingatkan bahwa tabel baru tidak memakai RLS. Ini adalah tabel sementara `hasil_uji` untuk mencatat hasil, jadi pilih **Run without RLS**.
5. Hasilnya berupa tabel 15 baris dengan kolom `no`, `hasil`, `kasus`, dan `keterangan`. Semua baris harus `LULUS`. Jika ada yang `GAGAL`, kolom `keterangan` menjelaskan penyebabnya.

Seluruh isi file dibungkus `begin; ... rollback;`, jadi produk dan pesanan uji tidak tertinggal di database. Jika UUID belum diisi atau perannya tidak sesuai, file berhenti dengan pesan error tanpa mengubah data.

### Uji manual di HP

Skenario uji lengkap ada di [docs/test-plan.md](docs/test-plan.md) dan dijalankan dengan akun P1, P2, B1, dan B2. Tata letak diperiksa di layar 360×640 dp dalam potret dan lanskap, termasuk saat keyboard terbuka.

## Alur Kerja Task dan Git

Rincian lengkap ada di [ARCHITECTURE bagian 6](docs/ARCHITECTURE.md#6-kepemilikan-folder-dan-alur-git) dan [AGENTS.md](AGENTS.md).

1. Ambil satu task dari [docs/TASKS.md](docs/TASKS.md). Ubah hanya file yang disebut di **Boleh diubah**, sesuai [kepemilikan folder](docs/ARCHITECTURE.md#61-kepemilikan-folder).
2. Buat satu branch per task dari `main` terbaru. Nama branch berisi ID task huruf kecil dan ringkasan singkat.

   ```powershell
   git switch main
   git pull
   git switch -c t10-form-produk
   ```

3. Sebelum membuka Pull Request, pastikan:
   - `flutter analyze` dan `flutter test` bersih;
   - pencarian `Color(0x` di `lib/features/` tidak menemukan apa pun;
   - catatan ai-log sudah ditambahkan di `docs/ai-log/<NIM>.md`;
   - tidak ada file yang berubah di luar daftar task.

   ```powershell
   git grep -n "Color(0x" -- lib/features
   ```

4. Commit dan push dari akun GitHub masing-masing. Pesan commit diawali ID task, misalnya `T10: tambah validasi harga`.
5. Buka Pull Request ke `main` dengan judul berawalan ID task. Deskripsinya berisi story terkait, daftar file yang diubah, dan cara menguji di HP.
6. Ketua meninjau lalu me-merge dengan **Create a merge commit**, kemudian branch dihapus.
7. Jika terjadi konflik dengan `main`, jalankan `git pull origin main` di branch task, selesaikan konflik, lalu jalankan ulang `flutter analyze` dan `flutter test`.

## Unduh dan Pasang APK

Unduh `nyayur-v1.0.0.apk` dari halaman rilis [Nyayur v1.0.0](https://github.com/agusprasetya246-glitch/NYAYUR/releases/tag/v1.0.0). Tautan ini aktif setelah rilis v1.0.0 diterbitkan di [T26](docs/TASKS.md#t26-integrasi-uji-akhir-dan-rilis-v100), sesuai langkah rilis di [ARCHITECTURE bagian 8](docs/ARCHITECTURE.md#8-rilis).

Cara memasang di HP Android:

1. Buka halaman rilis di atas dari HP, lalu ketuk `nyayur-v1.0.0.apk` di bagian **Assets** untuk mengunduhnya.
2. Buka file tersebut. Jika diminta, izinkan aplikasi browser atau pengelola file untuk memasang aplikasi dari sumber ini (**Instal aplikasi tidak dikenal**).
3. Ketuk **Instal**, lalu buka **Nyayur** dan masuk atau daftar.

Jika pemasangan gagal karena bentrok dengan Nyayur yang sudah terpasang dari `flutter run` di komputer lain, hapus dulu aplikasi tersebut lalu pasang ulang.
