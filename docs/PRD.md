# PRD Nyayur

> Versi 2.0 · 12 Desember 2026 · Proyek UAS Pemrograman Mobile
>
> Detail aturan bisnis, screen, desain, dan teknis: [ARCHITECTURE.md](ARCHITECTURE.md). Skenario uji: [test-plan.md](test-plan.md). Sumber awal: [ide.md](input/ide.md).

## 1. Ringkasan

Nyayur adalah aplikasi Android (Flutter) yang mempertemukan petani sayur skala kecil dengan pembeli di sekitarnya. Petani menjual dengan harga sendiri. Pembeli memesan dari satu atau beberapa petani, mengambil sendiri di lokasi pengambilan, dan membayar tunai. Tidak ada kurir dan pembayaran online.

## 2. Masalah dan Tujuan

Petani sayur umumnya menjual kepada pengepul karena tidak punya akses ke pembeli akhir, sehingga tidak dapat menentukan harga sendiri. Untuk cabai merah, margin perdagangan dan pengangkutan dari petani ke konsumen mencapai 43,09% (BPS, 2020). Di sisi lain, rumah tangga, anak kos, dan warung makan tidak punya saluran untuk membeli langsung dari petani terdekat.

**Tujuan:** (1) petani menjual langsung dengan harga sendiri serta mengelola produk, stok, dan pesanan; (2) pembeli menemukan sayur dari petani terdekat, memesan, dan mengambilnya sendiri.

**Kriteria keberhasilan:**

- 16 screen berjalan di Android dan memenuhi kebutuhan non-fungsional (bagian 8).
- Semua kriteria penerimaan dan skenario di [test-plan.md](test-plan.md) lulus saat diuji di HP.
- Pengguna tidak dapat membaca atau mengubah data pihak lain.

## 3. Pengguna dan Peran

| Peran | Siapa | Kebutuhan utama |
| --- | --- | --- |
| Petani | Petani sayur skala kecil | Menjual langsung, mengatur harga dan stok, memproses pesanan |
| Pembeli | Rumah tangga, anak kos, warung/UMKM kuliner | Menemukan sayur segar terdekat, memesan, mengambil sendiri |

Satu akun satu peran, dipilih saat mendaftar dan tidak dapat diubah. Setiap pengguna hanya mengakses produk, lokasi, dan pesanan miliknya.

## 4. Alur Utama

**Petani:** daftar → isi lokasi pengambilan → tambah produk → terima atau tolak pesanan → tandai siap diambil → cocokkan nama dan kode saat pembeli datang, terima tunai → tandai selesai.

**Pembeli:** daftar → cari sayur di katalog atau peta → isi keranjang, boleh dari beberapa petani → checkout (satu pesanan per petani) → pantau status → datang saat siap diambil, sebutkan kode, bayar tunai.

## 5. User Story

Kode dalam kurung merujuk ke [aturan bisnis](ARCHITECTURE.md#1-aturan-bisnis).

**US-01** Sebagai calon pengguna, saya ingin mendaftar dan masuk sebagai petani atau pembeli, agar dapat memakai fitur sesuai peran.

- US-01-AC1: Daftar dengan data valid langsung masuk; petani diarahkan ke S08, pembeli ke S09 (AK-01).
- US-01-AC2: Nomor HP tidak diawali 08 atau password kurang dari 8 karakter memunculkan pesan di bawah field.
- US-01-AC3: Password salah saat masuk menampilkan "Email atau password salah".

**US-02** Sebagai pengguna, saya ingin mengubah profil dan keluar, agar data saya benar dan HP bisa dipakai bergantian.

- US-02-AC1: Perubahan nama dan nomor HP di S04 tampil di S03.
- US-02-AC2: Setelah keluar lalu akun lain masuk di HP yang sama, keranjangnya kosong (AK-06).

**US-03** Sebagai petani, saya ingin menandai lokasi pengambilan di peta, agar pembeli tahu jarak dan tempat mengambil.

- US-03-AC1: Pin dipasang dengan mengetuk peta atau "Lokasi saya"; patokan dan jam operasional wajib (LK-01, LK-07).
- US-03-AC2: Sebelum lokasi diisi, produk tidak tampil di katalog dan S05 menampilkan banner (LK-02).

**US-04** Sebagai petani, saya ingin menambah produk dengan foto, harga, satuan, dan stok, agar dapat dijual.

- US-04-AC1: Foto 1–3 dari kamera atau galeri; menyimpan tanpa foto ditolak (PR-04).
- US-04-AC2: Produk tersimpan tampil di S05 dan di S09 pembeli (PR-06).

**US-05** Sebagai petani, saya ingin mengubah stok, menonaktifkan, atau mengarsipkan produk, agar katalog sesuai kondisi kebun.

- US-05-AC1: Stok yang diubah di S07 terlihat di S10 saat dibuka kembali.
- US-05-AC2: Produk nonaktif atau diarsipkan hilang dari katalog; pesanan lamanya tetap utuh (PR-05, PR-08).

**US-06** Sebagai pembeli, saya ingin melihat sayur terurut dari petani terdekat, agar mudah mengambilnya.

- US-06-AC1: Kartu produk berlabel jarak dan terurut dari terdekat, tanpa batas radius (LK-04, LK-05).
- US-06-AC2: Pencarian dan chip kategori menyaring hasil.
- US-06-AC3: Izin lokasi ditolak: banner GPS tampil, label jarak hilang, urutan menjadi terbaru (LK-06).

**US-07** Sebagai pembeli, saya ingin melihat detail produk dan toko petani, agar yakin sebelum memesan.

- US-07-AC1: Jumlah yang masuk keranjang dibatasi stok; produk "Habis" tidak dapat ditambahkan (KR-03).
- US-07-AC2: Tombol WhatsApp di S11 membuka WhatsApp ke nomor petani (PS-11).

**US-08** Sebagai pembeli, saya ingin melihat petani di peta, agar tahu sebaran petani di sekitar saya.

- US-08-AC1: Mengetuk pin lalu "Lihat Toko" membuka S11.
- US-08-AC2: Tanpa GPS, semua pin tetap tampil bersama banner GPS (LK-06).

**US-09** Sebagai pembeli, saya ingin keranjang tersimpan dengan harga terbaru, agar perkiraan total sesuai saat checkout.

- US-09-AC1: Keranjang tetap ada setelah aplikasi ditutup dan dibuka lagi (KR-01).
- US-09-AC2: Membuka S13 atau menarik layar memuat harga dan stok terbaru (KR-04, KR-05).
- US-09-AC3: Saat offline tampil "Harga per …" dan tombol Checkout nonaktif (KR-06).

**US-10** Sebagai pembeli, saya ingin checkout dari beberapa petani sekaligus, agar cukup sekali memesan.

- US-10-AC1: Satu checkout membuat satu pesanan per petani dengan kode NYR-…, dan stok berkurang (PS-01, PS-03, PR-07).
- US-10-AC2: Jika harga berubah, muncul dialog total baru; pesanan dibuat setelah Lanjutkan ditekan (PS-02).

**US-11** Sebagai pembeli, saya ingin memantau dan membatalkan pesanan, agar tahu kapan harus datang.

- US-11-AC1: Menarik layar memperbarui status; saat Siap diambil, batas ambil ditampilkan (PS-07, PS-10).
- US-11-AC2: Batalkan hanya tersedia saat Menunggu, wajib alasan, dan stok kembali (PS-04, PS-05).

**US-12** Sebagai petani, saya ingin memproses pesanan masuk sampai selesai, agar penjualan tercatat.

- US-12-AC1: Tombol aksi di S16 sesuai status; tolak dan batal wajib alasan (PS-04, PS-05).
- US-12-AC2: Kode pesanan dan nama pembeli tampil jelas; tombol WhatsApp membuka nomor pembeli (PS-03, PS-11).
- US-12-AC3: Pesanan selesai, ditolak, atau dibatalkan pindah ke tab Riwayat di kedua akun (PS-12).

## 6. Daftar Screen

Spesifikasi dan navigasi setiap screen: [ARCHITECTURE.md](ARCHITECTURE.md#2-spesifikasi-screen).

| Modul | ID | Screen | User story |
| --- | --- | --- | --- |
| 1. Akun & Profil | S01 | Login | US-01 |
| | S02 | Register | US-01 |
| | S03 | Akun Saya | US-02 |
| | S04 | Edit Profil | US-02 |
| 2. Produk Petani | S05 | Produk Saya | US-03, US-04 |
| | S06 | Form Tambah/Edit Produk | US-04 |
| | S07 | Detail Produk Saya | US-05 |
| | S08 | Lokasi Pengambilan | US-03 |
| 3. Katalog Pembeli | S09 | Beranda Katalog | US-06 |
| | S10 | Detail Produk | US-07 |
| | S11 | Profil Toko Petani | US-07 |
| | S12 | Peta Petani Terdekat | US-08 |
| 4. Pesanan | S13 | Keranjang | US-09 |
| | S14 | Checkout | US-10 |
| | S15 | Daftar Pesanan | US-11, US-12 |
| | S16 | Detail Pesanan | US-11, US-12 |

Screen tambahan yang tidak dihitung: **Splash** dan **Tentang Aplikasi** (nama dan NIM anggota).

## 7. Fitur Perangkat

- **Kamera dan galeri:** foto produk dan foto profil petani; tanpa izin kamera, foto tetap bisa dipilih dari galeri.
- **GPS:** lokasi pengambilan, label dan urutan jarak, posisi di peta; jika ditolak, tampil banner GPS dan petani memilih lokasi manual.
- **Peta OpenStreetMap:** S08, S11, S12, dan S16.
- **Penyimpanan lokal:** keranjang, dipisah per akun.
- **Membuka WhatsApp:** S11 dan S16.

## 8. Kebutuhan Non-fungsional

- **Tampilan:** Material 3 mode terang, tema warna sayuran, font Plus Jakarta Sans, Bahasa Indonesia ([Desain](ARCHITECTURE.md#3-desain)).
- **Tata letak:** potret dan lanskap tanpa RenderFlex overflow, diuji di layar 360×640 dp termasuk saat keyboard terbuka.
- **Kondisi dan validasi:** setiap screen data menangani memuat, kosong, dan gagal koneksi; setiap form divalidasi.
- **Kinerja:** daftar dimuat 20 item sekali muat; foto dikompres sebelum diunggah.
- **Keamanan:** RLS dan GRANT eksplisit; aturan pesanan dan stok di fungsi database; file env di luar repository; tidak ada key, password, atau service_role key di repository.

## 9. Di Luar Cakupan

Kurir, pembayaran online, panel admin, chat (diganti WhatsApp), rating dan ulasan, satu akun dua peran, push notification (pengembangan lanjutan), pembaruan Realtime, lupa password, ubah email, verifikasi email, jadwal panen dan pre-order, informasi harga pasar, beberapa satuan per produk, beberapa lokasi pengambilan, filter radius, pemilihan jadwal ambil, pembatalan otomatis, pengisian alamat otomatis, iOS, dan mode gelap.

## 10. Keputusan dari Sesi Klarifikasi

| Topik | Keputusan |
| --- | --- |
| Keranjang | Beberapa petani; satu pesanan per petani |
| Stok | Berkurang saat pesanan dibuat, kembali saat ditolak atau dibatalkan |
| Pembatalan | Pembeli saat Menunggu; petani saat Diterima atau Siap diambil; alasan wajib |
| Pengambilan | Tanpa memilih waktu; datang saat Siap diambil dalam jam operasional; batas 1×24 jam hanya informasi |
| Kontak dan status | WhatsApp; status dilihat dengan menarik layar, tanpa notifikasi |
| Lokasi | Satu lokasi pengambilan per petani; pembeli memakai GPS; tanpa radius |
| Produk | kg, ikat, buah, atau pack; 7 kategori; 1–3 foto; tanpa jadwal panen |
| Keranjang lokal | Per akun di HP; disegarkan saat dibuka dan ditarik; dicek server saat checkout |
| Akun | Email dan password, tanpa verifikasi email dan lupa password |
| Screen | S04 Edit Profil dan S08 Lokasi Pengambilan menggantikan screen lokasi lama |
| Data | Data demo manual; seed untuk kategori dan data uji |

## 11. Tim

| Nama | NIM |
| --- | --- |
| Agus Prasetya | 2415051039 |
| I Wayan Agus Wredhi Putra | 2415051007 |
| Ni Putu Sapna Maharani | 2415051024 |
| Putu Krisna Wiryatama | 2415051099 |

**Referensi:** Badan Pusat Statistik. (2020). *Distribusi perdagangan komoditas cabai merah di Indonesia 2019*. Badan Pusat Statistik.
