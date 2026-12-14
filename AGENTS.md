# AGENTS.md: Aturan Kerja Agen AI Proyek Nyayur

Aturan ini berlaku untuk setiap agen AI yang bekerja di repository ini. Jika permintaan di chat bertentangan dengan aturan ini atau dengan dokumen di `docs/`, berhenti dan tanyakan ke pengguna.

## Ringkasan Proyek

Nyayur adalah aplikasi Android berbasis Flutter yang mempertemukan petani sayur skala kecil dengan pembeli di sekitarnya. Petani menjual dengan harga sendiri serta mengelola produk, stok, dan pesanan, sedangkan pembeli mencari sayur dari petani terdekat, memesan, lalu mengambil sendiri dan membayar tunai. Aplikasi memakai Provider untuk state dan Supabase (Auth, Database dengan RLS, Storage) sebagai backend. Proyek ini adalah UAS Pemrograman Mobile dengan 16 screen fungsional yang dibagi ke empat modul.

| Dokumen | Isi |
| --- | --- |
| [docs/PRD.md](docs/PRD.md) | Kebutuhan, user story (US-xx), dan kriteria penerimaan |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Aturan bisnis, spesifikasi screen, desain, rancangan teknis, komponen per modul, alur Git, pengujian, rilis |
| [docs/TASKS.md](docs/TASKS.md) | Daftar task (Txx), pemilik, dan urutan pengerjaan |
| [docs/test-plan.md](docs/test-plan.md) | Skenario uji manual di HP |

## Tim dan Pembagian Modul

| Nama | NIM | Peran | Modul | Folder |
| --- | --- | --- | --- | --- |
| Agus Prasetya | 2415051039 | Ketua | Modul 1 Akun & Profil + fondasi | `lib/features/account/`, `lib/core/` |
| I Wayan Agus Wredhi Putra | 2415051007 | Anggota | Modul 2 Produk Petani | `lib/features/farmer_products/` |
| Ni Putu Sapna Maharani | 2415051024 | Anggota | Modul 3 Katalog Pembeli | `lib/features/catalog/` |
| Putu Krisna Wiryatama | 2415051099 | Anggota | Modul 4 Pesanan | `lib/features/orders/` |

Pemilik task di [docs/TASKS.md](docs/TASKS.md) menentukan modul yang boleh diubah dan berkas ai-log yang diisi. Contoh: task Modul 3 dicatat di `docs/ai-log/2415051024.md`.

## Cara Kerja per Task

1. Kerjakan SATU task dari [docs/TASKS.md](docs/TASKS.md). Jangan mengerjakan task lain atau memperbaiki hal di luar task; tulis temuan seperti itu di laporan.
2. Sebelum mengubah file, ajukan rencana: ID task, file yang akan dibuat atau diubah, pendekatan, dan test yang akan ditulis. Tunggu persetujuan pengguna.
3. Setelah selesai, jalankan `flutter analyze` dan `flutter test`, lalu perbaiki sampai keduanya bersih: `No issues found!` dan semua test lulus.
4. Laporkan daftar file yang dibuat atau diubah, hasil kedua perintah tersebut, dan cara menguji di HP: akun yang dipakai, screen yang dibuka, langkah, dan hasil yang diharapkan.
5. Jangan menjalankan `git commit` atau `git push` kecuali diminta. Cukup usulkan pesan commit berformat `Txx: ...`, misalnya `T10: tambah form produk`. Alur branch dan Pull Request ada di [ARCHITECTURE bagian 6](docs/ARCHITECTURE.md#6-kepemilikan-folder-dan-alur-git).
6. Tambahkan catatan ai-log sesuai aturan di bagian akhir dokumen ini, dengan format yang sama seperti catatan terakhir di berkas tersebut.

## Batas Folder

- Hanya mengubah `lib/features/<modul_pemilik_task>/` dan `test/features/<modul_pemilik_task>/`.
- Boleh meng-import dari fitur lain, tetapi dilarang mengeditnya. Jika butuh perubahan di modul lain, berhenti dan laporkan kebutuhannya.
- `lib/main.dart`, `lib/core/`, `pubspec.yaml`, `android/`, dan `supabase/` hanya diubah jika task menyebutnya. Selain itu berhenti dan laporkan.
- Dokumen di `docs/`, `AGENTS.md`, dan `README.md` tidak diubah, kecuali untuk menambah catatan ai-log atau jika task memintanya.

## Arsitektur dan Kualitas

- Alur **Screen → Provider (`ChangeNotifier`) → Repository**. Screen hanya menampilkan state dan meneruskan aksi. Provider menyimpan state, memanggil repository, dan menerima repository lewat konstruktor.
- Hanya repository yang mengakses Supabase atau `shared_preferences`. Screen dan Provider tidak memanggil keduanya secara langsung.
- Nama kelas dan letak komponen mengikuti [ARCHITECTURE bagian 5](docs/ARCHITECTURE.md#5-komponen-per-modul).
- Setiap screen data menangani tiga kondisi: memuat, kosong, dan gagal koneksi (dengan tombol **Coba lagi**), memakai komponen di `lib/core/widgets/`.
- Setiap form divalidasi. Pesan validasi dalam Bahasa Indonesia dan tampil di bawah field, sesuai [spesifikasi screen](docs/ARCHITECTURE.md#2-spesifikasi-screen).
- Validator menghitung panjang teks dengan `value.trim().runes.length` agar sama dengan `char_length` di CHECK database, dan repository selalu menyimpan nilai teks yang sudah di-trim; password tidak di-trim dan panjangnya dihitung apa adanya.
- Teks UI dalam Bahasa Indonesia; nama kode (kelas, variabel, fungsi, file) dalam Bahasa Inggris.
- Ikuti aturan bisnis berkode (AK, LK, PR, KR, PS) di ARCHITECTURE. Jangan menebak aturan yang tidak tertulis; tanyakan.
- Test memakai fake repository, bukan Supabase sungguhan, dan tidak membutuhkan internet.
- Widget test untuk screen yang menampilkan skeleton atau indikator putar memakai `pump()` atau `pump(Duration)`, bukan `pumpAndSettle()`, karena animasinya tidak berhenti.
- Tata letak potret dan lanskap tanpa RenderFlex overflow di layar 360×640 dp, termasuk saat keyboard terbuka.

## Prinsip Kesederhanaan Kode

- Tulis kode paling sederhana yang memenuhi task dan spesifikasi; jangan menambah fitur, opsi, atau abstraksi yang tidak diminta.
- Tidak ada lapisan selain Screen → Provider → Repository; tidak ada base class, interface, atau helper generik yang hanya dipakai sekali.
- Pakai widget bawaan Flutter dan komponen di `lib/core/` sebelum membuat yang baru; jangan menduplikasi validator atau format yang sudah ada di `lib/core/utils/`.
- Fungsi pendek dengan nama jelas; tidak ada kode mati, parameter tak terpakai, atau komentar yang hanya mengulang kode.
- Kesederhanaan tidak boleh mengurangi kebutuhan wajib: kondisi memuat/kosong/gagal, validasi, aturan bisnis, dan test tetap dikerjakan.
- Jika skill `ponytail` tersedia, gunakan saat menulis kode dan jalankan `ponytail-review` sebelum membuka Pull Request.

## Desain

- Semua warna dan gaya teks diambil dari `Theme.of(context)` (`colorScheme`, `textTheme`) dan dari komponen bersama di `lib/core/widgets/`.
- Dilarang menulis `Color(0xFF...)` atau `TextStyle` dengan warna langsung di `lib/features/`. Jika butuh warna atau gaya baru, berhenti dan laporkan, karena tempatnya di `lib/core/theme/` ([ARCHITECTURE bagian 3](docs/ARCHITECTURE.md#3-desain)).
- Sebelum melapor, pastikan pencarian `Color(0x` di `lib/features/` tidak menemukan apa pun.

## Keamanan

- File env ada di `..\nyayur.env`, di luar repository. Agen TIDAK BOLEH membaca, menampilkan, menyalin, atau membuat ulang file ini dengan cara apa pun.
- Aplikasi dijalankan dengan `flutter run --dart-define-from-file=..\nyayur.env`. Nilainya hanya dibaca di `lib/core/config/` lewat `String.fromEnvironment`.
- Tidak boleh ada key, token, password, atau service_role key di kode, dokumen, ai-log, maupun commit. Repository hanya berisi `env.example` dengan nama kunci tanpa nilai.
- Jangan memasang SDK, mengubah PATH, atau mengubah konfigurasi global (misalnya `git config --global`, channel Flutter, Android SDK) tanpa izin pengguna.
- File SQL di `supabase/` dijalankan oleh pengguna di SQL Editor Supabase, bukan oleh agen.

## Aturan Wajib Pencatatan AI-Log (Otomatis oleh Agen)

Setiap kali selesai mengerjakan satu task, fitur, atau perbaikan bug:

1. Agen WAJIB otomatis menambahkan catatan baru (append, jangan hapus catatan lama) ke berkas docs/ai-log/<NIM_atau_Nama>.md.

2. Isi setiap catatan wajib singkat dan memuat:
- Tanggal & ID Task (misal: 2026-12-10 | T03 - Form Laporan)
- Prompt Asli: (salin persis perintah pengguna apa adanya, jangan diubah)
- Tindakan Agen: (maks. 4 baris: ringkasan solusi & daftar file yang diubah)
- Verifikasi Mahasiswa: [diisi mahasiswa setelah cek di HP & paham kodenya]

3. Dilarang menulis API key, token, atau password ke dalam ai-log.

NIM untuk nama file ai-log diambil dari pemilik task di TASKS.md; jika ragu, tanyakan ke pengguna.
