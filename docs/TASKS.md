# Daftar Task Nyayur

> Disusun dari [PRD](PRD.md), [ARCHITECTURE](ARCHITECTURE.md), dan [test-plan](test-plan.md), mengikuti aturan kerja di [AGENTS.md](../AGENTS.md). Kode story (US-xx-ACy) dijelaskan di [PRD bagian 5](PRD.md#5-user-story), kode aturan bisnis (AK, LK, PR, KR, PS) di [ARCHITECTURE bagian 1](ARCHITECTURE.md#1-aturan-bisnis).
>
> Dokumen ini tidak memuat tanggal atau jadwal. Urutan pengerjaan ditentukan oleh fase dan kolom **Bergantung pada**.

## Cara Memakai

- Satu task dikerjakan di satu branch dan satu Pull Request ke `main`, sesuai [alur Git](ARCHITECTURE.md#62-alur-git). Pesan commit dan judul Pull Request diawali ID task, misalnya `T13: tambah validasi harga`.
- **Bergantung pada:** task yang harus sudah di-merge ke `main` sebelum task ini dimulai. Tanda "uji HP: Txx" berarti pengerjaan boleh dimulai dengan fake repository, tetapi langkah uji di HP baru dapat dijalankan lengkap setelah Txx ada di `main`.
- **Boleh diubah:** batas file task tersebut. Pemilik task selalu boleh menambah catatan di berkas ai-log miliknya. Kebutuhan perubahan di luar daftar ini dilaporkan ke ketua, tidak dikerjakan sendiri.
- **Status:** `Belum mulai`, `Dikerjakan`, `Review PR`, atau `Selesai`. Kolom ini hanya diperbarui oleh ketua di `main`, agar branch task tidak saling berkonflik di file ini.
- Temuan atau bug di luar task ditulis di laporan agen dan deskripsi Pull Request. Ketua menambahkannya sebagai task baru (T27 dan seterusnya) untuk pemilik modul terkait.

### Akun uji

| Akun | Peran | Cara dibuat | Tersedia setelah |
| --- | --- | --- | --- |
| P1, P2 | Petani | Dibuat di dashboard Supabase, lalu `supabase/seed_dev.sql` mengisi profil, lokasi pengambilan, dan produk contoh ([ARCHITECTURE 4.7](ARCHITECTURE.md#47-konfigurasi-dan-data)) | T02 |
| B1, B2 | Pembeli | Mendaftar lewat S02 di aplikasi | T06 |
| Petani baru | Petani | Mendaftar lewat S02, belum mengisi lokasi pengambilan | T06 |

Password akun uji disimpan di luar repository dan tidak ditulis di dokumen, ai-log, maupun Pull Request. Saat menjalankan [test-plan](test-plan.md) di T26, keempat akun P1, P2, B1, dan B2 didaftarkan baru lewat aplikasi, karena skenario 1, 3, dan 4 dimulai dari pendaftaran.

### Definisi selesai

Setiap task dianggap selesai jika:

1. `flutter analyze` menampilkan `No issues found!`.
2. `flutter test` lulus semua.
3. Pencarian `Color(0x` di `lib/features/` tidak menemukan apa pun, dan tidak ada file yang berubah di luar daftar **Boleh diubah**.
4. Catatan ai-log ditambahkan di berkas pemilik task.
5. Pull Request ke `main` dibuka dengan judul berawalan ID task.
6. Langkah uji di HP dijalankan pemilik task sebelum mengisi "Verifikasi Mahasiswa" di ai-log ([ARCHITECTURE 7.5](ARCHITECTURE.md#75-uji-manual)).

Status menjadi `Selesai` setelah Pull Request di-merge oleh ketua.

## Ringkasan

| ID | Judul | Pemilik | Fase | Bergantung pada | Status |
| --- | --- | --- | --- | --- | --- |
| [T01](#t01-proyek-flutter-dan-konfigurasi) | Proyek Flutter dan konfigurasi | Agus Prasetya | 1 | – | Selesai |
| [T02](#t02-migrasi-database-dan-seed_dev) | Migrasi database dan seed_dev | Agus Prasetya | 1 | – | Selesai |
| [T03](#t03-tema-data-bersama-dan-utilitas) | Tema, data bersama, dan utilitas | Agus Prasetya | 1 | T01 | Selesai |
| [T04](#t04-komponen-bersama-dan-locationservice) | Komponen bersama dan LocationService | Agus Prasetya | 1 | T03 | selesai |
| [T05](#t05-router-shell-dan-placeholder) | Router, shell, dan placeholder | Agus Prasetya | 1 | T03 | selesai |
| [T06](#t06-autentikasi-s01-login-dan-s02-register) | Autentikasi, S01 Login, dan S02 Register | Agus Prasetya | 1 | T02, T04, T05 | selesai |
| [T07](#t07-s03-akun-saya-dan-keluar) | S03 Akun Saya dan keluar | Agus Prasetya | 2 | T06 | selesai |
| [T08](#t08-s04-edit-profil) | S04 Edit Profil | Agus Prasetya | 2 | T07 | selesai |
| [T09](#t09-uji-rls-dan-fungsi-pesanan) | Uji RLS dan fungsi pesanan | Agus Prasetya | 2 | T06 | selesai |
| [T10](#t10-komponen-mappreview) | Komponen MapPreview | I Wayan Agus Wredhi Putra | 2 | T04 | selesai |
| [T11](#t11-s08-lokasi-pengambilan) | S08 Lokasi Pengambilan | I Wayan Agus Wredhi Putra | 2 | T06 | selesai |
| [T12](#t12-s05-produk-saya) | S05 Produk Saya | I Wayan Agus Wredhi Putra | 2 | T06 | selesai |
| [T13](#t13-s06-form-tambahedit-produk) | S06 Form Tambah/Edit Produk | I Wayan Agus Wredhi Putra | 2 | T12 | selesai |
| [T14](#t14-s07-detail-produk-saya) | S07 Detail Produk Saya | I Wayan Agus Wredhi Putra | 2 | T13 | selesai |
| [T15](#t15-komponen-productcard) | Komponen ProductCard | Ni Putu Sapna Maharani | 2 | T04 | selesai |
| [T16](#t16-s09-beranda-katalog) | S09 Beranda Katalog | Ni Putu Sapna Maharani | 2 | T15 | selesai |
| [T17](#t17-s10-detail-produk) | S10 Detail Produk | Ni Putu Sapna Maharani | 2 | T16, T20 | selesai |
| [T18](#t18-s11-profil-toko-petani) | S11 Profil Toko Petani | Ni Putu Sapna Maharani | 2 | T17, T10 | selesai |
| [T19](#t19-s12-peta-petani-terdekat) | S12 Peta Petani Terdekat | Ni Putu Sapna Maharani | 2 | T18 | Selesai |
| [T20](#t20-cartrepository-cartprovider-dan-s13-keranjang) | CartRepository, CartProvider, dan S13 Keranjang | Putu Krisna Wiryatama | 2 | T06 (uji HP: T07, T17) | selesai |
| [T21](#t21-s14-checkout) | S14 Checkout | Putu Krisna Wiryatama | 2 | T20 (uji HP: T17) | selesai |
| [T22](#t22-s15-daftar-pesanan) | S15 Daftar Pesanan | Putu Krisna Wiryatama | 2 | T21 | selesai |
| [T23](#t23-s16-detail-pesanan) | S16 Detail Pesanan | Putu Krisna Wiryatama | 2 | T22, T10 | selesai |
| [T24](#t24-splash-dan-tentang-aplikasi) | Splash dan Tentang Aplikasi | Agus Prasetya | 3 | T07 | selesai |
| [T25](#t25-readme) | README | Agus Prasetya | 3 | T06 | selesai |
| [T26](#t26-integrasi-uji-akhir-dan-rilis-v100) | Integrasi, uji akhir, dan rilis v1.0.0 | Agus Prasetya | 3 | T01–T25 | Dikerjakan |
| [T27](#t27-penyesuaian-flutter-3503) | Penyesuaian Flutter 3.50.3 | Agus Prasetya | 2 | T01 | selesai |
| [T28](#t28-perbaikan-beranda-katalog) | Perbaikan Beranda Katalog | Ni Putu Sapna Maharani | 3 | T16 | Selesai |
| [T29](#t29-pesan-gagal-koneksi-di-katalog) | Pesan gagal koneksi di Katalog | Ni Putu Sapna Maharani | 3 | T16, T18 | Dikerjakan |

## Urutan Pengerjaan

**Fase 1, fondasi (hanya Agus):** T01 → T02 → T03 → T04 → T05 → T06, berurutan. Setelah keenamnya di-merge ke `main`, semua anggota dapat menjalankan aplikasi dengan `..\nyayur.env`, masuk sebagai P1 atau P2, dan mendaftar sebagai pembeli.

**Fase 2, modul paralel:** dimulai setelah T01–T06 di-merge ke `main`, kecuali T10 dan T15 yang dapat dimulai setelah T04 di-merge karena hanya memakai komponen dari T04. Setiap anggota mengerjakan jalurnya sendiri.

| Anggota | Urutan task | Kaitan dengan anggota lain |
| --- | --- | --- |
| Agus Prasetya | T07 → T08, lalu T09 | – |
| I Wayan Agus Wredhi Putra | T10 → T11 → T12 → T13 → T14 | T10 ditunggu T18 dan T23, jadi dikerjakan paling awal |
| Ni Putu Sapna Maharani | T15 → T16 → T17 → T18 → T19 | T17 menunggu T20; T18 menunggu T10 |
| Putu Krisna Wiryatama | T20 → T21 → T22 → T23 | T20 ditunggu T17, jadi dikerjakan paling awal; T23 menunggu T10; uji HP T20 dan T21 membutuhkan T17 |

**Fase 3, sisa screen, integrasi, uji, dan rilis:** T24 dan T25 dikerjakan ketua setelah task Fase 2 miliknya selesai. T26 menjadi task penutup dan dimulai setelah semua task lain di-merge.

---

## Fase 1: Fondasi

Hanya dikerjakan oleh Agus Prasetya. Tujuannya agar aplikasi dapat dijalankan semua anggota dan setiap anggota dapat masuk dengan akun uji, sehingga Fase 2 tidak perlu mengubah `pubspec.yaml`, `lib/main.dart`, maupun `lib/core/` (kecuali dua file core yang disebut di T10 dan T15).

### T01 Proyek Flutter dan konfigurasi

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t01-proyek-flutter`
- **Bergantung pada:** –
- **Boleh diubah:** file hasil `flutter create` (`pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `.gitignore`, `.metadata`, `android/`, `lib/main.dart`, `test/`), `assets/fonts/`, `env.example`, `lib/core/config/`. `README.md` yang sudah ada tidak ditimpa; isinya dikerjakan di T25.
- **Story terkait:** – (fondasi semua story; [PRD bagian 8](PRD.md#8-kebutuhan-non-fungsional))
- **Aturan bisnis terkait:** – (konfigurasi di [ARCHITECTURE 4.2](ARCHITECTURE.md#42-paket-yang-direncanakan), [4.7](ARCHITECTURE.md#47-konfigurasi-dan-data), dan [8](ARCHITECTURE.md#8-rilis))
- **Yang dikerjakan:**
  - Membuat proyek dengan `flutter create --org id.ac.undiksha --project-name nyayur --platforms android .` sesuai [ARCHITECTURE 8](ARCHITECTURE.md#8-rilis): applicationId dan namespace `id.ac.undiksha.nyayur`, label aplikasi "Nyayur", `version: 1.0.0+1`.
  - Menambahkan **sekaligus** semua paket di [4.2](ARCHITECTURE.md#42-paket-yang-direncanakan): `provider`, `supabase_flutter`, `go_router`, `flutter_map`, `latlong2`, `geolocator`, `image_picker`, `shared_preferences`, `url_launcher`, `intl`. Setelah task ini, anggota lain tidak mengubah `pubspec.yaml`.
  - Font Plus Jakarta Sans Regular dan SemiBold beserta lisensi OFL di `assets/fonts/`, didaftarkan di `pubspec.yaml` ([3.3](ARCHITECTURE.md#33-font)). File font diunduh sendiri oleh ketua dari sumber resminya. Jika logo S01 dan Splash berupa gambar, file dan deklarasi asetnya dibuat di task ini juga.
  - Izin Android `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` (ditambahkan di T04), dan `CAMERA`, serta deklarasi `<queries>` untuk membuka tautan `https` ([4.7](ARCHITECTURE.md#47-konfigurasi-dan-data)).
  - `env.example` berisi nama kunci `SUPABASE_URL` dan `SUPABASE_ANON_KEY` tanpa nilai.
  - `lib/core/config/`: `Env` (membaca nilai dengan `String.fromEnvironment`), inisialisasi Supabase, dan konstanta versi aplikasi `1.0.0`. `lib/main.dart` menginisialisasi Supabase sebelum `runApp` dan menampilkan pesan yang jelas jika nilai env kosong.
  - Test bawaan `test/widget_test.dart` diganti test di `test/core/` yang tidak membutuhkan Supabase atau internet.
- **Langkah uji di HP:**
  1. Ketua menyalin `env.example` menjadi `..\nyayur.env` dan mengisi nilainya sendiri (bukan agen).
  2. Jalankan `flutter run --dart-define-from-file=..\nyayur.env` di HP Android: aplikasi terbuka dengan nama "Nyayur" tanpa error inisialisasi di log.
  3. Jalankan tanpa `--dart-define-from-file`: tampil pesan bahwa env belum diisi, aplikasi tidak crash.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T01: Proyek Flutter dan konfigurasi` dibuka; ditambah `git grep -nE "eyJ|sb_publishable_|sb_secret_" -- . ':!docs'` tidak menemukan apa pun.

### T02 Migrasi database dan seed_dev

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t02-migrasi-supabase`
- **Bergantung pada:** –
- **Boleh diubah:** `supabase/migrations/`, `supabase/seed_dev.sql`
- **Story terkait:** sisi database dari US-01-AC1 (profil dibuat trigger), US-03-AC2, US-05-AC2, US-10-AC1, US-10-AC2, US-11-AC2, US-12-AC1
- **Aturan bisnis terkait:** AK-01, AK-04, AK-05, LK-02, LK-04, LK-05, PR-03, PR-05, PR-06, PR-07, PR-08, KR-07, PS-01, PS-02, PS-03, PS-04, PS-05
- **Yang dikerjakan:**
  - File migrasi berurutan di `supabase/migrations/`: enum dan tabel ([4.3](ARCHITECTURE.md#43-model-data)); fungsi dan trigger `handle_new_user`, `prevent_role_change`, `get_catalog`, `get_farmer_map`, `place_orders`, `update_order_status` ([4.4](ARCHITECTURE.md#44-fungsi-dan-trigger-database)); RLS serta bucket `product-photos` dan `avatars` beserta kebijakannya ([4.5](ARCHITECTURE.md#45-row-level-security-dan-storage)); GRANT dan pencabutan hak `anon` serta `PUBLIC` ([4.6](ARCHITECTURE.md#46-hak-akses-grant)); seed 7 kategori (PR-03).
  - Fungsi `SECURITY DEFINER` memeriksa `auth.uid()` dan menetapkan `search_path`. Jarak dihitung dengan rumus Haversine tanpa PostGIS. Kode pesanan sesuai PS-03.
  - `supabase/seed_dev.sql` sesuai [4.7](ARCHITECTURE.md#47-konfigurasi-dan-data): satu blok `do $$ ... $$`, profil dan lokasi pengambilan dua petani uji, 6–8 produk dengan UUID tetap (satu berstok 0, satu nonaktif), tanpa password. Isian akun di bagian atas berupa contoh yang diganti sebelum dijalankan.
  - Semua SQL dijalankan oleh pengguna di SQL Editor, bukan oleh agen.
- **Langkah uji (dashboard Supabase):**
  1. Pastikan opsi **Confirm email** pada provider Email dimatikan (AK-01).
  2. Jalankan semua file migrasi secara berurutan di SQL Editor: tidak ada error.
  3. Ikuti langkah 2–5 menjalankan `seed_dev.sql` di [ARCHITECTURE 4.7](ARCHITECTURE.md#47-konfigurasi-dan-data) untuk P1 dan P2.
  4. Di Table Editor: `categories` berisi 7 baris berurutan, `pickup_locations` 2 baris, dan `products` 6–8 baris milik P1 dan P2.
  5. Jalankan `seed_dev.sql` sekali lagi: tidak ada baris ganda dan stok kembali ke nilai awal.
  6. Isi email yang tidak terdaftar di bagian atas seed lalu jalankan: seed berhenti dengan pesan error dan tidak ada data yang berubah.

  Uji hak akses dan fungsi pesanan secara lengkap dilakukan di T09.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T02: Migrasi database dan seed_dev` dibuka; ditambah tidak ada password, key, atau token di `supabase/`.

### T03 Tema, data bersama, dan utilitas

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t03-tema-utilitas`
- **Bergantung pada:** T01
- **Boleh diubah:** `lib/core/theme/`, `lib/core/data/`, `lib/core/utils/`, `lib/main.dart` (memasang tema dan locale `id_ID`), `test/core/`
- **Story terkait:** US-01-AC2 (validator), US-06-AC1 (format jarak); dasar validasi semua form
- **Aturan bisnis terkait:** LK-05, PR-01, PR-02, PR-03, PS-04 (label status), PS-05 (alasan "Lainnya"), PS-08 (catatan), PS-11, KR-06 (format waktu)
- **Yang dikerjakan:**
  - `theme/`: `AppColors` berisi semua warna [3.1](ARCHITECTURE.md#31-warna) dan [3.2](ARCHITECTURE.md#32-badge-status-pesanan); `AppTheme` (Material 3, `ColorScheme.fromSeed` lalu `copyWith`, latar krem, font `PlusJakartaSans`, sudut kartu dan tombol 12); `AppSpacing` (8, 16, 24, 32).
  - `data/`: enum `UserRole`, `ProductUnit`, dan `OrderStatus` beserta nilai database dan label Bahasa Indonesia; model `Category`; `CategoryRepository` (tabel `categories`, urut `sort_order`), sesuai [5.1](ARCHITECTURE.md#51-daftar-komponen).
  - `utils/`: validator untuk setiap aturan form yang tercantum di [7.2](ARCHITECTURE.md#72-unit-test); format Rupiah ("Rp12.000"); format jarak LK-05; rumus Haversine; format waktu "12 Des 2026, 08.15" dan bentuk singkat "12 Des, 08.15" untuk keterangan keranjang (KR-06); pembuat tautan `wa.me` dengan nomor 628… dan pesan awal (PS-11).
  - Unit test untuk seluruh isi `utils/` dan `data/` sesuai [7.2](ARCHITECTURE.md#72-unit-test): batas bawah, batas atas, dan tepat di luar batas.
- **Langkah uji di HP:**
  1. Jalankan aplikasi: layar awal memakai latar krem dan font Plus Jakarta Sans.
  2. Validator dan format diverifikasi lewat `flutter test`.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T03: Tema, data bersama, dan utilitas` dibuka; ditambah `Color(0x` hanya ditemukan di `lib/core/theme/app_colors.dart`.

### T04 Komponen bersama dan LocationService

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t04-komponen-bersama`
- **Bergantung pada:** T03
- **Boleh diubah:** `lib/core/services/`, `lib/core/widgets/`, `test/core/`
- **Story terkait:** dasar US-06-AC1, US-06-AC3, US-08-AC2 (lokasi dan jarak); kondisi memuat, kosong, dan gagal koneksi di semua screen
- **Aturan bisnis terkait:** LK-03, LK-05, LK-06, PS-04 (badge status); [3.6](ARCHITECTURE.md#36-komponen-bersama-format-dan-tata-letak)
- **Yang dikerjakan:**
  - `services/`: `LocationService` untuk memeriksa dan meminta izin lokasi, mengambil posisi saat ini tanpa menyimpannya (LK-03), membedakan izin ditolak dan GPS mati, serta membuka pengaturan lokasi atau aplikasi (LK-06). Provider menerimanya lewat konstruktor agar dapat diganti fake di test.
  - `widgets/`: `LoadingView`, `EmptyView` (pesan dan tombol aksi opsional), `ErrorView` ("Tidak ada koneksi internet" atau "Gagal memuat data", dengan tombol **Coba lagi**), `ConfirmDialog`, `PriceText`, `DistanceText` (format LK-05, tidak tampil jika jarak tidak ada), `StatusBadge` (warna [3.2](ARCHITECTURE.md#32-badge-status-pesanan)), dan `OsmTileLayer` (ubin OpenStreetMap, atribusi, `userAgentPackageName` `id.ac.undiksha.nyayur`).
  - `widgets/` juga berisi komponen skeleton ([3.6](ARCHITECTURE.md#36-komponen-bersama-format-dan-tata-letak)): `SkeletonBox` (kotak abu-abu dari `colorScheme` dengan animasi denyut pelan, tanpa paket tambahan), `SkeletonList`, `SkeletonGrid`, dan `SkeletonDetail`, yang dipakai saat memuat di S03, S05, S07, S09, S10, S11, S15, dan S16.
  - `ProductCard` dan `MapPreview` tidak dibuat di sini; keduanya dibuat di T15 dan T10.
  - Widget test untuk setiap komponen, termasuk keempat komponen skeleton, tanpa internet.
- **Langkah uji di HP:** belum ada screen yang memakai komponen ini. Pastikan aplikasi tetap terbuka tanpa error; komponen diverifikasi lewat widget test, lalu di HP pada T06 (`LoadingView`, `ErrorView`), T11 dan T16 (`LocationService`, `OsmTileLayer`), serta T22 (`StatusBadge`).
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T04: Komponen bersama dan LocationService` dibuka.

### T05 Router, shell, dan placeholder

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t05-router-shell`
- **Bergantung pada:** T03
- **Boleh diubah:** `lib/core/router/`, `lib/main.dart`, `test/core/`, serta file awal di `lib/features/account/`, `lib/features/farmer_products/`, `lib/features/catalog/`, dan `lib/features/orders/` (placeholder screen dan dua file titik sambung). Ini satu-satunya task yang membuat file di folder modul milik anggota lain.
- **Story terkait:** – (navigasi untuk semua story)
- **Aturan bisnis terkait:** – ([Navigasi](ARCHITECTURE.md#navigasi) dan [titik sambung modul](ARCHITECTURE.md#52-titik-sambung-modul))
- **Yang dikerjakan:**
  - `AppRoutes`: konstanta path S01–S16, Splash, dan Tentang Aplikasi.
  - `AppRouter` (go_router) dan shell bottom navigation per peran: pembeli Beranda · Peta · Keranjang · Pesanan · Akun; petani Produk Saya · Pesanan · Lokasi · Akun. Angka jumlah item di tab Keranjang disambungkan di T26.
  - Placeholder 16 screen S01–S16, ditambah Splash dan Tentang Aplikasi, di folder `screens/` setiap modul dengan nama kelas dan nama file final dari [5.1](ARCHITECTURE.md#51-daftar-komponen), misalnya `CatalogHomeScreen` di `lib/features/catalog/screens/catalog_home_screen.dart`. Pemilik modul mengganti isinya di task screen masing-masing.
  - Rute screen tab dipasang di shell. Rute screen non-tab didaftarkan pemilik modul di `<modul>_routes.dart` pada task yang pertama membutuhkannya.
  - File titik sambung dalam keadaan kosong untuk keempat modul: `account_providers.dart`, `account_routes.dart`, `farmer_products_providers.dart`, `farmer_products_routes.dart`, `catalog_providers.dart`, `catalog_routes.dart`, `orders_providers.dart`, dan `orders_routes.dart`. Semuanya digabung di `MultiProvider` (`lib/main.dart`, provider `account` paling awal) dan di `AppRouter`.
  - Widget test: shell pembeli menampilkan 5 tab dan shell petani 4 tab.
- **Langkah uji di HP:**
  1. Jalankan aplikasi: terbuka tanpa error di placeholder Login.
  2. Putar ke lanskap: tidak ada overflow.

  Shell per peran diuji di HP setelah T06.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T05: Router, shell, dan placeholder` dibuka.

### T06 Autentikasi, S01 Login, dan S02 Register

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t06-login-register`
- **Bergantung pada:** T02, T04, T05
- **Boleh diubah:** `lib/features/account/`, `test/features/account/`, `lib/core/router/` (pengalihan sesi dan peran), `lib/main.dart`
- **Story terkait:** US-01-AC1, US-01-AC2, US-01-AC3
- **Aturan bisnis terkait:** AK-01, AK-02, AK-03, AK-04, AK-07, LK-02; [Navigasi](ARCHITECTURE.md#navigasi)
- **Yang dikerjakan:**
  - `AuthRepository` (masuk, daftar dengan metadata peran, nama, dan nomor HP untuk trigger `handle_new_user`, keluar, sesi aktif); `ProfileRepository` bagian baca, yaitu profil sendiri beserta `pickup_locations(landmark)` ([5.3](ARCHITECTURE.md#53-ketergantungan-antarmodul)); model `Profile`.
  - `AuthProvider`: status sesi, profil, peran, status lokasi pengambilan, masuk, daftar, keluar, dan `refreshProfile()` yang dipakai S08 di T11. Didaftarkan di `account_providers.dart`.
  - `LoginScreen` ([S01](ARCHITECTURE.md#s01-login)) dan `RegisterScreen` ([S02](ARCHITECTURE.md#s02-register)) sesuai spesifikasi, termasuk pesan "Email atau password salah" dan "Email sudah terdaftar", tanpa tautan lupa password (AK-07). Rute S01 sudah terdaftar di T05; daftarkan S02 dan Splash di `account_routes.dart`.
  - Pengalihan di `AppRouter`: sesi belum diketahui → Splash (masih placeholder); belum masuk → S01; pembeli → S09; petani → S05, atau S08 jika lokasi pengambilan belum diisi; screen milik peran lain tidak dapat dibuka.
  - Hapus dua shortcut dari T05: percabangan `MultiProvider` untuk daftar provider kosong di `lib/main.dart` dan peran sementara pembeli di `NyayurApp` (`AppRouter.create(role: UserRole.buyer)`); peran untuk shell diambil dari `AuthProvider`.
  - Unit test `AuthProvider` dan widget test S01 dan S02 (validasi, memproses, gagal koneksi) dengan fake repository.
- **Langkah uji di HP:**
  1. Di S01, masuk sebagai P1 dengan password salah → "Email atau password salah".
  2. Masuk sebagai P1 dengan password benar → shell petani 4 tab, terbuka di tab Produk Saya.
  3. Hapus data aplikasi Nyayur dari pengaturan HP untuk berganti akun. Di S02 pilih Pembeli, isi nomor HP "0712345678" dan password 7 karakter → pesan di bawah field.
  4. Perbaiki isian lalu daftar sebagai B1 → langsung masuk ke S09 di shell pembeli 5 tab.
  5. Daftar ulang dengan email B1 → "Email sudah terdaftar". Daftarkan juga B2.
  6. Daftar sebagai petani baru → diarahkan ke S08.
  7. Matikan internet lalu tekan Masuk → pesan gagal koneksi. Putar S01 dan S02 ke lanskap dengan keyboard terbuka → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T06: Login dan Register` dibuka; ditambah akun B1 dan B2 sudah terdaftar untuk dipakai di Fase 2.

---

## Fase 2: Modul Paralel

Dimulai setelah T01–T06 di-merge ke `main`, kecuali T10 dan T15 yang dapat dimulai setelah T04. Setiap anggota mengerjakan screen modulnya ([ARCHITECTURE bagian 5](ARCHITECTURE.md#5-komponen-per-modul)) dan hanya mengubah folder modulnya, kecuali file core yang disebut eksplisit di T10 dan T15.

### T07 S03 Akun Saya dan keluar

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t07-akun-saya`
- **Bergantung pada:** T06
- **Boleh diubah:** `lib/features/account/`, `test/features/account/`
- **Story terkait:** US-02-AC2 (bagian keluar; keranjang kosong dibuktikan setelah T20)
- **Aturan bisnis terkait:** AK-02, AK-04, AK-06
- **Yang dikerjakan:**
  - `AccountScreen` ([S03](ARCHITECTURE.md#s03-akun-saya)): foto profil atau inisial, nama, label peran, email, nomor HP, dan patokan lokasi pengambilan untuk petani; menu Edit Profil, Tentang Aplikasi, dan Keluar.
  - `ProfileProvider` memuat profil lewat `ProfileRepository`, dengan kondisi memuat (`SkeletonDetail`) dan gagal koneksi.
  - Keluar: `ConfirmDialog`, lalu `AuthProvider` mengakhiri sesi dan membuka S01. Cache keranjang dihapus oleh `CartProvider` yang mendengarkan `AuthProvider` (T20), tidak dipanggil dari S03 ([5.3](ARCHITECTURE.md#53-ketergantungan-antarmodul)).
  - Rute S04 dan Tentang Aplikasi (masih placeholder) didaftarkan di `account_routes.dart`.
  - Widget test: memuat, gagal koneksi dengan Coba lagi, tampilan petani dan pembeli, dialog keluar.
- **Langkah uji di HP:**
  1. P1 membuka tab Akun: nama, label Petani, email, nomor HP, dan patokan lokasi dari seed tampil.
  2. B1 membuka tab Akun: patokan lokasi tidak tampil.
  3. Tekan Keluar → dialog; Batal tetap di S03; Keluar → S01, lalu masuk dengan akun lain berhasil.
  4. Matikan internet lalu buka tab Akun → pesan gagal koneksi dan Coba lagi. Putar ke lanskap → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T07: Akun Saya dan keluar` dibuka.

### T08 S04 Edit Profil

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t08-edit-profil`
- **Bergantung pada:** T07
- **Boleh diubah:** `lib/features/account/`, `test/features/account/`
- **Story terkait:** US-02-AC1
- **Aturan bisnis terkait:** AK-02, AK-03, AK-04, AK-05
- **Yang dikerjakan:**
  - `EditProfileScreen` ([S04](ARCHITECTURE.md#s04-edit-profil)): foto profil (khusus petani, dari kamera atau galeri), nama, nomor HP, deskripsi toko (khusus petani); email dan peran hanya ditampilkan; Simpan lalu kembali ke S03 dengan pesan "Profil disimpan".
  - `ProfileRepository`: mengubah kolom yang diizinkan di [4.6](ARCHITECTURE.md#46-hak-akses-grant) dan mengunggah foto ke bucket `avatars` dengan path `<user_id>/<nama-file>.jpg` setelah dikompres (PRD bagian 8). Setelah simpan, `AuthProvider.refreshProfile()` dipanggil.
  - Validasi, dialog "Buang perubahan?", isian tidak hilang saat gagal; izin kamera ditolak → pilihan galeri.
  - Widget test validasi serta kondisi menyimpan dan gagal.
- **Langkah uji di HP:**
  1. P1 mengubah nama dan nomor HP, mengambil foto dari kamera, lalu Simpan → "Profil disimpan" dan S03 menampilkan data baru.
  2. Nomor HP "0812345" atau deskripsi lebih dari 300 karakter → pesan di bawah field.
  3. Ubah nama lalu tekan kembali → "Buang perubahan?".
  4. B1 membuka S04: field foto dan deskripsi toko tidak tampil.
  5. Matikan internet lalu Simpan → pesan gagal dan isian tetap. Lanskap dengan keyboard terbuka → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T08: Edit Profil` dibuka.

### T09 Uji RLS dan fungsi pesanan

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t09-rls-test`
- **Bergantung pada:** T06 (akun P1, P2, B1, dan B2 sudah ada)
- **Boleh diubah:** `supabase/tests/rls_test.sql`; `supabase/migrations/` hanya untuk menambah file migrasi perbaikan jika ada kasus GAGAL (file migrasi lama tidak diubah)
- **Story terkait:** sisi database dari US-10-AC1, US-10-AC2, US-11-AC2, US-12-AC1; kriteria keberhasilan PRD "pengguna tidak dapat membaca atau mengubah data pihak lain"
- **Aturan bisnis terkait:** AK-04, AK-05, PR-05, PR-07, PS-01, PS-02, PS-04, PS-05
- **Yang dikerjakan:** `supabase/tests/rls_test.sql` sesuai [ARCHITECTURE 7.4](ARCHITECTURE.md#7-strategi-pengujian): UUID P1, P2, B1, dan B2 di bagian atas (tanpa password), dibungkus `begin; ... rollback;`, setiap kasus dalam blok `do $$ ... $$` yang mencetak `LULUS` atau `GAGAL`, dan mencakup semua kasus minimal di 7.4.
- **Langkah uji (SQL Editor):**
  1. Isi UUID keempat akun dari **Authentication → Users**.
  2. Jalankan seluruh file: semua kasus mencetak `LULUS`.
  3. Periksa Table Editor: tidak ada pesanan atau perubahan stok yang tertinggal.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T09: Uji RLS dan fungsi pesanan` dibuka; ditambah semua kasus `LULUS` dan isian UUID di repository berupa contoh.

### T10 Komponen MapPreview

- **Pemilik:** I Wayan Agus Wredhi Putra, NIM 2415051007 (ai-log: `docs/ai-log/2415051007.md`)
- **Branch:** `t10-map-preview`
- **Bergantung pada:** T04 (hanya memakai `OsmTileLayer`)
- **Boleh diubah:** file core `lib/core/widgets/map_preview.dart` dan `test/core/widgets/map_preview_test.dart`. File lain di `lib/core/` tidak diubah.
- **Story terkait:** mendukung US-07 (peta kecil di S11) serta US-11 dan US-12 (peta kecil di S16)
- **Aturan bisnis terkait:** LK-01; [3.6](ARCHITECTURE.md#36-komponen-bersama-format-dan-tata-letak)
- **Yang dikerjakan:**
  - `MapPreview` ([5.1](ARCHITECTURE.md#51-daftar-komponen)): peta kecil dengan satu pin di koordinat lokasi pengambilan, memakai `OsmTileLayer` beserta atribusinya. Dipakai S11 (T18) dan S16 (T23), jadi dikerjakan paling awal di jalur Wayan.
  - Widget test: pin dan atribusi tampil, tanpa memuat ubin dari internet.
- **Langkah uji di HP:** belum ada screen yang memakainya; komponen diverifikasi lewat widget test, lalu di HP pada T18 dan T23.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T10: Komponen MapPreview` dibuka; ditambah tidak ada file lain di `lib/core/` yang berubah.

### T11 S08 Lokasi Pengambilan

- **Pemilik:** I Wayan Agus Wredhi Putra, NIM 2415051007 (ai-log: `docs/ai-log/2415051007.md`)
- **Branch:** `t11-lokasi-pengambilan`
- **Bergantung pada:** T06
- **Boleh diubah:** `lib/features/farmer_products/`, `test/features/farmer_products/`
- **Story terkait:** US-03-AC1, US-03-AC2 (pengalihan ke S08 berhenti setelah lokasi diisi)
- **Aturan bisnis terkait:** LK-01, LK-02, LK-06, LK-07, AK-02
- **Yang dikerjakan:**
  - `PickupLocationScreen` ([S08](ARCHITECTURE.md#s08-lokasi-pengambilan)): peta dengan `OsmTileLayer`, pin yang dapat diketuk atau digeser, tombol Lokasi saya, field patokan dan jam operasional, tombol Simpan. Posisi awal: lokasi tersimpan, lalu posisi GPS, lalu tampilan seluruh Indonesia.
  - `PickupLocationRepository` (membaca dan menyimpan `pickup_locations` milik sendiri), model `PickupLocation`, dan `PickupLocationProvider` yang menerima repository dan `LocationService` lewat konstruktor; didaftarkan di `farmer_products_providers.dart`.
  - Setelah simpan, panggil `AuthProvider.refreshProfile()` ([5.3](ARCHITECTURE.md#53-ketergantungan-antarmodul)).
  - Kondisi memuat, "Peta gagal dimuat" dengan Coba lagi, dan gagal simpan; validasi; dialog "Buang perubahan?".
  - S08 adalah tab, dan `ShellRoute` membangun ulang screen tab setiap kali dibuka ([5.2](ARCHITECTURE.md#52-titik-sambung-modul)). Karena itu isian patokan, jam operasional, dan posisi pin yang belum disimpan disimpan sebagai draf di `PickupLocationProvider` agar tidak hilang saat petani pindah tab.
  - Unit test provider serta widget test kondisi dan validasi dengan fake.
- **Langkah uji di HP:**
  1. Daftar sebagai petani baru → diarahkan ke S08, peta berpusat di posisi GPS.
  2. Ketuk peta → pin pindah; geser peta lalu tekan Lokasi saya → pin kembali ke posisi GPS.
  3. Simpan dengan patokan 3 karakter → pesan di bawah field; isi patokan dan jam operasional dengan benar → tersimpan.
  4. Tutup aplikasi lalu buka lagi → langsung ke S05, tidak dialihkan ke S08.
  5. Daftarkan petani baru lain dan tolak izin lokasi → peta menampilkan seluruh Indonesia dan lokasi dipilih manual.
  6. Pilih izin "Perkiraan" di dialog Android, lalu tekan Lokasi saya → pin dapat digeser manual ke titik yang tepat sebelum Simpan.
  7. Lanskap dengan keyboard terbuka → tidak ada overflow.
  8. Isi form S08 tanpa menyimpan (patokan, jam operasional, dan posisi pin), pindah ke tab lain, lalu kembali → isian masih ada.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T11: Lokasi Pengambilan` dibuka.

### T12 S05 Produk Saya

- **Pemilik:** I Wayan Agus Wredhi Putra, NIM 2415051007 (ai-log: `docs/ai-log/2415051007.md`)
- **Branch:** `t12-produk-saya`
- **Bergantung pada:** T06
- **Boleh diubah:** `lib/features/farmer_products/`, `test/features/farmer_products/`
- **Story terkait:** US-03-AC2 (banner), US-04-AC2 (produk tampil di S05), US-05-AC2 (produk diarsipkan tidak tampil)
- **Aturan bisnis terkait:** LK-02, PR-05, PR-06
- **Yang dikerjakan:**
  - `MyProductsScreen` ([S05](ARCHITECTURE.md#s05-produk-saya)): banner lokasi belum diisi dengan tombol ke S08, chip Semua/Aktif/Nonaktif/Habis, daftar kartu (foto utama, nama, `PriceText`, stok, badge status produk), FAB ke S06, ketuk kartu ke S07, tarik untuk memuat ulang, 20 produk sekali muat (PRD bagian 8).
  - `FarmerProductRepository` (produk milik sendiri yang tidak diarsipkan, beserta URL foto dari bucket `product-photos`), model `FarmerProduct`, dan `MyProductsProvider`.
  - Rute S06 dan S07 (masih placeholder) didaftarkan di `farmer_products_routes.dart`.
  - Kartu boleh memakai `ProductCard` (T15) jika sudah ada di `main`; S05 tidak menunggu T15.
  - Widget test kondisi memuat (`SkeletonList`), kosong, gagal koneksi, dan filter chip.
- **Langkah uji di HP:**
  1. P1 membuka tab Produk Saya: produk seed tampil, termasuk yang berstok 0 dan yang nonaktif.
  2. Chip Aktif, Nonaktif, dan Habis menyaring daftar; tarik layar memuat ulang.
  3. Petani baru tanpa lokasi: banner tampil dan tombolnya membuka S08; daftar kosong menampilkan "Belum ada produk. Tambahkan produk pertamamu."
  4. Matikan internet → pesan gagal koneksi dan Coba lagi. Lanskap → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T12: Produk Saya` dibuka.

### T13 S06 Form Tambah/Edit Produk

- **Pemilik:** I Wayan Agus Wredhi Putra, NIM 2415051007 (ai-log: `docs/ai-log/2415051007.md`)
- **Branch:** `t13-form-produk`
- **Bergantung pada:** T12
- **Boleh diubah:** `lib/features/farmer_products/`, `test/features/farmer_products/`
- **Story terkait:** US-04-AC1, US-04-AC2
- **Aturan bisnis terkait:** PR-01, PR-02, PR-03, PR-04, PR-05, PR-06
- **Yang dikerjakan:**
  - `ProductFormScreen` ([S06](ARCHITECTURE.md#s06-form-tambahedit-produk)) untuk mode tambah dan edit, dengan `ProductFormProvider`; kategori dari `CategoryRepository` di core.
  - 1–3 foto dari kamera atau galeri lewat `image_picker`, dikompres dengan lebar maksimal 1080 px dan kualitas 80% (PR-04), foto pertama menjadi foto utama; izin kamera ditolak → pesan dan pilihan galeri.
  - `FarmerProductRepository`: menambah dan mengubah produk, mengunggah foto ke `product-photos` dengan path `<farmer_id>/<product_id>/<nama-file>.jpg`, dan menghapus foto yang dibuang dari Storage.
  - ID produk baru sudah dibutuhkan sebelum foto diunggah (path di [4.5](ARCHITECTURE.md#45-row-level-security-dan-storage)). ID produk baru dibuat di aplikasi dengan paket `uuid`.
  - Validasi sesuai spesifikasi, indikator progres saat menyimpan, isian tidak hilang saat gagal, dialog "Buang perubahan?".
  - Unit test provider serta widget test validasi, menyimpan, dan gagal.
- **Langkah uji di HP:**
  1. P1 menekan FAB di S05, menambah produk dengan satu foto dari kamera dan satu dari galeri → produk tampil di S05.
  2. Simpan tanpa foto → ditolak; harga 50 atau stok 10000 → pesan di bawah field.
  3. B1 membuka S09 → produk baru tampil (setelah T16 ada di `main`; sebelumnya periksa di Table Editor).
  4. Edit produk, hapus satu foto, lalu Simpan → file foto itu hilang dari bucket `product-photos`.
  5. Tolak izin kamera → pesan tampil dan galeri tetap bisa dipakai. Lanskap dengan keyboard terbuka → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T13: Form produk` dibuka.

### T14 S07 Detail Produk Saya

- **Pemilik:** I Wayan Agus Wredhi Putra, NIM 2415051007 (ai-log: `docs/ai-log/2415051007.md`)
- **Branch:** `t14-detail-produk-saya`
- **Bergantung pada:** T13
- **Boleh diubah:** `lib/features/farmer_products/`, `test/features/farmer_products/`
- **Story terkait:** US-05-AC1, US-05-AC2
- **Aturan bisnis terkait:** PR-05, PR-06, PR-07, PR-08
- **Yang dikerjakan:**
  - `MyProductDetailScreen` ([S07](ARCHITECTURE.md#s07-detail-produk-saya)): galeri foto, data produk, badge status, pengubah stok cepat (−, +, isian, Simpan stok), saklar Aktif, tombol Edit (ke S06) dan Arsipkan (dialog, lalu kembali ke S05). Produk yang sudah diarsipkan menampilkan pesan lalu kembali ke S05.
  - `FarmerProductRepository`: mengubah stok, mengubah status aktif, dan mengarsipkan lewat `archived_at`, tanpa hapus permanen (PR-05). Screen memakai provider modul yang ada di [5.1](ARCHITECTURE.md#51-daftar-komponen) (misalnya `MyProductsProvider`), karena tidak ada provider khusus S07.
  - Widget test kondisi memuat (`SkeletonDetail`) dan gagal koneksi, validasi stok, serta dialog arsip.
- **Langkah uji di HP:**
  1. P1 membuka produk dari S05, menaikkan stok dengan + lalu Simpan stok → stok baru tampil di S05, dan di S10 akun B1 setelah T17 ada di `main`.
  2. Isi stok 10000 → pesan di bawah field.
  3. Matikan saklar Aktif → produk hilang dari S09 akun B1.
  4. Arsipkan → dialog, kembali ke S05, produk hilang dari S05 dan S09. Pesanan lama yang memuat produk itu tetap utuh (periksa `order_items` di Table Editor, atau S16 setelah T23).
  5. Lanskap → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T14: Detail Produk Saya` dibuka.

### T15 Komponen ProductCard

- **Pemilik:** Ni Putu Sapna Maharani, NIM 2415051024 (ai-log: `docs/ai-log/2415051024.md`)
- **Branch:** `t15-product-card`
- **Bergantung pada:** T04 (hanya memakai `PriceText` dan `DistanceText`)
- **Boleh diubah:** file core `lib/core/widgets/product_card.dart` dan `test/core/widgets/product_card_test.dart`. File lain di `lib/core/` tidak diubah.
- **Story terkait:** US-06-AC1 (label jarak di kartu), US-07-AC1 (label "Habis")
- **Aturan bisnis terkait:** LK-05, PR-02, PR-06; [3.6](ARCHITECTURE.md#36-komponen-bersama-format-dan-tata-letak)
- **Yang dikerjakan:**
  - `ProductCard` ([5.1](ARCHITECTURE.md#51-daftar-komponen)) untuk grid S09 dan S11: foto utama, nama dipotong dengan elipsis, harga per satuan (`PriceText`), nama petani (opsional), label jarak (`DistanceText`, tidak tampil jika jarak tidak ada), label "Habis" saat stok 0, dan aksi ketuk. Kartu menyesuaikan grid 2 kolom di potret dan 3–4 kolom di lanskap.
  - Widget test: isi kartu, kartu tanpa jarak, label Habis, dan aksi ketuk, tanpa memuat gambar dari internet.
- **Langkah uji di HP:** belum ada screen yang memakainya; komponen diverifikasi lewat widget test, lalu di HP pada S09 (T16) dan S11 (T18).
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T15: Komponen ProductCard` dibuka; ditambah tidak ada file lain di `lib/core/` yang berubah.

### T16 S09 Beranda Katalog

- **Pemilik:** Ni Putu Sapna Maharani, NIM 2415051024 (ai-log: `docs/ai-log/2415051024.md`)
- **Branch:** `t16-beranda-katalog`
- **Bergantung pada:** T15
- **Boleh diubah:** `lib/features/catalog/`, `test/features/catalog/`
- **Story terkait:** US-06-AC1, US-06-AC2, US-06-AC3; sisi katalog dari US-03-AC2 dan US-04-AC2
- **Aturan bisnis terkait:** LK-02, LK-04, LK-05, LK-06, PR-03, PR-06
- **Yang dikerjakan:**
  - `CatalogHomeScreen` ([S09](ARCHITECTURE.md#s09-beranda-katalog)): pencarian dengan jeda 400 ms, chip Semua dan 7 kategori dari `CategoryRepository`, banner GPS dengan tombol meminta izin atau membuka pengaturan (LK-06), grid `ProductCard`, 20 produk sekali muat saat scroll, tarik untuk memuat ulang, ketuk kartu ke S10.
  - `CatalogRepository` (RPC `get_catalog`; `lat` dan `lng` kosong jika GPS tidak tersedia), model `CatalogProduct`, dan `CatalogProvider` yang menerima repository dan `LocationService` lewat konstruktor; didaftarkan di `catalog_providers.dart`.
  - Rute S10 (masih placeholder) didaftarkan di `catalog_routes.dart`.
  - Kondisi memuat (`SkeletonGrid`), kosong, hasil pencarian kosong dengan tombol hapus pencarian dan filter, serta gagal koneksi.
  - Unit test provider (pencarian, kategori, GPS ditolak) dan widget test keempat kondisi dengan fake.
- **Langkah uji di HP:**
  1. B1 membuka Beranda: produk seed P1 dan P2 terurut dari yang terdekat dengan label jarak; produk berstok 0 dan produk nonaktif tidak tampil.
  2. Cari "bayam" dan pilih chip kategori → hasil tersaring; cari kata yang tidak ada → "Tidak ada hasil untuk '…'" dengan tombol hapus pencarian dan filter.
  3. Tolak izin lokasi → banner GPS, label jarak hilang, urutan terbaru; izinkan lagi dari banner → kembali normal.
  4. Matikan internet → pesan gagal koneksi dan Coba lagi. Lanskap → grid 3–4 kolom, keyboard terbuka tanpa overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T16: Beranda Katalog` dibuka.

### T17 S10 Detail Produk

- **Pemilik:** Ni Putu Sapna Maharani, NIM 2415051024 (ai-log: `docs/ai-log/2415051024.md`)
- **Branch:** `t17-detail-produk`
- **Bergantung pada:** T16, T20 (`CartProvider` milik Putu Krisna Wiryatama)
- **Boleh diubah:** `lib/features/catalog/`, `test/features/catalog/`
- **Story terkait:** US-07-AC1, US-05-AC1 (stok terbaru saat dibuka)
- **Aturan bisnis terkait:** KR-03, PR-06, LK-05
- **Yang dikerjakan:**
  - `ProductDetailScreen` ([S10](ARCHITECTURE.md#s10-detail-produk)): galeri foto yang dapat digeser, data produk, stok tersedia, kartu petani (foto, nama, jarak) ke S11, pengatur jumlah, tombol Tambah ke Keranjang dengan snackbar "Ditambahkan ke keranjang" dan aksi Lihat ke S13, serta ikon keranjang dengan jumlah item.
  - `ProductDetailProvider`; `CatalogRepository` membaca detail produk. Jarak dihitung di aplikasi dengan rumus Haversine dari core ([4.4](ARCHITECTURE.md#44-fungsi-dan-trigger-database)).
  - Memakai `CartProvider` dan `CartItem` dari modul `orders` tanpa mengeditnya ([5.3](ARCHITECTURE.md#53-ketergantungan-antarmodul)). Jika butuh method baru di sana, laporkan ke Putu Krisna Wiryatama.
  - Validasi jumlah 1 sampai sisa stok dikurangi jumlah di keranjang, dengan pesan "Jumlah di keranjang sudah mencapai stok"; stok 0 menampilkan "Habis" dan tombol nonaktif; kondisi memuat (`SkeletonDetail`) dan produk tidak tersedia lagi.
  - Rute S11 (masih placeholder) didaftarkan di `catalog_routes.dart`.
  - Widget test kondisi dan validasi jumlah dengan fake.
- **Langkah uji di HP:**
  1. B1 membuka produk P1 dari S09 dan menambah 2 → snackbar tampil dan angka di ikon keranjang bertambah; Lihat → S13 berisi produk itu.
  2. Tambah lagi sampai melebihi stok → "Jumlah di keranjang sudah mencapai stok".
  3. Ketuk kartu petani → S11 terbuka (placeholder sampai T18).
  4. Matikan internet → pesan gagal koneksi. Lanskap → tidak ada overflow.

  Label "Habis" diuji di HP lewat S11 pada T18.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T17: Detail Produk` dibuka.

### T18 S11 Profil Toko Petani

- **Pemilik:** Ni Putu Sapna Maharani, NIM 2415051024 (ai-log: `docs/ai-log/2415051024.md`)
- **Branch:** `t18-profil-toko`
- **Bergantung pada:** T17, T10 (`MapPreview` milik I Wayan Agus Wredhi Putra)
- **Boleh diubah:** `lib/features/catalog/`, `test/features/catalog/`
- **Story terkait:** US-07-AC2, US-07-AC1 (produk "Habis" tidak dapat ditambahkan)
- **Aturan bisnis terkait:** AK-05, LK-01, LK-05, PR-06, PS-11
- **Yang dikerjakan:**
  - `FarmerStoreScreen` ([S11](ARCHITECTURE.md#s11-profil-toko-petani)): foto dan nama petani, deskripsi toko, jarak, lokasi pengambilan (patokan, jam operasional, `MapPreview`), tombol Hubungi via WhatsApp dengan pesan awal S11 (pembuat tautan dari core, dibuka dengan `url_launcher`), grid `ProductCard` berisi produk aktif petani termasuk yang berstok 0 berlabel "Habis", ketuk produk ke S10, tarik untuk memuat ulang.
  - `FarmerStoreProvider` dan model `FarmerStore`; `CatalogRepository` membaca profil toko beserta produknya.
  - Kondisi memuat (`SkeletonGrid`), kosong "Petani ini belum punya produk", dan gagal koneksi; widget test dengan fake.
- **Langkah uji di HP:**
  1. B1 membuka S10, lalu kartu petani → S11 P1 menampilkan deskripsi, jarak, patokan, jam operasional, dan peta kecil dengan pin.
  2. Produk seed berstok 0 berlabel "Habis"; dibuka di S10 → tombol Tambah ke Keranjang nonaktif.
  3. Hubungi via WhatsApp → WhatsApp terbuka ke nomor P1 (format 628…) dengan pesan awal S11.
  4. Matikan internet → pesan gagal koneksi. Lanskap → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T18: Profil Toko Petani` dibuka.

### T19 S12 Peta Petani Terdekat

- **Pemilik:** Ni Putu Sapna Maharani, NIM 2415051024 (ai-log: `docs/ai-log/2415051024.md`)
- **Branch:** `t19-peta-petani`
- **Bergantung pada:** T18
- **Boleh diubah:** `lib/features/catalog/`, `test/features/catalog/`
- **Story terkait:** US-08-AC1, US-08-AC2
- **Aturan bisnis terkait:** LK-02, LK-04, LK-06, PR-06
- **Yang dikerjakan:**
  - `FarmerMapScreen` ([S12](ARCHITECTURE.md#s12-peta-petani-terdekat)): peta layar penuh dengan `OsmTileLayer`, penanda posisi pembeli, pin setiap petani yang memiliki produk tersedia, tombol Lokasi saya, banner GPS, dan kartu ringkas saat pin diketuk (foto, nama, jarak, jumlah produk tersedia, Lihat Toko ke S11). Posisi awal di posisi pembeli; tanpa GPS, peta menyesuaikan agar semua pin terlihat.
  - `FarmerMapProvider` dan model `FarmerMapPin`; `CatalogRepository` memanggil RPC `get_farmer_map`.
  - Kondisi memuat, kosong "Belum ada petani dengan produk tersedia", serta gagal memuat data atau ubin peta; widget test dengan fake.
- **Langkah uji di HP:**
  1. B1 membuka tab Peta: penanda posisi B1 serta pin P1 dan P2 tampil.
  2. Ketuk pin P1 → kartu ringkas; Lihat Toko → S11 P1.
  3. Tolak izin lokasi → banner GPS tampil dan semua pin terlihat.
  4. Matikan internet → pesan gagal memuat. Lanskap → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T19: Peta Petani Terdekat` dibuka.

### T20 CartRepository, CartProvider, dan S13 Keranjang

- **Pemilik:** Putu Krisna Wiryatama, NIM 2415051099 (ai-log: `docs/ai-log/2415051099.md`)
- **Branch:** `t20-keranjang`
- **Bergantung pada:** T06 (uji HP: T07 untuk keluar, T17 untuk mengisi keranjang)
- **Boleh diubah:** `lib/features/orders/`, `test/features/orders/`
- **Story terkait:** US-09-AC1, US-09-AC2, US-09-AC3, US-02-AC2, US-07-AC1 (batas stok di `CartProvider`)
- **Aturan bisnis terkait:** KR-01, KR-02, KR-03, KR-04, KR-05, KR-06, AK-06
- **Yang dikerjakan:**
  - Task pertama Krisna di Fase 2, karena S10 (T17) membutuhkan `CartProvider` ([5.3](ARCHITECTURE.md#53-ketergantungan-antarmodul)).
  - `CartRepository`: menyimpan dan membaca keranjang per akun di `shared_preferences` dengan data KR-01, menghapus cache satu akun, dan mengambil data terbaru produk di keranjang dari tabel `products`.
  - Model `CartItem`. `CartProvider`: tambah item (jumlah digabung jika produk sudah ada, dibatasi stok), ubah jumlah, hapus, hapus semua yang tidak tersedia, jumlah item, penyegaran dengan hasil sesuai KR-05, serta status gagal menyegarkan beserta waktu "Harga per …" (KR-06).
  - `CartProvider` didaftarkan di `orders_providers.dart` lewat `ChangeNotifierProxyProvider` yang mendengarkan `AuthProvider`: memuat keranjang akun yang masuk dan menghapus cache akun yang keluar (AK-06).
  - `CartScreen` ([S13](ARCHITECTURE.md#s13-keranjang)): kelompok per petani (nama dan jarak), item dengan foto, nama, harga, pengatur jumlah, subtotal, tombol hapus, dan label KR-05; total; tombol Checkout ke S14 yang nonaktif dengan pesan "Butuh koneksi internet untuk checkout" saat penyegaran gagal; kosong "Keranjang masih kosong" dengan tombol Mulai belanja ke S09; disegarkan saat dibuka dan saat ditarik (KR-04).
  - Rute S14 (masih placeholder) didaftarkan di `orders_routes.dart`.
  - Unit test `CartProvider` (KR-03, KR-05, ganti akun) dan `CartRepository` dengan `SharedPreferences.setMockInitialValues`; widget test S13.
- **Langkah uji di HP:** langkah 1 dijalankan di task ini; langkah 2–5 setelah T07 dan T17 ada di `main`.
  1. B1 membuka tab Keranjang → "Keranjang masih kosong"; Mulai belanja → S09.
  2. B1 menambah produk P1 dan P2 dari S10 → item dikelompokkan per petani; tutup lalu buka aplikasi → isi masih ada.
  3. P1 mengubah harga dan menurunkan stok di bawah jumlah keranjang (lewat S06/S07 atau Table Editor), lalu B1 membuka S13 → "Harga diperbarui" dan "Stok tinggal N"; stok 0 → "Habis"; produk dinonaktifkan → "Tidak tersedia" dengan tombol hapus.
  4. Aktifkan mode pesawat lalu tarik layar → "Harga per …" tampil dan Checkout nonaktif.
  5. B1 keluar lewat S03 lalu B2 masuk → keranjang B2 kosong; B1 masuk lagi → keranjang B1 juga kosong karena cache dihapus saat keluar (AK-06).
  6. Lanskap → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T20: Keranjang` dibuka.

### T21 S14 Checkout

- **Pemilik:** Putu Krisna Wiryatama, NIM 2415051099 (ai-log: `docs/ai-log/2415051099.md`)
- **Branch:** `t21-checkout`
- **Bergantung pada:** T20 (uji HP: T17)
- **Boleh diubah:** `lib/features/orders/`, `test/features/orders/`
- **Story terkait:** US-10-AC1, US-10-AC2
- **Aturan bisnis terkait:** PS-01, PS-02, PS-03, PS-08, PS-09, KR-04, KR-07, KR-08, PR-07
- **Yang dikerjakan:**
  - `CheckoutScreen` ([S14](ARCHITECTURE.md#s14-checkout)): disegarkan saat dibuka; satu bagian per petani (nama, patokan, jam operasional, jarak, item, subtotal, catatan opsional); keterangan "Akan dibuat N pesanan terpisah, satu untuk setiap petani" dan "Pembayaran tunai saat mengambil"; total; tombol Buat Pesanan yang dikunci saat mengirim.
  - `OrderRepository` (RPC `place_orders`), model `Order`, `OrderItem`, dan `PriceChange`, serta `CheckoutProvider`.
  - Berhasil: item yang dipesan dihapus dari keranjang (KR-08), lalu tampil ringkasan kode pesanan dengan tombol Lihat Pesanan ke S15. Ada perubahan harga atau stok: keranjang diperbarui dan dialog PS-02 tampil dengan Lanjutkan dan Kembali ke Keranjang. Item tidak tersedia dikeluarkan otomatis dan pembeli diberi tahu. Gagal koneksi: keranjang tetap utuh.
  - Unit test provider (berhasil, PS-02, gagal) dan widget test dengan fake.
- **Langkah uji di HP:**
  1. B1 dengan keranjang berisi produk P1 dan P2 membuka S14 → dua bagian dan "Akan dibuat 2 pesanan terpisah, satu untuk setiap petani".
  2. Catatan 201 karakter → pesan di bawah field.
  3. P1 mengubah harga saat B1 berada di S14, lalu B1 menekan Buat Pesanan → dialog perubahan dan total baru; Lanjutkan → dua kode `NYR-` berbeda, keranjang kosong, stok P1 dan P2 berkurang (periksa di Table Editor atau S07).
  4. Matikan internet lalu Buat Pesanan → pesan gagal dan keranjang utuh. Lanskap dengan keyboard terbuka → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T21: Checkout` dibuka.

### T22 S15 Daftar Pesanan

- **Pemilik:** Putu Krisna Wiryatama, NIM 2415051099 (ai-log: `docs/ai-log/2415051099.md`)
- **Branch:** `t22-daftar-pesanan`
- **Bergantung pada:** T21
- **Boleh diubah:** `lib/features/orders/`, `test/features/orders/`
- **Story terkait:** US-11-AC1 (tarik layar memperbarui status), US-12-AC2 (kode dan nama pembeli), US-12-AC3
- **Aturan bisnis terkait:** AK-05, PS-03, PS-10, PS-12
- **Yang dikerjakan:**
  - `OrderListScreen` ([S15](ARCHITECTURE.md#s15-daftar-pesanan)) untuk kedua peran: tab Aktif dan Riwayat; kartu berisi kode, nama pihak lain, jumlah item, total, `StatusBadge`, dan waktu dibuat; urut dari terbaru; 20 pesanan sekali muat; tarik untuk memuat ulang; dimuat ulang setiap kali screen dibuka; ketuk kartu ke S16.
  - `OrderListProvider`; `OrderRepository` membaca daftar pesanan sesuai peran.
  - Rute S16 (masih placeholder) didaftarkan di `orders_routes.dart`.
  - Kondisi memuat (`SkeletonList`), kosong ("Belum ada pesanan aktif" atau "Belum ada riwayat pesanan", dengan Mulai belanja untuk pembeli), dan gagal koneksi; widget test dengan fake.
- **Langkah uji di HP:**
  1. B1 membuka tab Pesanan → pesanan dari T21 ada di tab Aktif dengan badge Menunggu dan nama petani.
  2. P1 membuka tab Pesanan → pesanan masuk dengan kode dan nama B1.
  3. B2 membuka tab Pesanan → kosong dengan tombol Mulai belanja.
  4. Matikan internet → pesan gagal koneksi. Lanskap → tidak ada overflow.

  Perpindahan pesanan ke tab Riwayat diuji di T23.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T22: Daftar Pesanan` dibuka.

### T23 S16 Detail Pesanan

- **Pemilik:** Putu Krisna Wiryatama, NIM 2415051099 (ai-log: `docs/ai-log/2415051099.md`)
- **Branch:** `t23-detail-pesanan`
- **Bergantung pada:** T22, T10 (`MapPreview` milik I Wayan Agus Wredhi Putra)
- **Boleh diubah:** `lib/features/orders/`, `test/features/orders/`
- **Story terkait:** US-11-AC1, US-11-AC2, US-12-AC1, US-12-AC2, US-12-AC3
- **Aturan bisnis terkait:** AK-05, PR-07, PS-03, PS-04, PS-05, PS-06, PS-07, PS-09, PS-10, PS-11
- **Yang dikerjakan:**
  - `OrderDetailScreen` ([S16](ARCHITECTURE.md#s16-detail-pesanan)): kode pesanan berukuran besar, `StatusBadge` dan linimasa, pihak lain dengan tombol Hubungi via WhatsApp (pesan awal S16), lokasi pengambilan dengan `MapPreview` dan jarak, item, total dengan "Bayar tunai RpX saat mengambil", catatan, alasan, dan batas ambil saat Siap diambil (PS-07); tarik untuk memuat ulang.
  - Aksi per peran dan status sesuai tabel S16 lewat RPC `update_order_status`, didahului `ConfirmDialog`; Tolak dan Batalkan meminta alasan PS-05 ("Lainnya" 5–200 karakter). Jika status sudah berubah, tampil "Status pesanan sudah berubah" dan data dimuat ulang.
  - `OrderDetailProvider`; `OrderRepository` membaca detail dan mengubah status.
  - Unit test tombol aksi per peran dan status ([7.2](ARCHITECTURE.md#72-unit-test)); widget test kondisi memuat (`SkeletonDetail`) dan gagal koneksi, serta validasi alasan.
- **Langkah uji di HP** (skenario 9–11 [test-plan](test-plan.md)):
  1. B1 membatalkan pesanan P2 yang masih Menunggu dengan alasan → status Dibatalkan dan stok P2 kembali.
  2. P1 menerima pesanan B1 lalu menandai siap diambil; B1 menarik layar di S16 → Siap diambil dan "Ambil paling lambat …" tampil.
  3. Tombol WhatsApp di akun B1 dan P1 membuka WhatsApp ke nomor pihak lain dengan kode pesanan di pesan awal.
  4. P1 menandai selesai → pesanan pindah ke tab Riwayat di akun P1 dan B1.
  5. Tolak tanpa memilih alasan → tidak dapat dikirim; alasan "Lainnya" 4 karakter → pesan di bawah field.
  6. B1 membatalkan pesanan baru saat P1 sedang membuka S16 pesanan itu, lalu P1 menekan Terima → "Status pesanan sudah berubah".
  7. Matikan internet → pesan gagal koneksi. Lanskap → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T23: Detail Pesanan` dibuka.

---

## Fase 3: Sisa Screen, Integrasi, Uji, dan Rilis

### T24 Splash dan Tentang Aplikasi

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t24-splash-tentang`
- **Bergantung pada:** T07
- **Boleh diubah:** `lib/features/account/`, `test/features/account/`, `lib/core/router/` (hanya jika pengalihan dari Splash perlu disesuaikan)
- **Story terkait:** – (screen tambahan; pengalihan US-01 saat aplikasi dibuka)
- **Aturan bisnis terkait:** – ([Navigasi](ARCHITECTURE.md#navigasi), [Rilis](ARCHITECTURE.md#8-rilis))
- **Yang dikerjakan:**
  - `SplashScreen` ([screen tambahan](ARCHITECTURE.md#screen-tambahan-tidak-dihitung)): logo, memeriksa sesi dan memuat profil, lalu mengarahkan sesuai aturan navigasi; gagal koneksi menampilkan pesan dan Coba lagi.
  - `AboutScreen`: nama dan versi aplikasi dari konstanta di `lib/core/config/`, deskripsi singkat, serta nama dan NIM keempat anggota ([ARCHITECTURE 8](ARCHITECTURE.md#8-rilis)).
  - Widget test kedua screen.
- **Langkah uji di HP:**
  1. Buka aplikasi saat sudah masuk sebagai P1 → Splash lalu S05; sebagai B1 → Splash lalu S09.
  2. Aktifkan mode pesawat lalu buka aplikasi → pesan dan Coba lagi; nyalakan internet lalu tekan Coba lagi → lanjut ke screen sesuai peran.
  3. Dari S03 buka Tentang Aplikasi → versi 1.0.0 serta nama dan NIM keempat anggota. Lanskap → tidak ada overflow.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T24: Splash dan Tentang Aplikasi` dibuka.

### T25 README

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t25-readme`
- **Bergantung pada:** T06
- **Boleh diubah:** `README.md`
- **Story terkait:** –
- **Aturan bisnis terkait:** – ([4.7](ARCHITECTURE.md#47-konfigurasi-dan-data), [6](ARCHITECTURE.md#6-kepemilikan-folder-dan-alur-git), [8](ARCHITECTURE.md#8-rilis))
- **Yang dikerjakan:** `README.md` berisi deskripsi singkat Nyayur, fitur per peran, tim (nama dan NIM), tautan relatif ke dokumen di `docs/` dan `AGENTS.md`, persiapan (versi Flutter yang mendukung file `.env` pada `--dart-define-from-file`, `env.example` ke `..\nyayur.env`, opsi Confirm email, migrasi, akun uji, dan `seed_dev.sql`), cara menjalankan aplikasi dan test, ringkasan alur task dan Git, serta cara memasang APK. Tanpa key, token, atau password. Tautan unduhan APK ditambahkan di T26.
- **Langkah uji di HP:**
  1. Clone repository ke folder baru, lalu ikuti README sampai aplikasi berjalan di HP dan dapat masuk sebagai P1.
  2. Semua tautan di README terbuka dengan benar di GitHub.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T25: README` dibuka.

### T26 Integrasi, uji akhir, dan rilis v1.0.0

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t26-integrasi-rilis`
- **Bergantung pada:** semua task T01–T25
- **Boleh diubah:** `lib/core/router/` (jumlah item di tab Keranjang), `lib/main.dart`, `docs/test-plan.md` (kolom Hasil Nyata dan Lulus), `README.md` (tautan unduhan APK). Perbaikan di folder modul dibuat sebagai task baru milik pemilik modul dan di-merge sebelum rilis.
- **Story terkait:** semua story US-01 sampai US-12; kriteria keberhasilan [PRD bagian 2](PRD.md#2-masalah-dan-tujuan)
- **Aturan bisnis terkait:** semua kode AK, LK, PR, KR, dan PS; [4.5](ARCHITECTURE.md#45-row-level-security-dan-storage), [4.6](ARCHITECTURE.md#46-hak-akses-grant), [8](ARCHITECTURE.md#8-rilis)
- **Yang dikerjakan:**
  1. **Integrasi alur utama:** tab Keranjang menampilkan jumlah item dari `CartProvider` ([5.3](ARCHITECTURE.md#53-ketergantungan-antarmodul)); urutan provider di `MultiProvider` diperiksa; navigasi antarmodul berjalan: banner S05 → S08, S09 → S10 → S11, S12 → S11, Lihat di snackbar S10 → S13, S13 → S14 → S15 → S16, Mulai belanja → S09, serta S03 → S04 dan Tentang Aplikasi.
  2. **Uji akhir:** `supabase/tests/rls_test.sql` dijalankan sampai semua kasus `LULUS`; seluruh skenario [test-plan.md](test-plan.md) dijalankan di HP Android dengan akun baru P1, P2, B1, dan B2, lalu kolom Hasil Nyata dan Lulus diisi; tata letak diperiksa di layar 360×640 dp dalam potret dan lanskap ([7.5](ARCHITECTURE.md#75-uji-manual)).
  3. **Rilis v1.0.0:** setelah Pull Request task ini di-merge, jalankan langkah rilis [ARCHITECTURE 8](ARCHITECTURE.md#8-rilis): versi 1.0.0, pemeriksaan kunci dengan `git grep`, build APK, ganti nama menjadi `nyayur-v1.0.0.apk`, uji singkat APK di HP, lalu terbitkan GitHub Release dengan tag `v1.0.0`.
- **Langkah uji di HP:**
  1. Skenario 1–15 [test-plan](test-plan.md), masing-masing berstatus Lulus "Ya".
  2. APK rilis dipasang di HP, lalu alur utama dijalankan: masuk, katalog, checkout, dan proses pesanan.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T26: Integrasi dan rilis v1.0.0` dibuka dan di-merge; ditambah semua kasus `rls_test.sql` `LULUS`, seluruh skenario test-plan Lulus "Ya", dan GitHub Release `v1.0.0` berisi `nyayur-v1.0.0.apk` sudah terbit.

---

## Task Tambahan

Task yang ditambahkan setelah daftar awal disusun.

### T27 Penyesuaian Flutter 3.50.3

- **Pemilik:** Agus Prasetya, NIM 2415051039 (ai-log: `docs/ai-log/2415051039.md`)
- **Branch:** `t27-flutter-3-50`
- **Bergantung pada:** T01
- **Boleh diubah:** `android/settings.gradle.kts`, `android/gradle/wrapper/gradle-wrapper.properties`, `analysis_options.yaml`, `pubspec.lock` (hanya jika diubah `flutter pub get`), `docs/TASKS.md` (task ini)
- **Story terkait:** – (fondasi semua story; [PRD bagian 8](PRD.md#8-kebutuhan-non-fungsional))
- **Aturan bisnis terkait:** –
- **Yang dikerjakan:**
  - Seluruh tim memakai Flutter 3.50.3 (Dart 3.14.3). Pemeriksa versi Flutter 3.50.3 menggagalkan build jika Android Gradle Plugin di bawah 9.1.1, Kotlin di bawah 2.4.10, atau Gradle di bawah 9.3.1, sehingga ketiganya dinaikkan ke versi bawaan Flutter 3.50.3: Android Gradle Plugin 9.1.0 → 9.3.1, Kotlin Gradle Plugin 2.4.0 → 2.4.20, Gradle wrapper 9.3.1 → 9.5.0. `pubspec.yaml` tidak diubah karena `sdk: ^3.13.5` sudah mencakup Dart 3.14.3.
  - Keputusan: aturan `deprecated_member_use` dimatikan di `analysis_options.yaml` (`analyzer: errors: deprecated_member_use: ignore`, dengan satu baris komentar alasan). Flutter 3.50.3 menandai `package:flutter/material.dart` (penggantinya `package:material_ui/material_ui.dart`) dan `GlobalMaterialLocalizations` sebagai deprecated, sehingga `flutter analyze` melaporkan 54 info. Import di semua file tidak diubah. Akibatnya, pemakaian API deprecated lain juga tidak lagi dilaporkan `flutter analyze`.
  - Penyebutan versi Flutter di `docs/ARCHITECTURE.md`, `AGENTS.md`, dan `docs/TASKS.md` sudah diperiksa: tidak ada angka versi, jadi tidak ada yang diubah.
- **Langkah uji di HP:**
  1. Jalankan `flutter run --dart-define-from-file=..\nyayur.env` tanpa flag `--android-skip-build-dependency-validation`: build berhasil tanpa peringatan versi Gradle, Android Gradle Plugin, atau Kotlin, dan aplikasi terbuka di S01.
  2. Masuk sebagai P1 → shell petani tampil; buka tab Akun → S03 menampilkan data P1.
  3. Keluar, lalu masuk sebagai B1 → shell pembeli tampil.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T27: Penyesuaian Flutter 3.50.3` dibuka; ditambah `flutter build apk --debug` berhasil tanpa peringatan versi.

### T28 Perbaikan Beranda Katalog

- **Pemilik:** Ni Putu Sapna Maharani, NIM 2415051024 (ai-log: `docs/ai-log/2415051024.md`)
- **Branch:** `t28-perbaikan-beranda`
- **Bergantung pada:** T16
- **Boleh diubah:** `lib/features/catalog/`, `test/features/catalog/`
- **Asal:** temuan pemeriksaan integrasi T26 ([ARCHITECTURE 5.2](ARCHITECTURE.md#52-titik-sambung-modul))
- **Story terkait:** – (navigasi S09 → S10)
- **Aturan bisnis terkait:** – ([5.2](ARCHITECTURE.md#52-titik-sambung-modul))
- **Yang dikerjakan:**
  - S09 memuat ulang data setelah kembali dari S10, sesuai aturan screen pemanggil di 5.2.
  - Cadangan `Navigator.push(ProductDetailScreen())` tanpa `productId` di `CatalogHomeScreen` dihapus.
- **Langkah uji di HP:**
  1. B1 membuka S09, ketuk produk → S10 terbuka.
  2. Kembali ke S09 → data Beranda dimuat ulang tanpa error, pencarian dan kategori yang dipilih tetap.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T28: Perbaikan Beranda Katalog` dibuka.

### T29 Pesan gagal koneksi di Katalog

- **Pemilik:** Ni Putu Sapna Maharani, NIM 2415051024 (ai-log: `docs/ai-log/2415051024.md`)
- **Branch:** `t29-gagal-koneksi-katalog`
- **Bergantung pada:** T16, T18
- **Boleh diubah:** `lib/features/catalog/`, `test/features/catalog/`
- **Asal:** temuan uji akhir T26 (skenario 14 di [test-plan.md](test-plan.md))
- **Story terkait:** – ([PRD bagian 8](PRD.md#8-kebutuhan-non-fungsional), kondisi gagal koneksi)
- **Aturan bisnis terkait:** – ([ARCHITECTURE 2](ARCHITECTURE.md#2-spesifikasi-screen), kondisi gagal koneksi)
- **Yang dikerjakan:**
  - Saat memuat ulang, mencari, atau mengganti kategori gagal karena offline, S09 menampilkan `ErrorView` dengan tombol **Coba lagi**, walaupun sebelumnya sudah ada data.
  - S11 diperiksa dan diperbaiki dengan cara yang sama bila masalahnya sama.
- **Langkah uji di HP:**
  1. B1 membuka S09 sampai produk tampil, lalu internet dimatikan.
  2. Tarik untuk memuat ulang, cari "bayam", atau pilih chip kategori → tampil "Tidak ada koneksi internet" dengan tombol Coba lagi.
  3. Nyalakan internet, ketuk Coba lagi → produk tampil lagi.
  4. Ulangi langkah 1–3 dengan tarik untuk memuat ulang di S11.
- **Definisi selesai:** `flutter analyze` bersih, `flutter test` lulus, ai-log ditambahkan, Pull Request `T29: Pesan gagal koneksi di Katalog` dibuka.
