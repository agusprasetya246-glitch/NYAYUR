# Rencana Uji Nyayur

> Kebutuhan dan user story ada di [PRD](PRD.md). Kode aturan seperti KR-04 atau PS-02 dijelaskan di [ARCHITECTURE.md](ARCHITECTURE.md#1-aturan-bisnis).
>
> Kolom **Hasil Nyata** dan **Lulus** diisi saat pengujian di HP. Isi Lulus dengan "Ya" atau "Tidak".

## Skenario Uji Utama

Dijalankan dengan dua akun petani (P1, P2) di lokasi berbeda dan dua akun pembeli (B1, B2).

| No | Langkah | Hasil yang diharapkan | Hasil Nyata | Lulus |
| --- | --- | --- | --- | --- |
| 1 | P1 mendaftar | Langsung masuk dan diarahkan ke S08 |  |  |
| 2 | P1 mengisi lokasi, lalu menambah 2 produk (foto dari kamera dan galeri) | Produk tampil di S05 dan di katalog |  |  |
| 3 | P2 mendaftar, mengisi lokasi, dan menambah 1 produk | – |  |  |
| 4 | B1 mendaftar dan membuka Beranda | Produk P1 dan P2 tampil terurut dari terdekat dengan label jarak; pencarian dan filter kategori berfungsi |  |  |
| 5 | B1 menolak izin lokasi, lalu mengizinkannya lagi | Banner GPS tampil, label jarak hilang, urutan terbaru; setelah diizinkan, kembali normal |  |  |
| 6 | B1 memasukkan produk P1 dan P2 ke keranjang, menutup aplikasi, lalu membukanya lagi | Isi keranjang masih ada |  |  |
| 7 | P1 mengubah harga, lalu B1 membuka keranjang | Harga diperbarui dan diberi tanda "Harga diperbarui" |  |  |
| 8 | P1 mengubah harga lagi saat B1 berada di S14, lalu B1 menekan Buat Pesanan | Dialog total baru tampil; setelah Lanjutkan, 2 pesanan dibuat dengan kode berbeda dan stok berkurang |  |  |
| 9 | B1 membatalkan pesanan P2 yang masih Menunggu, dengan alasan | Status Dibatalkan, stok P2 kembali |  |  |
| 10 | P1 menerima pesanan lalu menandainya siap diambil; B1 menarik layar di S16 | Status Siap diambil dan batas ambil tampil; tombol WhatsApp di kedua sisi membuka WhatsApp |  |  |
| 11 | P1 menandai pesanan selesai | Pesanan pindah ke tab Riwayat di akun P1 dan B1 |  |  |
| 12 | B2 mencoba membaca pesanan B1 dan mengubah produk P1 lewat query langsung dengan token B2 | Ditolak oleh RLS |  |  |
| 13 | Setiap screen diputar ke lanskap, termasuk saat keyboard terbuka | Tidak ada overflow |  |  |
| 14 | Internet dimatikan, lalu setiap screen dibuka | Tampil kondisi gagal koneksi; keranjang tampil dari data tersimpan dengan Checkout nonaktif |  |  |
| 15 | B1 keluar, lalu B2 masuk di perangkat yang sama | Keranjang B2 kosong |  |  |
