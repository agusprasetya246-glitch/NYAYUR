# Ide Aplikasi: Nyayur

> Status: draf awal untuk didiskusikan seluruh anggota sebelum sesi PRD.

## 1. Latar Belakang Masalah

Petani sayur di Indonesia umumnya menjual hasil panen kepada tengkulak atau pengepul karena tidak memiliki akses langsung ke pembeli akhir. Rantai distribusinya panjang (petani → pengepul → pedagang eceran → konsumen), dan setiap perantara mengambil margin. Akibatnya harga di tingkat petani rendah, sedangkan harga di tingkat konsumen tinggi. Data BPS (2020) menunjukkan margin perdagangan dan pengangkutan cabai merah dari petani hingga konsumen akhir mencapai 43,09%.

Petani juga tidak memiliki informasi harga pasar yang memadai, sehingga posisi tawarnya lemah. Di sisi lain, pembeli seperti rumah tangga, anak kos, dan warung makan tidak memiliki saluran untuk membeli sayur segar langsung dari petani terdekat.

## 2. Pengguna dan Peran

| Peran | Siapa | Kebutuhan utama |
| --- | --- | --- |
| Petani (penjual) | Petani sayur skala kecil | Menjual hasil panen langsung ke pembeli, menentukan harga sendiri, mengelola stok dan pesanan |
| Pembeli | Rumah tangga, anak kos, warung/UMKM kuliner | Menemukan sayur segar dari petani terdekat, memesan, dan mengambilnya |

Setiap akun memilih satu peran saat mendaftar. Petani hanya dapat mengelola produk dan pesanan miliknya. Pembeli hanya dapat melihat pesanannya sendiri.

## 3. Gambaran Solusi (Alur Utama)

1. Petani mendaftar, mengatur lokasi kebun dan titik pengambilan (GPS), lalu mengunggah produk dengan foto, harga, stok, dan jadwal panen.
2. Pembeli mendaftar, lalu mencari sayur lewat katalog (pencarian dan filter kategori) atau peta petani terdekat.
3. Pembeli memasukkan produk ke keranjang, memilih titik pengambilan, dan membuat pesanan.
4. Petani menerima atau menolak pesanan, lalu menandainya "siap diambil".
5. Pembeli mengambil sayur di titik pengambilan dan membayar tunai. Petani menandai pesanan "selesai".

## 4. Fitur Utama per Modul (16 Screen Fungsional)

| Modul | Screen |
| --- | --- |
| 1. Akun & Profil | Login, Register (pilih peran), Akun Saya, Edit Profil & Lokasi |
| 2. Produk Petani | Produk Saya, Form Tambah/Edit Produk, Detail Produk Saya, Kelola Titik Ambil |
| 3. Katalog Pembeli | Beranda Katalog, Detail Produk, Profil Toko Petani, Peta Petani Terdekat |
| 4. Pesanan | Keranjang, Checkout, Daftar Pesanan, Detail Pesanan |

Tambahan yang tidak dihitung sebagai screen fungsional: Splash Screen dan About (NIM dan nama seluruh anggota).

Setiap screen yang mengambil data wajib menangani kondisi loading, data kosong, dan gagal koneksi. Setiap form wajib memiliki validasi.

## 5. Fitur Perangkat

- Kamera/galeri dan upload foto: foto produk.
- GPS dan peta: lokasi kebun, titik pengambilan, dan petani terdekat.
- Penyimpanan lokal: isi keranjang tetap tersimpan saat aplikasi ditutup.

## 6. Batasan (Tidak Dikerjakan)

- Tidak ada kurir. Pembeli mengambil sendiri di kebun atau titik pengambilan.
- Tidak ada pembayaran online. Pembayaran tunai saat pengambilan.
- Tidak ada panel admin, fitur chat, maupun rating/ulasan.
- Satu akun hanya memiliki satu peran.
- Aplikasi dapat dipakai di wilayah mana pun, tetapi pembeli dipertemukan dengan petani berdasarkan kedekatan lokasi.

## 7. Batasan Teknis

- Flutter (Android) dengan state management Provider.
- Supabase: Auth, Database dengan Row Level Security (RLS), dan Storage untuk foto.
- Arsitektur Screen → Provider → Repository, dengan folder per fitur (`lib/features/<modul>/`) dan folder bersama `lib/core/`.
- URL Supabase dan publishable key disimpan di file env di luar repository. Tidak boleh ada key, password, atau service_role key di repository.
- Peta memakai flutter_map dan OpenStreetMap (tanpa API key).

## 8. Pertanyaan Terbuka untuk Sesi PRD

1. Apakah satu keranjang boleh berisi produk dari beberapa petani? Usulan: satu pesanan hanya untuk satu petani.
2. Kapan stok berkurang: saat pesanan dibuat, atau saat petani menerima pesanan?
3. Apakah pembeli bisa membatalkan pesanan, dan sampai status apa?
4. Berapa radius "petani terdekat" (dalam km)?
5. Apa saja kategori sayur yang tersedia?
6. Satuan jual apa yang dipakai (kg, ikat, buah), dan apakah satu produk hanya satu satuan?
7. Perlukah tombol untuk menghubungi petani lewat WhatsApp?

## 9. Tim

| No | Nama | NIM | Akun GitHub | Peran | Modul |
| --- | --- | --- | --- | --- | --- |
| 1 | Agus Prasetya | 2415051039 | agusprasetya246-glitch | Ketua | 1. Akun & Profil + fondasi |
| 2 | I Wayan Agus Wredhi Putra | 2415051007 | iwayanaguswredhiputra | Anggota | Ditentukan di sesi PRD |
| 3 | Ni Putu Sapna Maharani | 2415051024 | SapnaMaharani | Anggota | Ditentukan di sesi PRD |
| 4 | Putu Krisna Wiryatama | 2415051099 | KrisnaWiryatama | Anggota | Ditentukan di sesi PRD |

Modul yang dibagi untuk anggota 2–4: 2. Produk Petani, 3. Katalog Pembeli, 4. Pesanan. Modul Pesanan paling rumit, jadi dipegang anggota yang paling kuat.

## Referensi

Badan Pusat Statistik. (2020). *Distribusi perdagangan komoditas cabai merah di Indonesia 2019*. Badan Pusat Statistik.
