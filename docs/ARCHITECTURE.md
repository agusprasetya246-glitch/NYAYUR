# Arsitektur Nyayur

> Status: disepakati tim · 12 Desember 2026
>
> Dokumen ini berisi rincian yang dirujuk oleh [PRD](PRD.md): aturan bisnis, spesifikasi screen, desain, rancangan teknis, komponen per modul, alur Git, strategi pengujian, dan rilis. Skenario uji ada di [test-plan.md](test-plan.md), daftar task di [TASKS.md](TASKS.md), dan aturan kerja agen AI di [AGENTS.md](../AGENTS.md).
>
> Bagian 1, 2, dan 4 dipindahkan dari PRD versi 1.0. Perubahan sejak itu: KR-04, paket di 4.2, hak akses (4.6), env dan data uji (4.7), serta bagian 3 Desain yang baru. Bagian 5–8 ditambahkan bersama AGENTS.md.

## Daftar Isi

1. [Aturan Bisnis](#1-aturan-bisnis)
2. [Spesifikasi Screen](#2-spesifikasi-screen)
3. [Desain](#3-desain)
4. [Rancangan Teknis](#4-rancangan-teknis)
5. [Komponen per Modul](#5-komponen-per-modul)
6. [Kepemilikan Folder dan Alur Git](#6-kepemilikan-folder-dan-alur-git)
7. [Strategi Pengujian](#7-strategi-pengujian)
8. [Rilis](#8-rilis)

## 1. Aturan Bisnis

### 1.1 Akun dan Profil

| Kode | Aturan |
| --- | --- |
| AK-01 | Masuk memakai email dan password. Tidak ada verifikasi email: pengguna langsung masuk setelah mendaftar. |
| AK-02 | Data wajib petani: nama dan nomor HP. Foto profil dan deskripsi toko opsional. Lokasi pengambilan wajib diisi sebelum produknya tampil di katalog (LK-02). |
| AK-03 | Data wajib pembeli: nama dan nomor HP. Lokasi pembeli tidak disimpan (LK-03). |
| AK-04 | Profil dan peran dibuat otomatis oleh database dari data pendaftaran. Peran tidak dapat diubah. Email tidak dapat diubah dari aplikasi. |
| AK-05 | Nomor HP petani dapat dilihat semua pengguna yang sudah masuk. Nomor HP pembeli hanya dapat dilihat oleh petani yang memiliki pesanan dengannya. |
| AK-06 | Keluar (logout) menghapus sesi dan cache keranjang akun tersebut dari perangkat. |
| AK-07 | Tidak ada fitur lupa password. Akun uji tidak dihapus, karena profil, lokasi pengambilan, produk, dan pesanannya ikut terhapus, dan UUID akun baru berbeda sehingga isian uji RLS harus diganti. Password akun uji yang lupa diganti lewat SQL Editor ([README, Lupa password](../README.md#lupa-password)). Komentar di awal migrasi `20261213000001_enums_tables.sql` yang menyebut akun uji dapat dihapus lewat dashboard sudah tidak berlaku; file migrasi lama tidak diubah. |

### 1.2 Lokasi dan Jarak

| Kode | Aturan |
| --- | --- |
| LK-01 | Setiap petani memiliki tepat satu lokasi pengambilan: koordinat, patokan atau alamat (teks), dan jam operasional (teks, misalnya "Setiap hari 07.00–17.00"). Lokasi ini dipakai sebagai pin di peta, dasar perhitungan jarak, dan tempat pembeli mengambil pesanan. |
| LK-02 | Produk dan pin seorang petani hanya tampil di katalog dan peta jika lokasi pengambilannya sudah diisi. |
| LK-03 | Lokasi pembeli diambil dari GPS perangkat saat itu dan tidak disimpan. |
| LK-04 | Tidak ada batas jarak dan pembeli tidak perlu mengisi radius. Semua produk dan petani tetap tampil, diurutkan dari yang terdekat, dengan label jarak. |
| LK-05 | Jarak adalah jarak garis lurus (rumus Haversine), bukan jarak tempuh jalan. Format label: di bawah 1 km dalam meter dibulatkan ke 100 m ("800 m"); 1–99,9 km dengan satu desimal ("3,2 km"); 100 km ke atas tanpa desimal ("120 km"). |
| LK-06 | Jika izin lokasi ditolak atau GPS mati: label jarak disembunyikan, Beranda diurutkan dari produk terbaru, Peta menampilkan semua pin, dan muncul banner "Aktifkan GPS untuk melihat jarak dan petani terdekat" dengan tombol untuk meminta izin atau membuka pengaturan lokasi. |
| LK-07 | Lokasi dipilih dengan mengetuk atau menggeser pin di peta, atau dengan tombol "Lokasi saya". Patokan diketik sendiri oleh petani. Tidak ada pengisian alamat otomatis. |

### 1.3 Produk dan Stok

| Kode | Aturan |
| --- | --- |
| PR-01 | Satu produk memakai satu satuan: kg, ikat, buah, atau pack. Ada kolom opsional "isi per satuan" (misalnya "±500 g"). |
| PR-02 | Harga ditulis per satuan dalam rupiah bulat. Stok dan jumlah pesanan berupa bilangan bulat. |
| PR-03 | Kategori diambil dari daftar tetap di database dan tidak dapat diubah dari aplikasi. Isinya ada di tabel di bawah. |
| PR-04 | Setiap produk memiliki 1–3 foto. Foto pertama menjadi foto utama. Foto dikompres (lebar maksimal 1080 px, kualitas 80%) sebelum diunggah. |
| PR-05 | Produk dapat diaktifkan atau dinonaktifkan. "Hapus" berarti mengarsipkan: produk tidak tampil di mana pun, termasuk di Produk Saya, tetapi tetap tersimpan untuk riwayat pesanan. Tidak ada hapus permanen. |
| PR-06 | Produk tampil di Beranda dan dihitung di Peta jika aktif, tidak diarsipkan, stoknya lebih dari 0, dan petaninya sudah mengisi lokasi pengambilan. Di Profil Toko, produk aktif dengan stok 0 tetap tampil berlabel "Habis" dan tidak dapat dimasukkan ke keranjang. |
| PR-07 | Stok berkurang saat pesanan dibuat dan dikembalikan saat pesanan ditolak atau dibatalkan. Petani dapat mengubah stok kapan saja. |
| PR-08 | Perubahan harga atau nama produk tidak memengaruhi pesanan yang sudah dibuat, karena nama dan harga disalin ke item pesanan. |

Daftar kategori (PR-03):

| Urutan | Kategori | Contoh |
| --- | --- | --- |
| 1 | Sayur Daun | bayam, kangkung, sawi |
| 2 | Sayur Buah | tomat, terong, timun |
| 3 | Umbi-umbian | wortel, kentang, singkong |
| 4 | Bumbu & Rempah | cabai, bawang, jahe |
| 5 | Kacang & Polong | buncis, kacang panjang |
| 6 | Jamur | jamur tiram, jamur kuping |
| 7 | Lainnya | produk yang tidak masuk kategori lain |

### 1.4 Keranjang

| Kode | Aturan |
| --- | --- |
| KR-01 | Keranjang disimpan di perangkat dan dipisah per akun. Untuk setiap item disimpan ID produk dan jumlah, ditambah salinan data tampilan: nama, foto utama, harga, satuan, stok, ID dan nama petani, serta waktu terakhir diperbarui. |
| KR-02 | Keranjang boleh berisi produk dari beberapa petani dan ditampilkan per kelompok petani. |
| KR-03 | Jumlah per item minimal 1 dan maksimal sebesar stok. Menambahkan produk yang sudah ada di keranjang akan menambah jumlahnya, tetap dibatasi stok. |
| KR-04 | Data keranjang disegarkan dari server hanya saat S13 atau S14 dibuka dan saat pengguna menarik layar ke bawah. |
| KR-05 | Hasil penyegaran diterapkan sesuai tabel di bawah. |
| KR-06 | Jika offline atau penyegaran gagal, keranjang menampilkan data tersimpan dengan keterangan "Harga per 12 Des, 08.15". Tombol Checkout nonaktif dengan pesan "Butuh koneksi internet untuk checkout". |
| KR-07 | Harga dan stok dicek sekali lagi oleh server saat pesanan dibuat (PS-02). |
| KR-08 | Item yang berhasil dipesan dihapus dari keranjang. |

Hasil penyegaran (KR-05):

| Kondisi di server | Yang dilakukan aplikasi |
| --- | --- |
| Harga berubah | Harga diganti dengan yang terbaru dan item diberi tanda "Harga diperbarui" |
| Jumlah di keranjang melebihi stok | Jumlah diturunkan ke sisa stok, dengan pesan "Stok tinggal N" |
| Stok 0 | Item berlabel "Habis" dan tidak ikut di-checkout |
| Produk dinonaktifkan, diarsipkan, atau tidak lagi dikembalikan server | Item berlabel "Tidak tersedia", tidak ikut di-checkout, dan ada tombol hapus |

### 1.5 Pesanan

| Kode | Aturan |
| --- | --- |
| PS-01 | Satu kali checkout membuat satu pesanan untuk setiap petani di keranjang. Semua pesanan dibuat dalam satu transaksi: berhasil semua atau tidak ada yang dibuat. |
| PS-02 | Saat pesanan dibuat, server memeriksa bahwa harga yang dikirim aplikasi sama dengan harga di server, stok cukup, dan produk masih aktif. Jika ada yang tidak sesuai, tidak ada pesanan yang dibuat dan server mengembalikan daftar perubahan. Aplikasi lalu memperbarui keranjang dan menampilkan dialog berisi perubahan dan total baru, misalnya "Harga bayam berubah dari Rp3.000 menjadi Rp4.000. Total baru Rp23.000." Tombol **Lanjutkan** mengirim ulang dengan data baru, tombol **Kembali ke Keranjang** membatalkan. |
| PS-03 | Setiap pesanan memiliki kode unik: `NYR-` diikuti 6 karakter huruf kapital dan angka, tanpa karakter yang mudah tertukar (0, O, 1, I, L). Contoh: `NYR-7K3Q2M`. Petani mencocokkan nama pembeli dan kode ini saat pengambilan. |
| PS-04 | Status dan perpindahannya mengikuti tabel status dan tabel transisi di bawah. Perpindahan lain ditolak oleh fungsi database. |
| PS-05 | Penolakan dan pembatalan wajib disertai alasan yang dipilih dari daftar. Jika memilih "Lainnya", alasan diketik (5–200 karakter). Alasan ditampilkan di Detail Pesanan. |
| PS-06 | Pembeli tidak memilih waktu pengambilan. Status "Siap diambil" berarti pembeli boleh datang dalam jam operasional lokasi pengambilan. |
| PS-07 | Saat status "Siap diambil", Detail Pesanan menampilkan "Ambil paling lambat [waktu siap + 24 jam]" sebagai informasi saja. Tidak ada pembatalan otomatis. Jika pembeli tidak datang, petani membatalkan secara manual dengan alasan "Pembeli tidak datang", dan stok kembali. |
| PS-08 | Pembeli dapat menulis catatan opsional untuk setiap pesanan saat checkout (maksimal 200 karakter), misalnya "Saya ambil sore". |
| PS-09 | Pembayaran tunai saat pengambilan. Aplikasi hanya mencatat total yang harus dibayar. |
| PS-10 | Perubahan status dilihat dengan membuka S15/S16 atau menarik layar ke bawah. Tidak ada notifikasi. |
| PS-11 | Tombol "Hubungi via WhatsApp" ada di S11 (pembeli ke petani) dan S16 (dua arah). Tombol membuka `https://wa.me/<nomor>` dengan nomor yang diubah dari format 08… ke 628…, beserta pesan awal. Contoh di S16: "Halo, saya menghubungi terkait pesanan NYR-7K3Q2M di Nyayur." Contoh di S11: "Halo, saya melihat toko Anda di Nyayur." |
| PS-12 | S15 dan S16 dipakai kedua peran. Pembeli melihat pesanan yang ia buat, petani melihat pesanan yang masuk. Tab **Aktif** berisi status Menunggu, Diterima, dan Siap diambil. Tab **Riwayat** berisi status Selesai, Ditolak, dan Dibatalkan. |

Status pesanan (PS-04):

| Label di aplikasi | Nilai di database | Arti |
| --- | --- | --- |
| Menunggu | `pending` | Pesanan baru, menunggu keputusan petani |
| Diterima | `accepted` | Petani menerima dan menyiapkan pesanan |
| Siap diambil | `ready` | Pembeli boleh datang mengambil |
| Selesai | `completed` | Pesanan sudah diambil dan dibayar |
| Ditolak | `rejected` | Petani menolak pesanan |
| Dibatalkan | `cancelled` | Pesanan dibatalkan oleh pembeli atau petani |

Transisi status (PS-04):

| Dari | Ke | Oleh | Alasan wajib | Stok |
| --- | --- | --- | --- | --- |
| Menunggu | Diterima | Petani | Tidak | Tetap |
| Menunggu | Ditolak | Petani | Ya | Dikembalikan |
| Menunggu | Dibatalkan | Pembeli | Ya | Dikembalikan |
| Diterima | Siap diambil | Petani | Tidak | Tetap |
| Diterima | Dibatalkan | Petani | Ya | Dikembalikan |
| Siap diambil | Selesai | Petani | Tidak | Tetap |
| Siap diambil | Dibatalkan | Petani | Ya | Dikembalikan |

```mermaid
stateDiagram-v2
    state "Siap diambil" as Siap
    [*] --> Menunggu: pembeli checkout
    Menunggu --> Diterima: petani menerima
    Menunggu --> Ditolak: petani menolak
    Menunggu --> Dibatalkan: pembeli membatalkan
    Diterima --> Siap: petani menandai siap
    Diterima --> Dibatalkan: petani membatalkan
    Siap --> Selesai: petani menandai selesai
    Siap --> Dibatalkan: petani membatalkan
    Selesai --> [*]
    Ditolak --> [*]
    Dibatalkan --> [*]
```

Pilihan alasan (PS-05):

| Pihak | Pilihan |
| --- | --- |
| Petani (menolak) | Stok habis atau tidak cukup · Tidak bisa melayani · Lainnya |
| Petani (membatalkan) | Stok habis atau tidak cukup · Tidak bisa melayani · Pembeli tidak datang · Lainnya |
| Pembeli (membatalkan) | Salah pesan · Tidak jadi membeli · Lainnya |

## 2. Spesifikasi Screen

Ketentuan yang berlaku untuk semua screen:

- **Memuat:** daftar dan grid (S05, S09, S11, S15) serta halaman detail (S03, S07, S10, S16) memakai skeleton (bagian 3.6); tombol aksi memakai indikator putar kecil di dalam tombol; peta (S08, S12) memakai indikator biasa. Tombol aksi dikunci selama proses berjalan agar tidak terkirim dua kali.
- **Kosong:** pesan yang menjelaskan keadaan, dan tombol aksi bila ada langkah berikutnya.
- **Gagal koneksi:** pesan "Tidak ada koneksi internet" atau "Gagal memuat data" dengan tombol **Coba lagi**.
- **Validasi form:** pesan kesalahan dalam Bahasa Indonesia di bawah field yang bermasalah. Isian tidak hilang ketika penyimpanan gagal.
- Keluar dari form yang memiliki perubahan belum disimpan memunculkan dialog "Buang perubahan?".

### Navigasi

Setelah masuk, setiap peran memakai bottom navigation yang berbeda.

| Peran | Tab |
| --- | --- |
| Pembeli | Beranda (S09) · Peta (S12) · Keranjang (S13, dengan jumlah item) · Pesanan (S15) · Akun (S03) |
| Petani | Produk Saya (S05) · Pesanan (S15) · Lokasi (S08) · Akun (S03) |

Pengalihan otomatis:

- Belum masuk → S01.
- Petani yang belum mengisi lokasi pengambilan → S08 setelah daftar atau masuk.
- Pengguna tidak dapat membuka screen milik peran lain.

### Modul 1. Akun & Profil

#### S01 Login

- **Tujuan:** masuk dengan akun yang sudah terdaftar.
- **Elemen:** logo, field email, field password dengan tombol lihat/sembunyikan, tombol **Masuk**, tautan "Belum punya akun? Daftar".
- **Aksi:** setelah berhasil masuk, profil dimuat lalu pengguna diarahkan sesuai peran: pembeli ke S09, petani ke S05 (atau ke S08 jika lokasi pengambilan belum diisi).
- **Validasi:** email wajib dan formatnya valid; password wajib. Kesalahan dari server ditampilkan sebagai "Email atau password salah".
- **Kondisi:** memproses; gagal koneksi.

#### S02 Register

- **Tujuan:** membuat akun baru dengan peran petani atau pembeli.
- **Elemen:** pilihan peran (Petani/Pembeli), nama, nomor HP, email, password, konfirmasi password, tombol **Daftar**, tautan ke S01.
- **Aksi:** setelah berhasil, akun dan profil dibuat, pengguna langsung masuk, lalu petani diarahkan ke S08 dan pembeli ke S09.
- **Validasi:** peran wajib dipilih; nama 3–50 karakter; nomor HP diawali 08 dan terdiri dari 10–13 digit angka; email valid dan belum terdaftar ("Email sudah terdaftar"); password minimal 8 karakter; konfirmasi password sama dengan password.
- **Kondisi:** memproses; gagal koneksi.

#### S03 Akun Saya

- **Tujuan:** melihat ringkasan akun dan mengakses pengaturan.
- **Elemen:** foto profil (atau inisial nama), nama, label peran, email, nomor HP; untuk petani juga patokan lokasi pengambilan. Menu: **Edit Profil**, **Tentang Aplikasi**, **Keluar**.
- **Aksi:** Keluar menampilkan dialog konfirmasi, lalu menghapus sesi dan cache keranjang (AK-06) dan membuka S01.
- **Kondisi:** memuat profil; gagal koneksi.

#### S04 Edit Profil

- **Tujuan:** mengubah data profil.
- **Elemen:** foto profil (khusus petani, opsional, dari kamera atau galeri), nama, nomor HP, deskripsi toko (khusus petani, opsional), tombol **Simpan**. Email dan peran ditampilkan tetapi tidak dapat diubah.
- **Aksi:** Simpan, lalu kembali ke S03 dengan pesan "Profil disimpan".
- **Validasi:** nama 3–50 karakter; nomor HP diawali 08, 10–13 digit; deskripsi maksimal 300 karakter.
- **Kondisi:** memuat data awal; menyimpan; gagal unggah foto atau gagal simpan.

### Modul 2. Produk Petani

#### S05 Produk Saya

- **Tujuan:** melihat dan mengelola semua produk milik petani.
- **Elemen:** banner jika lokasi pengambilan belum diisi ("Produkmu belum tampil di katalog. Isi lokasi pengambilan." dengan tombol ke S08); chip filter Semua/Aktif/Nonaktif/Habis; daftar kartu produk (foto utama, nama, harga per satuan, stok, badge status); tombol tambah (FAB).
- **Aksi:** ketuk kartu untuk membuka S07; FAB membuka S06 dalam mode tambah; tarik layar untuk memuat ulang.
- **Kondisi:** memuat; kosong "Belum ada produk. Tambahkan produk pertamamu." dengan tombol tambah; gagal koneksi.

#### S06 Form Tambah/Edit Produk

- **Tujuan:** menambah produk baru atau mengubah produk yang ada.
- **Elemen:** 1–3 foto (tambah dari kamera atau galeri, hapus, foto pertama menjadi foto utama), nama, kategori, harga, satuan, isi per satuan (opsional), stok, deskripsi (opsional), saklar **Aktif**, tombol **Simpan**.
- **Aksi:** Simpan mengunggah foto baru, menghapus foto yang dibuang dari Storage, menyimpan data, lalu kembali ke screen sebelumnya.
- **Validasi:** minimal 1 dan maksimal 3 foto; nama 3–50 karakter; kategori wajib; harga Rp100–Rp10.000.000; satuan wajib; isi per satuan maksimal 30 karakter; stok 0–9.999; deskripsi maksimal 500 karakter.
- **Kondisi:** memuat data (mode edit); menyimpan dengan indikator progres; gagal unggah atau simpan. Jika izin kamera ditolak, tampil pesan dan pilihan mengambil dari galeri.

#### S07 Detail Produk Saya

- **Tujuan:** melihat satu produk dan melakukan perubahan cepat.
- **Elemen:** galeri foto, nama, kategori, harga per satuan, isi per satuan, stok, deskripsi, badge status; pengubah stok cepat (tombol − dan +, isian langsung, tombol **Simpan stok**); saklar **Aktif**; tombol **Edit** dan **Arsipkan**.
- **Aksi:** Edit membuka S06; Arsipkan menampilkan dialog "Produk tidak akan tampil lagi, tetapi tetap tercatat di riwayat pesanan", lalu kembali ke S05.
- **Validasi:** stok bilangan bulat 0–9.999.
- **Kondisi:** memuat; gagal koneksi; produk tidak ditemukan (sudah diarsipkan) menampilkan pesan lalu kembali ke S05.

#### S08 Lokasi Pengambilan

- **Tujuan:** mengatur satu-satunya lokasi pengambilan petani (LK-01).
- **Elemen:** peta dengan pin, tombol **Lokasi saya**, field patokan/alamat, field jam operasional (contoh isian "Setiap hari 07.00–17.00"), tombol **Simpan**, atribusi OpenStreetMap.
- **Aksi:** ketuk atau geser pin untuk memindahkan lokasi; Lokasi saya memindahkan pin ke posisi GPS; Simpan.
- **Posisi awal peta:** lokasi yang sudah tersimpan; jika belum ada, posisi GPS; jika GPS tidak tersedia, tampilan seluruh Indonesia dan petani memilih secara manual.
- **Validasi:** pin wajib dipasang; patokan 5–200 karakter; jam operasional 3–100 karakter.
- **Kondisi:** memuat lokasi tersimpan; ubin peta gagal dimuat ("Peta gagal dimuat" dengan tombol Coba lagi); gagal simpan.

### Modul 3. Katalog Pembeli

#### S09 Beranda Katalog

- **Tujuan:** menemukan produk dari petani terdekat.
- **Elemen:** kolom pencarian, chip kategori (Semua dan 7 kategori), banner GPS jika lokasi tidak tersedia (LK-06), grid kartu produk berisi foto, nama, harga per satuan, nama petani, dan label jarak. Grid 2 kolom di potret dan 3–4 kolom di lanskap.
- **Aksi:** mengetik di pencarian (mencari nama produk, jeda 400 ms setelah berhenti mengetik); memilih satu kategori; scroll ke bawah untuk memuat 20 produk berikutnya; tarik layar untuk memuat ulang; ketuk kartu untuk membuka S10.
- **Urutan:** dari jarak terdekat jika GPS tersedia, dari produk terbaru jika tidak.
- **Kondisi:** memuat (skeleton); kosong "Belum ada sayur yang tersedia"; hasil pencarian kosong "Tidak ada hasil untuk '…'" dengan tombol hapus pencarian dan filter; gagal koneksi.

#### S10 Detail Produk

- **Tujuan:** melihat detail produk dan memasukkannya ke keranjang.
- **Elemen:** galeri foto yang dapat digeser, nama, kategori, harga per satuan, isi per satuan, stok tersedia, deskripsi, kartu petani (foto, nama, jarak) yang membuka S11, pengatur jumlah, tombol **Tambah ke Keranjang**, ikon keranjang dengan jumlah item.
- **Aksi:** Tambah ke Keranjang menampilkan snackbar "Ditambahkan ke keranjang" dengan aksi **Lihat**. Jika produk sudah ada di keranjang, jumlahnya ditambahkan.
- **Validasi:** jumlah 1 sampai sisa stok dikurangi jumlah yang sudah ada di keranjang. Jika sudah mencapai stok, tampil "Jumlah di keranjang sudah mencapai stok".
- **Kondisi:** memuat; gagal koneksi; produk tidak tersedia lagi; stok 0 menampilkan label "Habis" dan tombol nonaktif.

#### S11 Profil Toko Petani

- **Tujuan:** melihat petani, lokasi pengambilannya, dan semua produknya.
- **Elemen:** foto dan nama petani, deskripsi toko, jarak, lokasi pengambilan (patokan, jam operasional, peta kecil dengan pin), tombol **Hubungi via WhatsApp** (PS-11), grid produk petani. Produk dengan stok 0 berlabel "Habis".
- **Aksi:** tombol WhatsApp membuka WhatsApp; ketuk produk untuk membuka S10; tarik layar untuk memuat ulang.
- **Kondisi:** memuat; kosong "Petani ini belum punya produk"; gagal koneksi.

#### S12 Peta Petani Terdekat

- **Tujuan:** melihat sebaran petani di sekitar pembeli.
- **Elemen:** peta layar penuh, penanda posisi pembeli, pin untuk setiap petani yang memiliki minimal satu produk tersedia, tombol **Lokasi saya**, banner GPS jika lokasi tidak tersedia, kartu ringkas saat pin diketuk (foto, nama, jarak, jumlah produk tersedia, tombol **Lihat Toko**), atribusi OpenStreetMap.
- **Posisi awal:** berpusat di posisi pembeli. Jika GPS tidak tersedia, peta menyesuaikan agar semua pin terlihat.
- **Aksi:** ketuk pin untuk menampilkan kartu; Lihat Toko membuka S11.
- **Kondisi:** memuat; kosong "Belum ada petani dengan produk tersedia"; gagal memuat data atau ubin peta.

### Modul 4. Pesanan

#### S13 Keranjang

- **Tujuan:** meninjau produk yang akan dibeli beserta perkiraan totalnya.
- **Elemen:** item dikelompokkan per petani (nama petani dan jarak). Setiap item berisi foto, nama, harga per satuan, pengatur jumlah, subtotal, tombol hapus, dan label "Harga diperbarui", "Habis", atau "Tidak tersedia" bila berlaku (KR-05). Di bawah: keterangan "Harga per …" saat offline (KR-06), total keseluruhan, tombol **Checkout**.
- **Aksi:** mengubah jumlah; menghapus item; menghapus semua item yang tidak tersedia; Checkout membuka S14; tarik layar untuk menyegarkan.
- **Validasi:** jumlah 1 sampai stok.
- **Kondisi:** menyegarkan (data tersimpan tetap tampil dengan indikator kecil); kosong "Keranjang masih kosong" dengan tombol **Mulai belanja**; gagal menyegarkan (data tersimpan tetap tampil dan Checkout nonaktif).

#### S14 Checkout

- **Tujuan:** memeriksa dan membuat pesanan.
- **Elemen:** satu bagian untuk setiap petani, yang masing-masing akan menjadi satu pesanan: nama petani, lokasi pengambilan (patokan, jam operasional, jarak), daftar item, subtotal, dan kolom catatan opsional. Di bawah: keterangan "Akan dibuat N pesanan terpisah, satu untuk setiap petani", keterangan "Pembayaran tunai saat mengambil", total keseluruhan, tombol **Buat Pesanan**.
- **Aksi:** Buat Pesanan memanggil fungsi pembuat pesanan (PS-01, PS-02). Jika berhasil, item dihapus dari keranjang, lalu tampil ringkasan kode pesanan dengan tombol **Lihat Pesanan** ke S15. Jika harga atau stok berubah, tampil dialog sesuai PS-02.
- **Validasi:** catatan maksimal 200 karakter. Item yang tidak tersedia dikeluarkan otomatis dan pembeli diberi tahu.
- **Kondisi:** menyegarkan data saat dibuka; mengirim (tombol dikunci); gagal koneksi (keranjang tetap utuh).

#### S15 Daftar Pesanan

- **Tujuan:** melihat pesanan yang dibuat (pembeli) atau pesanan yang masuk (petani).
- **Elemen:** tab **Aktif** dan **Riwayat** (PS-12); kartu pesanan berisi kode, nama pihak lain (nama petani untuk pembeli, nama pembeli untuk petani), jumlah item, total, badge status, dan waktu dibuat. Diurutkan dari yang terbaru.
- **Aksi:** tarik layar untuk memuat ulang; scroll untuk memuat 20 pesanan berikutnya; ketuk kartu untuk membuka S16. Data dimuat ulang setiap kali screen dibuka kembali.
- **Kondisi:** memuat; kosong "Belum ada pesanan aktif" atau "Belum ada riwayat pesanan" (untuk pembeli disertai tombol **Mulai belanja**); gagal koneksi.

#### S16 Detail Pesanan

- **Tujuan:** melihat isi pesanan dan menjalankan aksi sesuai peran dan status.
- **Elemen:**
  - Kode pesanan berukuran besar agar mudah dibacakan.
  - Badge status dan linimasa: waktu dibuat, diterima, siap diambil, serta selesai, ditolak, atau dibatalkan.
  - Pihak lain: nama dan tombol **Hubungi via WhatsApp** (PS-11).
  - Lokasi pengambilan: patokan, jam operasional, peta kecil, dan jarak.
  - Item: nama, jumlah, harga saat dipesan, dan subtotal.
  - Total dengan keterangan "Bayar tunai RpX saat mengambil".
  - Catatan pembeli, alasan penolakan atau pembatalan, dan batas ambil saat status Siap diambil (PS-07).
- **Aksi per peran dan status:**

  | Status | Petani | Pembeli |
  | --- | --- | --- |
  | Menunggu | Terima · Tolak | Batalkan |
  | Diterima | Tandai siap diambil · Batalkan | – |
  | Siap diambil | Tandai selesai · Batalkan | – |
  | Selesai, Ditolak, Dibatalkan | – | – |

  Setiap aksi didahului dialog konfirmasi. Tolak dan Batalkan meminta pilihan alasan (PS-05).
- **Validasi:** alasan wajib dipilih; alasan "Lainnya" 5–200 karakter.
- **Kondisi:** memuat; gagal koneksi. Jika status sudah berubah sebelum aksi dijalankan (misalnya pembeli membatalkan saat petani menekan Terima), tampil pesan "Status pesanan sudah berubah" dan data dimuat ulang.

### Screen tambahan (tidak dihitung)

- **Splash:** logo; memeriksa sesi dan memuat profil, lalu mengarahkan sesuai [aturan navigasi](#navigasi). Jika gagal koneksi, tampil pesan dan tombol Coba lagi.
- **Tentang Aplikasi:** nama dan versi aplikasi, deskripsi singkat, serta nama dan NIM seluruh anggota tim. Dibuka dari S03.

## 3. Desain

Tema warna sayuran dengan Material 3, mode terang saja.

### 3.1 Warna

`ColorScheme.fromSeed(seedColor: #2E7D32)`, lalu `copyWith` untuk warna berikut:

| Peran warna | Hex | Asosiasi |
| --- | --- | --- |
| `primary` | `#2E7D32` | Hijau daun |
| `tertiary` | `#E65100` | Wortel |
| `error` | `#C62828` | Tomat |
| `surface` | `#FFFFFF` | Putih |
| Latar aplikasi (`scaffoldBackgroundColor`) | `#FAF8F2` | Krem karung |

```dart
// lib/core/theme/app_theme.dart
final colorScheme = ColorScheme.fromSeed(seedColor: AppColors.leafGreen).copyWith(
  primary: AppColors.leafGreen,
  tertiary: AppColors.carrot,
  error: AppColors.tomato,
  surface: AppColors.surface,
);

final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: colorScheme,
  scaffoldBackgroundColor: AppColors.sackCream,
  fontFamily: 'PlusJakartaSans',
);
```

### 3.2 Badge status pesanan

Badge memakai latar pucat dan teks gelap dari warna yang sama.

| Status | Warna | Latar | Teks |
| --- | --- | --- | --- |
| Menunggu | Jagung | `#FFF4D6` | `#7A5600` |
| Diterima | Terong | `#F3E5F5` | `#4A148C` |
| Siap diambil | Wortel | `#FFF3E0` | `#BF360C` |
| Selesai | Hijau | `#E8F5E9` | `#1B5E20` |
| Ditolak, Dibatalkan | Tomat | `#FFEBEE` | `#B71C1C` |

Semua warna di 3.1 dan 3.2 didefinisikan di satu tempat, `lib/core/theme/app_colors.dart`. Badge digambar oleh komponen bersama `StatusBadge` di `lib/core/widgets/`, sehingga screen fitur cukup memanggil `StatusBadge(status)`.

### 3.3 Font

- Plus Jakarta Sans, regular (400) dan semibold (600), disimpan sebagai file `.ttf` di `assets/fonts/` dan didaftarkan di `pubspec.yaml`. Font tidak diunduh saat aplikasi berjalan.
- File lisensi font (SIL Open Font License) disertakan di folder yang sama.

```yaml
flutter:
  fonts:
    - family: PlusJakartaSans
      fonts:
        - asset: assets/fonts/PlusJakartaSans-Regular.ttf
        - asset: assets/fonts/PlusJakartaSans-SemiBold.ttf
          weight: 600
```

### 3.4 Bentuk dan jarak

- Sudut kartu dan tombol: 12, diatur sekali di tema kartu dan tema tombol.
- Jarak antar-elemen kelipatan 8 (8, 16, 24, 32), disediakan sebagai konstanta di `lib/core/theme/`.

### 3.5 Aturan pemakaian

- Semua warna dan gaya teks diambil dari `Theme.of(context)` (`colorScheme`, `textTheme`) dan dari komponen bersama di `lib/core/widgets/`.
- Dilarang menulis `Color(0xFF...)` atau `TextStyle` dengan warna langsung di screen fitur (`lib/features/`). Kalau butuh warna atau gaya baru, tambahkan di `lib/core/theme/` atau di komponen bersama.
- Pemeriksaan cepat sebelum merge: pencarian `Color(0x` di `lib/features/` harus tidak menemukan apa pun.

### 3.6 Komponen bersama, format, dan tata letak

- Komponen bersama di `lib/core/widgets/`: kartu produk, badge status pesanan, tampilan memuat, tampilan kosong, tampilan gagal dengan tombol Coba lagi, dialog konfirmasi, teks harga, dan teks jarak.
- Komponen skeleton untuk kondisi memuat (bagian 2), juga di `lib/core/widgets/`: `SkeletonBox` (kotak abu-abu dari `colorScheme` dengan animasi denyut pelan, tanpa paket tambahan), `SkeletonList` (daftar, S05 dan S15), `SkeletonGrid` (grid, S09 dan S11), dan `SkeletonDetail` (halaman detail, S03, S07, S10, dan S16).
- Seluruh teks memakai Bahasa Indonesia. Format harga "Rp12.000", format waktu "12 Des 2026, 08.15" (locale `id_ID`).
- Semua screen mendukung potret dan lanskap tanpa RenderFlex overflow, diuji pada layar 360×640 dp di kedua orientasi, termasuk saat keyboard terbuka. Form dibungkus area yang dapat di-scroll, grid menyesuaikan lebar layar (2 kolom di potret, 3–4 di lanskap), dan teks panjang dipotong dengan elipsis.

## 4. Rancangan Teknis

### 4.1 Arsitektur dan struktur folder

Arsitektur **Screen → Provider → Repository**:

- **Screen** hanya menampilkan state dan meneruskan aksi pengguna.
- **Provider** (`ChangeNotifier`) menyimpan state dan memanggil repository.
- **Repository** adalah satu-satunya lapisan yang mengakses Supabase atau `shared_preferences`.

```text
lib/
├── main.dart
├── core/
│   ├── config/      # pembacaan env, konstanta
│   ├── theme/       # tema Material 3, warna, jarak (bagian 3)
│   ├── router/      # go_router, pengalihan berdasarkan sesi dan peran
│   ├── services/    # lokasi (GPS)
│   ├── utils/       # format Rupiah, format jarak, nomor WhatsApp, validator
│   └── widgets/     # komponen bersama
└── features/
    ├── account/          # Modul 1: S01–S04, Splash, Tentang Aplikasi
    ├── farmer_products/  # Modul 2: S05–S08
    ├── catalog/          # Modul 3: S09–S12
    └── orders/           # Modul 4: S13–S16
```

Setiap folder fitur berisi `screens/`, `providers/`, `repositories/`, dan `models/`.

### 4.2 Paket yang direncanakan

`provider`, `supabase_flutter`, `go_router`, `flutter_map`, `latlong2`, `geolocator`, `image_picker`, `shared_preferences`, `url_launcher`, `intl`, `flutter_localizations` (dari SDK Flutter, agar teks bawaan Material berbahasa Indonesia), `uuid` (untuk membuat ID produk sebelum mengunggah foto).

Karena keranjang hanya disegarkan saat S13/S14 dibuka dan saat layar ditarik (KR-04), tidak ada paket pendeteksi koneksi. Keadaan offline dikenali dari permintaan ke server yang gagal (KR-06). Font disimpan sebagai aset (bagian 3.3), bukan diunduh lewat paket.

### 4.3 Model data

Tipe enum: `user_role` (`farmer`, `buyer`), `product_unit` (`kg`, `ikat`, `buah`, `pack`), `order_status` (`pending`, `accepted`, `ready`, `completed`, `rejected`, `cancelled`).

**profiles**: satu baris per akun.

| Kolom | Tipe | Keterangan |
| --- | --- | --- |
| `id` | uuid, PK | Sama dengan `auth.users.id` |
| `role` | `user_role` | Tidak dapat diubah |
| `full_name` | text | |
| `phone` | text | Format 08… |
| `avatar_path` | text, null | Path di Storage (petani) |
| `bio` | text, null | Deskripsi toko (petani) |
| `created_at`, `updated_at` | timestamptz | |

**pickup_locations**: satu baris per petani.

| Kolom | Tipe | Keterangan |
| --- | --- | --- |
| `farmer_id` | uuid, PK, FK → profiles | |
| `lat`, `lng` | double precision | |
| `landmark` | text | Patokan atau alamat |
| `opening_hours` | text | Jam operasional |
| `updated_at` | timestamptz | |

**categories**: diisi lewat SQL seed (PR-03).

| Kolom | Tipe |
| --- | --- |
| `id` | smallint, PK |
| `name` | text |
| `sort_order` | smallint |

**products**

| Kolom | Tipe | Keterangan |
| --- | --- | --- |
| `id` | uuid, PK | |
| `farmer_id` | uuid, FK → profiles | |
| `category_id` | smallint, FK → categories | |
| `name` | text | |
| `description` | text, null | |
| `price` | integer | Rupiah, lebih dari 0 |
| `unit` | `product_unit` | |
| `unit_note` | text, null | Isi per satuan |
| `stock` | integer | Tidak boleh negatif |
| `photo_paths` | text[] | 1–3 path di Storage |
| `is_active` | boolean | Bawaan `true` |
| `archived_at` | timestamptz, null | Terisi berarti diarsipkan |
| `created_at`, `updated_at` | timestamptz | |

**orders**

| Kolom | Tipe | Keterangan |
| --- | --- | --- |
| `id` | uuid, PK | |
| `code` | text, unik | PS-03 |
| `buyer_id` | uuid, FK → profiles | |
| `farmer_id` | uuid, FK → profiles | |
| `status` | `order_status` | Bawaan `pending` |
| `note` | text, null | Catatan pembeli |
| `total` | integer | Rupiah |
| `reason` | text, null | Alasan penolakan atau pembatalan |
| `cancelled_by` | `user_role`, null | Pihak yang membatalkan |
| `created_at` | timestamptz | |
| `accepted_at`, `ready_at`, `completed_at`, `cancelled_at` | timestamptz, null | `cancelled_at` juga dipakai untuk status ditolak |

Lokasi pengambilan tidak disalin ke pesanan. Detail Pesanan selalu menampilkan lokasi terbaru petani.

**order_items**

| Kolom | Tipe | Keterangan |
| --- | --- | --- |
| `id` | uuid, PK | |
| `order_id` | uuid, FK → orders | |
| `product_id` | uuid, FK → products | |
| `product_name` | text | Salinan saat dipesan |
| `unit` | `product_unit` | Salinan saat dipesan |
| `price` | integer | Salinan saat dipesan |
| `quantity` | integer | Lebih dari 0 |
| `subtotal` | integer | |

Relasi ke `auth.users`, `profiles`, `products`, dan `orders` memakai `ON DELETE CASCADE` agar tidak ada data yang tertinggal tanpa pemilik jika sebuah akun dihapus. Akibatnya, menghapus akun ikut menghapus produk dan pesanannya, termasuk dari riwayat pihak lain, sehingga akun uji dan akun yang datanya dipakai untuk demo tidak dihapus (AK-07).

### 4.4 Fungsi dan trigger database

| Nama | Jenis | Tugas |
| --- | --- | --- |
| `handle_new_user` | Trigger setelah insert `auth.users` | Membuat baris `profiles` dari data pendaftaran (peran, nama, nomor HP). Jika peran tidak ada di data pendaftaran (misalnya akun dibuat lewat Dashboard), pembuatan profil dilewati dan pembuatan akun tetap berhasil |
| `prevent_role_change` | Trigger sebelum update `profiles` | Menolak perubahan kolom `role` |
| `get_catalog(lat, lng, search, category_id, limit, offset)` | RPC | Mengembalikan produk yang memenuhi PR-06 beserta data petani dan jarak; urut jarak, atau terbaru jika `lat`/`lng` kosong |
| `get_farmer_map(lat, lng)` | RPC | Mengembalikan petani yang memiliki lokasi dan minimal satu produk tersedia, beserta jumlah produk dan jarak |
| `place_orders(items, notes)` | RPC | Menjalankan PS-01 dan PS-02: mengunci baris produk, memeriksa harga dan stok, mengurangi stok, membuat pesanan per petani beserta kodenya; atau mengembalikan daftar perubahan |
| `update_order_status(order_id, status, reason)` | RPC | Menjalankan PS-04 dan PS-05: memeriksa peran dan transisi, mengisi waktu status, mengembalikan stok saat ditolak atau dibatalkan |

- Jarak di fungsi database dihitung dengan rumus Haversine di SQL, tanpa PostGIS. Jarak ke satu petani saja (S10, S11, S13, S14, S16) boleh dihitung di aplikasi dengan rumus yang sama.
- Fungsi yang berjalan sebagai `SECURITY DEFINER` wajib memeriksa `auth.uid()` sendiri dan menetapkan `search_path`.

#### 4.4.1 Kontrak fungsi

Kontrak ini dipakai T06, T16, T19, T21, dan T23. RPC dipanggil dengan `supabase.rpc('<nama>', params: {...})` memakai nama parameter persis seperti di bawah. Pesan dari `raise exception` sampai ke aplikasi sebagai `PostgrestException.message`.

**Metadata pendaftaran (`handle_new_user`).** `signUp` mengirim `data: {'role': 'farmer' atau 'buyer', 'full_name': <nama>, 'phone': <nomor 08…>}`. Nilai yang tidak lolos CHECK `profiles` (nama 3–50 karakter, nomor HP diawali 08 dengan 10–13 digit) membuat pendaftaran gagal.

**`get_catalog(lat, lng, search, category_id, limit, offset)`**

- Keenam parameter selalu dikirim. `lat`, `lng`, `search`, dan `category_id` boleh `null`; `limit` 20 dan `offset` kelipatan 20 untuk memuat bertahap.
- `search` dicocokkan dengan nama produk yang mengandung teks tersebut, tanpa membedakan huruf besar dan kecil.
- Kolom hasil: `id`, `farmer_id`, `farmer_name`, `farmer_avatar_path`, `farmer_lat`, `farmer_lng`, `name`, `price`, `unit`, `unit_note`, `stock`, `photo_paths`, `created_at`, `distance_km`.
- `distance_km` adalah jarak dalam km, `null` jika `lat` atau `lng` kosong. Urutan: jarak terdekat, atau produk terbaru jika tanpa GPS.

**`get_farmer_map(lat, lng)`**

- `lat` dan `lng` boleh `null`.
- Kolom hasil: `farmer_id`, `farmer_name`, `farmer_avatar_path`, `farmer_lat`, `farmer_lng`, `product_count` (jumlah produk tersedia), `distance_km` (km, `null` tanpa GPS).

**`place_orders(items, notes)`**

Masukan:

```json
{
  "items": [{ "product_id": "<uuid>", "quantity": 2, "price": 3000 }],
  "notes": { "<farmer_id>": "Saya ambil sore" }
}
```

`price` adalah harga yang dilihat pembeli di keranjang. Setiap `product_id` hanya boleh muncul sekali. Petani tanpa catatan tidak perlu dicantumkan di `notes`; catatan lebih dari 200 karakter ditolak database.

Hasil jika berhasil, satu pesanan per petani:

```json
{ "orders": [{ "id": "<uuid>", "code": "NYR-7K3Q2M", "farmer_id": "<uuid>", "total": 6000 }] }
```

Hasil jika ada perubahan (PS-02). Tidak ada pesanan yang dibuat, dan hanya item yang berubah yang dicantumkan dengan nilai terbaru di server:

```json
{ "changes": [{ "product_id": "<uuid>", "name": "Bayam Hijau", "price": 4000, "stock": 1, "available": true }] }
```

`available` bernilai `false` jika produk dinonaktifkan, diarsipkan, atau tidak ditemukan; untuk produk yang tidak ditemukan, `name`, `price`, dan `stock` bernilai `null`. Pesan error: "Hanya pembeli yang dapat membuat pesanan" dan "Produk yang sama dikirim lebih dari sekali".

**`update_order_status(order_id, status, reason)`**

- `status` berisi nilai database tujuan (`accepted`, `ready`, `completed`, `rejected`, atau `cancelled`). Fungsi tidak mengembalikan nilai; aplikasi memuat ulang detail pesanan.
- `reason` wajib untuk `rejected` dan `cancelled`: teks pilihan PS-05 apa adanya, atau teks yang diketik untuk "Lainnya" (5–200 karakter). Untuk status lain `reason` diabaikan dan boleh `null`.
- Pihak yang menjalankan ditentukan dari posisi pengguna pada pesanan itu (pembeli atau petani), lalu dicocokkan dengan tabel transisi PS-04.

| Pesan error | Penyebab |
| --- | --- |
| Pesanan tidak ditemukan | Pesanan tidak ada, atau pengguna bukan pembeli maupun petani pesanan itu |
| Status pesanan sudah berubah | Transisi tidak ada di tabel PS-04 untuk pihak tersebut, termasuk karena status sudah diubah pihak lain |
| Alasan wajib diisi | `rejected` atau `cancelled` tanpa alasan |

### 4.5 Row Level Security dan Storage

| Tabel | Baca | Tulis |
| --- | --- | --- |
| `profiles` | Diri sendiri; baris petani oleh semua pengguna yang sudah masuk; baris pembeli oleh petani yang memiliki pesanan dengannya | Update baris sendiri (kecuali `role`); insert hanya lewat trigger |
| `pickup_locations` | Semua pengguna yang sudah masuk | Insert dan update oleh petani pemilik |
| `categories` | Semua pengguna yang sudah masuk | Tidak ada (lewat SQL) |
| `products` | Produk aktif dan tidak diarsipkan oleh semua pengguna yang sudah masuk; semua produk milik sendiri oleh petani | Insert dan update oleh petani pemilik; tidak ada delete |
| `orders` | Pembeli atau petani pada pesanan tersebut | Tidak ada tulis langsung; hanya lewat `place_orders` dan `update_order_status` |
| `order_items` | Pihak pada pesanan induknya | Tidak ada tulis langsung |

| Bucket | Isi dan path | Baca | Tulis |
| --- | --- | --- | --- |
| `product-photos` | `<farmer_id>/<product_id>/<nama-file>.jpg` | Publik | Hanya pemilik folder `<farmer_id>` |
| `avatars` | `<user_id>/<nama-file>.jpg` | Publik | Hanya pemilik folder `<user_id>` |

### 4.6 Hak akses (GRANT)

Ini project Supabase baru, jadi hak akses tabel untuk role `authenticated` tidak boleh diandalkan dari pengaturan bawaan. Migrasi wajib menyertakan GRANT eksplisit yang sejalan dengan tabel RLS di 4.5. GRANT menentukan operasi apa yang boleh dicoba, lalu RLS menentukan baris mana yang boleh disentuh.

| Objek | `authenticated` | `anon` |
| --- | --- | --- |
| `profiles` | `SELECT`; `UPDATE` hanya kolom `full_name`, `phone`, `avatar_path`, `bio`, `updated_at` | Tidak ada |
| `pickup_locations` | `SELECT`, `INSERT`, `UPDATE` | Tidak ada |
| `categories` | `SELECT` | Tidak ada |
| `products` | `SELECT`, `INSERT`, `UPDATE` | Tidak ada |
| `orders` | `SELECT` | Tidak ada |
| `order_items` | `SELECT` | Tidak ada |
| Fungsi `get_catalog`, `get_farmer_map`, `place_orders`, `update_order_status` | `EXECUTE` | Tidak ada |
| Fungsi trigger `handle_new_user`, `prevent_role_change` | Tidak ada | Tidak ada |

- Role `anon` tidak diberi hak tulis apa pun. Karena semua data hanya dibuka setelah masuk, `anon` juga tidak diberi hak baca. Migrasi mencabut semua hak `anon` secara eksplisit.
- Tidak ada `DELETE` untuk `authenticated` di tabel mana pun (PR-05; pesanan hanya berubah status).
- Postgres memberi `EXECUTE` fungsi kepada `PUBLIC` secara bawaan, jadi migrasi mencabutnya dulu sebelum memberi `EXECUTE` ke `authenticated`.

```sql
revoke all on all tables in schema public from anon;
grant usage on schema public to authenticated;

grant select on public.categories, public.orders, public.order_items to authenticated;
grant select, insert, update on public.pickup_locations, public.products to authenticated;
grant select on public.profiles to authenticated;
grant update (full_name, phone, avatar_path, bio, updated_at) on public.profiles to authenticated;

revoke execute on function public.place_orders(jsonb, jsonb) from public, anon;
grant execute on function public.place_orders(jsonb, jsonb) to authenticated;
-- ulangi pola revoke/grant yang sama untuk get_catalog, get_farmer_map, update_order_status
```

### 4.7 Konfigurasi dan data

- **Supabase Auth:** provider Email aktif, opsi **Confirm email** dimatikan (AK-01).
- **Env:** file env disimpan di luar folder repository, satu tingkat di atasnya, di `..\nyayur.env`, dengan format `KEY=VALUE`:

  ```text
  SUPABASE_URL=https://<project-ref>.supabase.co
  SUPABASE_ANON_KEY=<anon key project>
  ```

  Aplikasi dijalankan dengan `flutter run --dart-define-from-file=..\nyayur.env` (di macOS/Linux: `../nyayur.env`). Nilainya dibaca di `lib/core/config/` dengan `String.fromEnvironment('SUPABASE_URL')` dan `String.fromEnvironment('SUPABASE_ANON_KEY')`. `SUPABASE_ANON_KEY` berisi kunci publik untuk klien, bukan service_role key. Repository hanya berisi `env.example` dengan nama kunci tanpa nilai. Pastikan versi Flutter tim mendukung file `.env` pada `--dart-define-from-file`, karena versi lama hanya menerima JSON.
- **Migrasi SQL** (enum, tabel, fungsi, trigger, RLS, GRANT, Storage, dan seed kategori) disimpan di `supabase/migrations/`. Tidak ada akun atau password di dalamnya.
- **Android:** izin `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` (Android 12 ke atas mengabaikan permintaan lokasi presisi tanpa izin ini), dan `CAMERA`, serta deklarasi `<queries>` untuk membuka tautan `https` lewat `url_launcher`.
- **Data demo** diisi manual lewat aplikasi menjelang demo, sekaligus sebagai pengujian. Lewat SQL hanya seed kategori (bagian dari migrasi) dan data uji pengembangan di bawah.

#### Data uji pengembangan (`supabase/seed_dev.sql`)

Tujuannya agar Modul 3 (Katalog) dan Modul 4 (Pesanan) bisa diuji sebelum Modul 2 (Produk) selesai. File ini tidak berisi password dan tidak termasuk migrasi.

Isi file:

- Bagian atas berisi email, nama, dan nomor HP dua akun petani uji beserta koordinat lokasi pengambilannya. Nilai ini diisi sendiri sebelum dijalankan. Jika email tidak ditemukan di `auth.users`, seed berhenti dengan pesan error.
- Membuat atau memperbarui baris `profiles` untuk kedua akun tersebut (role `farmer`, nama, nomor HP) sebelum mengisi lokasi dan produk. Jika profil sudah ada dengan role `buyer`, seed berhenti dengan pesan error. Seed tidak pernah mengubah kolom `role` pada profil yang sudah ada, sehingga tidak bertabrakan dengan trigger `prevent_role_change`.
- Seluruh isi seed berada dalam satu blok `do $$ ... $$`, sehingga jika seed berhenti karena error, tidak ada data yang terisi setengah jalan.
- Mengisi atau memperbarui lokasi pengambilan kedua akun tersebut, supaya produknya tampil di katalog (LK-02).
- Mengisi 6–8 produk contoh dari berbagai kategori dan satuan. Satu produk diberi stok 0 untuk menguji label "Habis", dan satu produk dinonaktifkan.
- Produk contoh memakai UUID tetap dengan `insert ... on conflict (id) do update`, sehingga seed bisa dijalankan ulang tanpa duplikat dan stok kembali ke nilai awal.
- `photo_paths` merujuk ke gambar contoh di bucket `product-photos`, folder `seed/`.

Langkah menjalankan:

1. Jalankan semua migrasi di `supabase/migrations/`.
2. Daftarkan dua akun petani uji, P1 dan P2, lewat layar Daftar (S02) di aplikasi dengan peran **Petani**. Profilnya dibuat otomatis dari data pendaftaran (AK-04), lalu seed mengganti nama dan nomor HP-nya. Setelah mendaftar, petani diarahkan ke Lokasi Pengambilan (S08); lokasinya tidak perlu diisi karena diisi seed di langkah 5. Simpan email dan password akun uji di luar repository.
3. Di dashboard Supabase, buka **Storage → product-photos**, buat folder `seed/`, lalu unggah gambar contoh dengan nama file yang dirujuk seed (misalnya `bayam.jpg`).
4. Buka **SQL Editor** di dashboard Supabase, tempel seluruh isi `seed_dev.sql` ke query baru, lalu ganti email, nama, nomor HP, dan koordinat akun petani uji di bagian atasnya. Nilai ini diganti di SQL Editor, bukan di file repository, agar file tetap berisi contoh.
5. Jalankan dengan **Run**. SQL Editor berjalan sebagai pemilik database, sehingga tidak terhalang RLS.
6. Masuk sebagai akun pembeli: produk contoh tampil di S09. Ulangi langkah 4–5 kapan saja untuk mengembalikan data contoh ke kondisi awal.

## 5. Komponen per Modul

### 5.1 Daftar komponen

Setiap folder fitur berisi `screens/`, `providers/`, `repositories/`, dan `models/` (4.1). Satu kelas publik per file, dengan nama file `snake_case` dari nama kelas, misalnya `ProductFormScreen` di `screens/product_form_screen.dart`.

| Modul | Pemilik | Screen | Provider | Repository | Model | Story Terkait |
| --- | --- | --- | --- | --- | --- | --- |
| `lib/core` | Agus Prasetya | Shell bottom navigation per peran (di `router/`) | – | `CategoryRepository` (`categories`) | `UserRole`, `ProductUnit`, `OrderStatus`, `Category` | Semua story; kebutuhan non-fungsional PRD bagian 8 |
| 1. Akun & Profil (`account`) | Agus Prasetya | `SplashScreen`, `LoginScreen` (S01), `RegisterScreen` (S02), `AccountScreen` (S03), `EditProfileScreen` (S04), `AboutScreen` | `AuthProvider`, `ProfileProvider` | `AuthRepository` (Supabase Auth), `ProfileRepository` (`profiles`, bucket `avatars`) | `Profile` | US-01, US-02 |
| 2. Produk Petani (`farmer_products`) | I Wayan Agus Wredhi Putra | `MyProductsScreen` (S05), `ProductFormScreen` (S06), `MyProductDetailScreen` (S07), `PickupLocationScreen` (S08) | `MyProductsProvider`, `ProductFormProvider`, `PickupLocationProvider` | `FarmerProductRepository` (`products`, bucket `product-photos`), `PickupLocationRepository` (`pickup_locations`) | `FarmerProduct`, `PickupLocation` | US-03, US-04, US-05 |
| 3. Katalog Pembeli (`catalog`) | Ni Putu Sapna Maharani | `CatalogHomeScreen` (S09), `ProductDetailScreen` (S10), `FarmerStoreScreen` (S11), `FarmerMapScreen` (S12) | `CatalogProvider`, `ProductDetailProvider`, `FarmerStoreProvider`, `FarmerMapProvider` | `CatalogRepository` (RPC `get_catalog` dan `get_farmer_map`, detail produk, profil toko) | `CatalogProduct`, `FarmerStore`, `FarmerMapPin` | US-06, US-07, US-08 |
| 4. Pesanan (`orders`) | Putu Krisna Wiryatama | `CartScreen` (S13), `CheckoutScreen` (S14), `OrderListScreen` (S15), `OrderDetailScreen` (S16) | `CartProvider`, `CheckoutProvider`, `OrderListProvider`, `OrderDetailProvider` | `CartRepository` (`shared_preferences` per akun, penyegaran dari `products`), `OrderRepository` (RPC `place_orders` dan `update_order_status`, `orders`, `order_items`) | `CartItem`, `Order`, `OrderItem`, `PriceChange` | US-09, US-10, US-11, US-12 |

Isi `lib/core/` secara rinci:

- `config/`: `Env` (membaca `SUPABASE_URL` dan `SUPABASE_ANON_KEY`), inisialisasi Supabase, dan konstanta versi aplikasi untuk halaman Tentang Aplikasi.
- `theme/`: `AppColors`, `AppTheme`, dan `AppSpacing` (bagian 3).
- `router/`: `AppRoutes` (konstanta path semua screen), `AppRouter` (go_router dengan pengalihan sesi dan peran), dan shell bottom navigation per peran.
- `services/`: `LocationService` untuk izin dan posisi GPS (LK-03, LK-06).
- `utils/`: validator form, format Rupiah, format jarak (LK-05), rumus Haversine, format waktu, dan pembuat tautan WhatsApp (PS-11).
- `widgets/`: komponen di 3.6 (`ProductCard`, `StatusBadge`, `LoadingView`, `EmptyView`, `ErrorView`, `ConfirmDialog`, `PriceText`, `DistanceText`, `SkeletonBox`, `SkeletonList`, `SkeletonGrid`, `SkeletonDetail`), ditambah `OsmTileLayer` (ubin OpenStreetMap dan atribusinya, dengan `userAgentPackageName` sama dengan applicationId di bagian 8) dan `MapPreview` (peta kecil dengan pin untuk S11 dan S16). Cara memakainya:
  - Provider menyimpan error yang ditangkap, lalu screen memberikannya ke `ErrorView(error: ..., onRetry: ...)`. Pesan "Tidak ada koneksi internet" atau "Gagal memuat data" dipilih otomatis dari jenis error.
  - Grid S09 dan S11 memakai aturan kolom yang sama dengan `SkeletonGrid`: lebar di bawah 600 → 2 kolom, di bawah 840 → 3 kolom, selebihnya 4 kolom, agar grid tidak melompat saat data selesai dimuat.
  - S08 dan S12 mengisi `errorTileCallback` di `OsmTileLayer` untuk menampilkan "Peta gagal dimuat". Tombol Coba lagi memuat ulang ubin dengan mengganti `key` `OsmTileLayer`.
- `data/`: tambahan pada struktur 4.1. Berisi enum bersama `UserRole`, `ProductUnit`, dan `OrderStatus` (beserta label Bahasa Indonesia), model `Category`, dan `CategoryRepository`, karena dipakai lebih dari satu modul.

### 5.2 Titik sambung modul

Agar anggota tidak perlu mengubah `lib/main.dart` atau `lib/core/`, setiap modul menyediakan dua file di akar foldernya:

| File | Isi | Digabungkan di |
| --- | --- | --- |
| `<modul>_providers.dart` | Daftar provider modul, misalnya `catalogProviders` | `MultiProvider` di `lib/main.dart` |
| `<modul>_routes.dart` | Daftar `GoRoute` screen modul, memakai path dari `AppRoutes` | `AppRouter` di `lib/core/router/` |

Task fondasi membuat kedua file tersebut dalam keadaan kosong untuk keempat modul, kecuali `account_routes.dart` yang sudah berisi rute S01 sejak T05, beserta konstanta path S01–S16, Splash, dan Tentang Aplikasi di `AppRoutes`. Setelah itu setiap anggota hanya mengisi file di modulnya sendiri. Provider `account` didaftarkan paling awal karena dipakai modul lain.

Aturan navigasi untuk semua modul:

- **Screen tab** (S03, S05, S08, S09, S12, S13, S15) dipasang di `ShellRoute` biasa, sehingga dibangun ulang setiap kali tabnya dibuka. Screen tab memuat datanya dari `initState` dengan `Future.microtask(context.read<XProvider>().load)`: provider dibaca langsung di `initState` dan hanya pemanggilan `load` yang ditunda, agar `notifyListeners` tidak terpanggil saat build dan `context` tidak dipakai setelah jeda async (lint `use_build_context_synchronously`). Dengan begitu S13 disegarkan setiap kali dibuka (KR-04) dan S15 dimuat ulang setiap kali dibuka kembali. State yang harus bertahan saat berpindah tab, misalnya kata pencarian dan filter S09, disimpan di provider, bukan di `State` screen. Pindah ke screen tab, misalnya tombol **Mulai belanja** ke S09, memakai `context.go`.
- **Screen di atas shell** (S04, S06, S07, S10, S11, S14, S16, Tentang Aplikasi) didaftarkan di `<modul>_routes.dart` dan dibuka dengan `context.push`, sehingga bottom navigation tertutup. Screen pemanggil tetap terpasang di bawahnya, jadi saat kembali ia memuat ulang dengan `await context.push(...)` lalu, setelah memeriksa `if (mounted)`, memanggil fungsi muat ulang providernya.

### 5.3 Ketergantungan antarmodul

Modul boleh meng-import kelas dari modul lain tanpa mengeditnya. Ketergantungan yang direncanakan:

| Pemakai | Memakai | Untuk |
| --- | --- | --- |
| Semua modul | `AuthProvider` (account) | ID, peran, dan profil pengguna aktif |
| `farmer_products` (S08) | `AuthProvider.refreshProfile()` | Setelah lokasi disimpan, pengalihan ke S08 dan banner S05 berhenti |
| `catalog` (S10) | `CartProvider` dan `CartItem` (orders) | Tambah ke Keranjang dan ikon jumlah item (KR-03) |
| `orders` | `AuthProvider` lewat `ChangeNotifierProxyProvider` | Keranjang per akun; cache akun yang keluar dihapus (KR-01, AK-06) |
| `lib/core/router/` | `AuthProvider` (account), `CartProvider` (orders) | Pengalihan sesi dan peran; jumlah item di tab Keranjang |
| `catalog`, `orders` | `LocationService` (core) | Label jarak dan banner GPS (LK-05, LK-06) |

- `ProfileRepository` membaca `profiles` beserta `pickup_locations(landmark)` milik petani. Dengan begitu Modul 1 dapat menampilkan patokan di S03 dan mengalihkan petani tanpa lokasi ke S08 tanpa bergantung pada Modul 2.
- Logout tidak memanggil Modul 4 secara langsung. `CartProvider` mendengarkan `AuthProvider`, lalu menghapus cache keranjang akun sebelumnya saat pengguna keluar dan memuat keranjang akun baru saat pengguna masuk.
- Jika kelas atau method dari modul lain belum ada, pemilik modul tersebut yang menambahkannya lewat task-nya sendiri.

## 6. Kepemilikan Folder dan Alur Git

### 6.1 Kepemilikan folder

| Folder atau file | Pemilik | Catatan |
| --- | --- | --- |
| `lib/main.dart`, `lib/core/`, `test/core/` | Agus Prasetya (ketua) | Fondasi bersama |
| `lib/features/account/`, `test/features/account/` | Agus Prasetya | Modul 1 |
| `lib/features/farmer_products/`, `test/features/farmer_products/` | I Wayan Agus Wredhi Putra | Modul 2 |
| `lib/features/catalog/`, `test/features/catalog/` | Ni Putu Sapna Maharani | Modul 3 |
| `lib/features/orders/`, `test/features/orders/` | Putu Krisna Wiryatama | Modul 4 |
| `pubspec.yaml`, `android/`, `assets/`, `supabase/` | Agus Prasetya | Anggota lain hanya jika task di [TASKS.md](TASKS.md) menyebutnya |
| `docs/`, `AGENTS.md`, `README.md`, `env.example` | Agus Prasetya | Perubahan diusulkan lewat Pull Request |
| `docs/ai-log/<NIM>.md` | Masing-masing anggota | Hanya ditambah, catatan lama tidak dihapus |

### 6.2 Alur Git

1. Satu task satu branch, dibuat dari `main` terbaru. Nama branch berisi ID task huruf kecil dan ringkasan singkat dengan tanda hubung, misalnya `t10-form-produk`.

   ```powershell
   git switch main
   git pull
   git switch -c t10-form-produk
   ```

2. Setiap anggota commit dan push dari akun GitHub masing-masing, dengan `user.name` dan `user.email` yang terhubung ke akun tersebut, agar kontribusinya tercatat. Setiap pesan commit diawali ID task, misalnya `T10: tambah validasi harga`.
3. Sebelum membuka Pull Request: `flutter analyze` dan `flutter test` bersih, pencarian `Color(0x` di `lib/features/` kosong, catatan ai-log sudah ditambahkan, dan tidak ada file yang berubah di luar folder milik task.
4. Push branch, lalu buka Pull Request ke `main` dengan judul berawalan ID task, misalnya `T10: Form produk`. Deskripsi berisi story terkait, daftar file yang diubah, dan cara menguji di HP.
5. Ketua meninjau lalu me-merge dengan **Create a merge commit** (bukan squash atau rebase), agar commit setiap anggota tetap tercatat atas namanya. Branch dihapus setelah di-merge.
6. Jika `main` berubah dan terjadi konflik, gabungkan `main` terbaru ke branch task dengan `git pull origin main`, selesaikan konflik, lalu jalankan ulang `flutter analyze` dan `flutter test`.

## 7. Strategi Pengujian

### 7.1 Ringkasan

| Jenis | Cakupan | Lokasi | Kapan |
| --- | --- | --- | --- |
| Unit test | Validator, format, model, dan logika provider | `test/core/`, `test/features/<modul>/` | Setiap task |
| Widget test | Kondisi memuat, kosong, dan gagal koneksi setiap screen data; pesan validasi form | `test/features/<modul>/` | Setiap task yang membuat atau mengubah screen |
| Analisis statis | `flutter analyze` menampilkan `No issues found!` | Seluruh proyek | Setiap task dan sebelum Pull Request |
| Uji RLS dan fungsi pesanan | Hak akses antarakun, `place_orders`, `update_order_status` | `supabase/tests/rls_test.sql` | Setiap migrasi berubah dan sebelum rilis |
| Uji manual | Skenario [test-plan.md](test-plan.md) | HP Android | Langkah uji per task; seluruh skenario sebelum rilis |

### 7.2 Unit test

- **Validator** di `lib/core/utils/` untuk setiap aturan form di bagian 2: nama 3–50 karakter, nomor HP diawali 08 dengan 10–13 digit, email, password minimal 8 karakter, harga Rp100–Rp10.000.000, stok 0–9.999, patokan 5–200 karakter, jam operasional 3–100 karakter, catatan maksimal 200 karakter, dan alasan "Lainnya" 5–200 karakter. Setiap aturan diuji di batas bawah, batas atas, dan tepat di luar batas. Panjang teks dihitung dengan `value.trim().runes.length` agar sama dengan `char_length` di CHECK database, dan repository selalu menyimpan nilai teks yang sudah di-trim; password tidak di-trim dan panjangnya dihitung apa adanya.
- **Format:** Rupiah ("Rp12.000"); jarak sesuai LK-05 ("800 m", "3,2 km", "120 km"), termasuk nilai di sekitar 1 km dan 100 km; waktu ("12 Des 2026, 08.15"); nomor WhatsApp (08… menjadi 628…) beserta tautan `wa.me` dan pesan awalnya (PS-11); serta rumus Haversine.
- **Model:** `fromJson` dan `toJson` setiap model, serta pemetaan nilai enum database ke label, misalnya `ready` menjadi "Siap diambil".
- **Provider** dengan fake repository untuk logika tanpa tampilan, misalnya batas jumlah keranjang (KR-03), hasil penyegaran keranjang (KR-05), dan tombol aksi per peran dan status di S16.

### 7.3 Widget test dan fake repository

- Setiap screen data diuji dalam tiga kondisi: memuat, kosong, dan gagal koneksi, termasuk tombol **Coba lagi** yang memuat ulang data.
- Setiap form diuji untuk pesan validasi Bahasa Indonesia di bawah field.
- Provider menerima repository lewat konstruktor, sehingga test dapat memberikan fake. Fake ditulis di `test/features/<modul>/fakes/`, misalnya `FakeCatalogRepository implements CatalogRepository`, dengan data tetap serta pilihan untuk melempar error atau menunda respons.
- Test tidak memanggil Supabase, GPS, maupun internet. `CartRepository` sendiri boleh diuji dengan `SharedPreferences.setMockInitialValues`.
- Widget test untuk screen yang menampilkan skeleton atau indikator putar memakai `pump()` atau `pump(Duration)`, bukan `pumpAndSettle()`, karena animasinya tidak berhenti sehingga `pumpAndSettle()` gagal karena batas waktu.

### 7.4 Uji RLS dan fungsi pesanan (`supabase/tests/rls_test.sql`)

- Dijalankan manual di **SQL Editor** dashboard Supabase setelah migrasi dan `seed_dev.sql`, tidak dijalankan otomatis.
- Bagian atas berisi UUID akun uji P1, P2, B1, dan B2 dari **Authentication → Users**, diisi sendiri sebelum dijalankan. File tidak berisi password.
- Setiap kasus berjalan sebagai akun tertentu dengan `set local role authenticated` dan `select set_config('request.jwt.claims', '{"sub":"<uuid>","role":"authenticated"}', true)`. Sebelum berganti akun atau ke role `anon`, jalankan `reset role`.
- Seluruh isi dibungkus `begin; ... rollback;`, sehingga tidak ada data uji yang tertinggal.
- Setiap kasus ditulis dalam blok `do $$ ... $$` yang memeriksa hasilnya dan mencetak `LULUS` atau `GAGAL` lewat `raise notice`. Error yang memang diharapkan ditangkap dengan `exception`, agar satu kasus tidak menghentikan kasus berikutnya.
- Kasus minimal:
  - B2 tidak dapat membaca pesanan B1 maupun item pesanannya.
  - B2 tidak dapat mengubah produk P1, dan pembeli tidak dapat menambah produk.
  - Insert atau update langsung ke `orders` dan `order_items` ditolak.
  - Perubahan kolom `role` di `profiles` ditolak.
  - Role `anon` tidak dapat membaca tabel apa pun.
  - `place_orders` membuat satu pesanan per petani dan mengurangi stok; harga yang berbeda dari server mengembalikan daftar perubahan tanpa membuat pesanan (PS-01, PS-02).
  - `update_order_status` menolak transisi di luar tabel PS-04, menolak pembeli yang mencoba menerima pesanan, menolak penolakan atau pembatalan tanpa alasan, dan mengembalikan stok saat pesanan ditolak atau dibatalkan (PS-05, PR-07).

### 7.5 Uji manual

- Setiap task: agen menuliskan langkah uji di HP pada laporannya. Pemilik task menjalankannya sebelum mengisi "Verifikasi Mahasiswa" di ai-log.
- Sebelum rilis: seluruh skenario [test-plan.md](test-plan.md) dijalankan di HP Android dengan akun P1, P2, B1, dan B2, lalu kolom Hasil Nyata dan Lulus diisi. Tata letak diperiksa di layar 360×640 dp dalam potret dan lanskap.

## 8. Rilis

| Hal | Nilai |
| --- | --- |
| Nama aplikasi | Nyayur |
| `applicationId` dan `namespace` | `id.ac.undiksha.nyayur` |
| Versi | `1.0.0` (`version: 1.0.0+1` di `pubspec.yaml`) |
| Tag Git | `v1.0.0` |
| Berkas rilis | `nyayur-v1.0.0.apk` di GitHub Releases |

Saat proyek Flutter dibuat di task fondasi, `flutter create --org id.ac.undiksha --project-name nyayur --platforms android .` langsung menghasilkan applicationId tersebut.

Langkah rilis (ketua):

1. Semua Pull Request task sudah di-merge ke `main`. Di `main`, `flutter analyze` dan `flutter test` bersih, `rls_test.sql` lulus, dan seluruh skenario test-plan lulus.
2. Pastikan versi di `pubspec.yaml` dan konstanta versi di `lib/core/config/` sama-sama `1.0.0`.
3. Pastikan tidak ada kunci di repository: `git grep -nE "eyJ|sb_publishable_|sb_secret_" -- . ':!docs'` tidak menemukan apa pun.
4. Build APK:

   ```powershell
   flutter build apk --release --dart-define-from-file=..\nyayur.env
   ```

   Hasilnya ada di `build\app\outputs\flutter-apk\app-release.apk`. Ganti namanya menjadi `nyayur-v1.0.0.apk`.
5. Pasang APK di HP, lalu jalankan singkat alur utama: masuk, katalog, checkout, dan proses pesanan.
6. Di GitHub, buka **Releases → Draft a new release**, buat tag `v1.0.0` dari `main`, beri judul `Nyayur v1.0.0`, unggah `nyayur-v1.0.0.apk`, tulis ringkasan fitur dan cara memasang, lalu **Publish release**.

Catatan:

- APK memuat `SUPABASE_URL` dan `SUPABASE_ANON_KEY` karena keduanya dipakai klien. Kunci ini memang publik; keamanan data bergantung pada RLS dan GRANT (4.5, 4.6). service_role key tidak pernah dipakai di aplikasi.
- APK ditandatangani dengan konfigurasi bawaan template Flutter (kunci debug), cukup untuk dipasang langsung di HP. Jika tim membuat keystore rilis, file keystore dan `key.properties` disimpan di luar repository.

Halaman **Tentang Aplikasi** menampilkan nama dan versi aplikasi, deskripsi singkat, serta nama dan NIM keempat anggota:

| Nama | NIM |
| --- | --- |
| Agus Prasetya | 2415051039 |
| I Wayan Agus Wredhi Putra | 2415051007 |
| Ni Putu Sapna Maharani | 2415051024 |
| Putu Krisna Wiryatama | 2415051099 |

