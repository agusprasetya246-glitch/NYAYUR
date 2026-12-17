-- T09: uji RLS, GRANT, dan fungsi pesanan, ARCHITECTURE 7.4. Tidak berisi password.
-- Jalankan seluruh file di SQL Editor setelah semua migrasi, pendaftaran P1 dan P2 (Petani)
-- serta B1 dan B2 (Pembeli) lewat aplikasi, dan seed_dev.sql. Isi UUID keempat akun dari
-- Authentication -> Users.
-- Semua isi dibungkus begin ... rollback, jadi produk dan pesanan uji tidak tertinggal.
-- SQL Editor tidak menampilkan raise notice, jadi hasil setiap kasus juga dicatat ke tabel
-- hasil_uji yang ditampilkan di akhir: kolom hasil berisi LULUS atau GAGAL beserta keterangan.

begin;

-- ===== Isi sebelum menjalankan. Nilai di bawah hanya contoh. =====
set local uji.p1 = 'GANTI-DENGAN-UUID-P1';
set local uji.p2 = 'GANTI-DENGAN-UUID-P2';
set local uji.b1 = 'GANTI-DENGAN-UUID-B1';
set local uji.b2 = 'GANTI-DENGAN-UUID-B2';
-- ==================================================================

-- Pemeriksaan setiap kasus memakai assert, jadi assert tidak boleh dimatikan.
set local plpgsql.check_asserts = on;

create temp table hasil_uji (
  no integer generated always as identity primary key,
  hasil text not null,
  kasus text not null,
  keterangan text
);

-- Dipanggil sebagai pemilik database (setelah reset role). gagal bernilai null berarti LULUS.
create function pg_temp.catat(kasus text, gagal text)
returns void
language plpgsql
as $$
declare
  hasil text := case when gagal is null then 'LULUS' else 'GAGAL' end;
begin
  insert into hasil_uji (hasil, kasus, keterangan) values (hasil, kasus, gagal);
  raise notice '% - %', hasil, concat(kasus, ' (' || gagal || ')');
end;
$$;

-- Persiapan: periksa akun uji, lalu buat produk uji A dan B milik P1 serta C milik P2.
-- Jika gagal, seluruh file berhenti dengan pesan error dan tidak ada data yang berubah.
do $$
declare
  akun record;
  produk_a uuid;
  produk_b uuid;
  produk_c uuid;
begin
  for akun in
    select * from (values ('P1', 'farmer'), ('P2', 'farmer'), ('B1', 'buyer'), ('B2', 'buyer')) as a (kode, peran)
  loop
    if not exists (
      select 1 from public.profiles
      where id::text = current_setting('uji.' || lower(akun.kode))
        and role = akun.peran::public.user_role
    ) then
      raise exception 'UUID % belum diisi atau tidak ditemukan di profiles dengan peran %', akun.kode, akun.peran;
    end if;
  end loop;

  if current_setting('uji.p1') = current_setting('uji.p2') or current_setting('uji.b1') = current_setting('uji.b2') then
    raise exception 'UUID P1 dan P2, serta B1 dan B2, harus berbeda';
  end if;

  insert into public.products (farmer_id, category_id, name, price, unit, stock, photo_paths)
  values (current_setting('uji.p1')::uuid, 1, 'Produk Uji A', 5000, 'kg', 10, '{uji/produk-a.jpg}')
  returning id into produk_a;

  insert into public.products (farmer_id, category_id, name, price, unit, stock, photo_paths)
  values (current_setting('uji.p1')::uuid, 2, 'Produk Uji B', 3000, 'ikat', 10, '{uji/produk-b.jpg}')
  returning id into produk_b;

  insert into public.products (farmer_id, category_id, name, price, unit, stock, photo_paths)
  values (current_setting('uji.p2')::uuid, 3, 'Produk Uji C', 4000, 'kg', 10, '{uji/produk-c.jpg}')
  returning id into produk_c;

  perform set_config('uji.produk_a', produk_a::text, true);
  perform set_config('uji.produk_b', produk_b::text, true);
  perform set_config('uji.produk_c', produk_c::text, true);
end;
$$;

-- Pola setiap kasus: pemeriksaan di blok dalam; error apa pun di sana dicatat sebagai GAGAL,
-- perubahan di blok itu dibatalkan, dan kasus berikutnya tetap berjalan. assert_failure ditulis
-- terpisah karena others tidak menangkap assert yang gagal.

-- Kasus 1. PS-02: harga yang berbeda dari server mengembalikan daftar perubahan tanpa membuat pesanan.
do $$
declare
  b1 uuid := current_setting('uji.b1');
  produk_a uuid := current_setting('uji.produk_a');
  jumlah_pesanan bigint;
  hasil jsonb;
  gagal text;
begin
  begin
    select count(*) into jumlah_pesanan from public.orders where buyer_id = b1;

    perform set_config('request.jwt.claims', json_build_object('sub', b1, 'role', 'authenticated')::text, true);
    set local role authenticated;
    hasil := public.place_orders(
      jsonb_build_array(jsonb_build_object('product_id', produk_a, 'quantity', 1, 'price', 4500)),
      '{}'
    );
    reset role;

    assert hasil = jsonb_build_object('changes', jsonb_build_array(jsonb_build_object(
      'product_id', produk_a, 'name', 'Produk Uji A', 'price', 5000, 'stock', 10, 'available', true
    ))), 'Hasil tidak sesuai: ' || hasil::text;
    assert (select count(*) from public.orders where buyer_id = b1) = jumlah_pesanan, 'Pesanan tetap dibuat';
    assert (select stock from public.products where id = produk_a) = 10, 'Stok Produk Uji A berubah';
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('PS-02: harga berbeda dari server mengembalikan daftar perubahan tanpa membuat pesanan', gagal);
end;
$$;

-- Kasus 2. PS-01, PR-07: satu checkout membuat satu pesanan per petani dan mengurangi stok.
-- Pesanan dari kasus ini dipakai kasus-kasus berikutnya.
do $$
declare
  p1 uuid := current_setting('uji.p1');
  p2 uuid := current_setting('uji.p2');
  b1 uuid := current_setting('uji.b1');
  produk_a uuid := current_setting('uji.produk_a');
  produk_b uuid := current_setting('uji.produk_b');
  produk_c uuid := current_setting('uji.produk_c');
  pesanan_p1 uuid;
  pesanan_p2 uuid;
  hasil jsonb;
  gagal text;
begin
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', b1, 'role', 'authenticated')::text, true);
    set local role authenticated;
    hasil := public.place_orders(
      jsonb_build_array(
        jsonb_build_object('product_id', produk_a, 'quantity', 2, 'price', 5000),
        jsonb_build_object('product_id', produk_b, 'quantity', 1, 'price', 3000),
        jsonb_build_object('product_id', produk_c, 'quantity', 3, 'price', 4000)
      ),
      jsonb_build_object(p1, 'Catatan uji')
    );
    reset role;

    select order_id into pesanan_p1 from public.order_items where product_id = produk_a;
    select order_id into pesanan_p2 from public.order_items where product_id = produk_c;
    assert jsonb_array_length(hasil -> 'orders') = 2, 'Bukan 2 pesanan: ' || hasil::text;
    assert (select order_id from public.order_items where product_id = produk_b) = pesanan_p1,
      'Produk Uji A dan B milik P1 tidak berada di satu pesanan';
    assert exists (
      select 1 from public.orders
      where id = pesanan_p1 and buyer_id = b1 and farmer_id = p1 and status = 'pending'
        and total = 13000 and note = 'Catatan uji'
    ), 'Pesanan untuk P1 tidak sesuai';
    assert exists (
      select 1 from public.orders
      where id = pesanan_p2 and buyer_id = b1 and farmer_id = p2 and status = 'pending'
        and total = 12000 and note is null
    ), 'Pesanan untuk P2 tidak sesuai';
    assert (
      select array_agg(stock order by name) from public.products where id in (produk_a, produk_b, produk_c)
    ) = '{8,9,7}', 'Stok tidak berkurang sesuai jumlah pesanan';
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('PS-01, PR-07: satu pesanan per petani dan stok berkurang', gagal);
end;
$$;

-- Kasus 3. B2 tidak dapat membaca pesanan B1 maupun item pesanannya.
do $$
declare
  b1 uuid := current_setting('uji.b1');
  b2 uuid := current_setting('uji.b2');
  pesanan_b1 uuid[];
  gagal text;
begin
  begin
    pesanan_b1 := array(select id from public.orders where buyer_id = b1);
    assert cardinality(pesanan_b1) > 0, 'B1 belum memiliki pesanan (lihat kasus 2)';

    perform set_config('request.jwt.claims', json_build_object('sub', b2, 'role', 'authenticated')::text, true);
    set local role authenticated;
    assert not exists (select 1 from public.orders where id = any (pesanan_b1)), 'B2 dapat membaca pesanan B1';
    assert not exists (select 1 from public.order_items where order_id = any (pesanan_b1)),
      'B2 dapat membaca item pesanan B1';
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('B2 tidak dapat membaca pesanan B1 maupun item pesanannya', gagal);
end;
$$;

-- Kasus 4. AK-05: profil pembeli hanya terbaca oleh dirinya dan petani yang punya pesanan dengannya.
do $$
declare
  p1 uuid := current_setting('uji.p1');
  b1 uuid := current_setting('uji.b1');
  b2 uuid := current_setting('uji.b2');
  gagal text;
begin
  begin
    assert exists (select 1 from public.orders where buyer_id = b1 and farmer_id = p1),
      'Belum ada pesanan B1 ke P1 (lihat kasus 2)';

    perform set_config('request.jwt.claims', json_build_object('sub', b2, 'role', 'authenticated')::text, true);
    set local role authenticated;
    assert not exists (select 1 from public.profiles where id = b1), 'B2 dapat membaca profil B1';
    assert exists (select 1 from public.profiles where id = p1), 'B2 tidak dapat membaca profil P1';

    reset role;
    perform set_config('request.jwt.claims', json_build_object('sub', p1, 'role', 'authenticated')::text, true);
    set local role authenticated;
    assert exists (select 1 from public.profiles where id = b1), 'P1 tidak dapat membaca profil B1 padahal ada pesanan';
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('AK-05: B2 tidak dapat membaca profil B1; P1 dapat karena ada pesanan', gagal);
end;
$$;

-- Kasus 5. B2 tidak dapat mengubah produk P1, dan pembeli tidak dapat menambah produk.
do $$
declare
  b2 uuid := current_setting('uji.b2');
  produk_a uuid := current_setting('uji.produk_a');
  baris integer;
  gagal text;
begin
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', b2, 'role', 'authenticated')::text, true);
    set local role authenticated;
    update public.products set price = 100 where id = produk_a;
    get diagnostics baris = row_count;
    assert baris = 0, 'B2 dapat mengubah produk P1';

    begin
      insert into public.products (farmer_id, category_id, name, price, unit, stock, photo_paths)
      values (b2, 1, 'Produk Pembeli', 5000, 'kg', 10, '{uji/produk-pembeli.jpg}');
      raise exception 'Pembeli dapat menambah produk';
    exception when insufficient_privilege then
      null;
    end;

    reset role;
    assert (select price from public.products where id = produk_a) = 5000, 'Harga Produk Uji A berubah';
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('B2 tidak dapat mengubah produk P1, dan pembeli tidak dapat menambah produk', gagal);
end;
$$;

-- Kasus 6. PR-05: produk tidak dapat dihapus, termasuk oleh petani pemiliknya.
do $$
declare
  p1 uuid := current_setting('uji.p1');
  produk_a uuid := current_setting('uji.produk_a');
  gagal text;
begin
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', p1, 'role', 'authenticated')::text, true);
    set local role authenticated;
    begin
      delete from public.products where id = produk_a;
      raise exception 'P1 dapat menghapus produknya';
    exception when insufficient_privilege then
      null;
    end;
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('PR-05: produk tidak dapat dihapus, termasuk oleh pemiliknya', gagal);
end;
$$;

-- Kasus 7. Insert dan update langsung ke orders dan order_items ditolak, juga untuk pihak pesanan.
do $$
declare
  p1 uuid := current_setting('uji.p1');
  b1 uuid := current_setting('uji.b1');
  produk_a uuid := current_setting('uji.produk_a');
  pesanan_p1 uuid;
  gagal text;
begin
  begin
    select order_id into pesanan_p1 from public.order_items where product_id = produk_a;
    assert pesanan_p1 is not null, 'Pesanan uji belum ada (lihat kasus 2)';

    perform set_config('request.jwt.claims', json_build_object('sub', b1, 'role', 'authenticated')::text, true);
    set local role authenticated;

    begin
      insert into public.orders (code, buyer_id, farmer_id, total) values ('NYR-UJI', b1, p1, 1000);
      raise exception 'Insert ke orders tidak ditolak';
    exception when insufficient_privilege then
      null;
    end;

    begin
      update public.orders set status = 'completed' where id = pesanan_p1;
      raise exception 'Update ke orders tidak ditolak';
    exception when insufficient_privilege then
      null;
    end;

    begin
      insert into public.order_items (order_id, product_id, product_name, unit, price, quantity)
      values (pesanan_p1, produk_a, 'Produk Uji A', 'kg', 100, 1);
      raise exception 'Insert ke order_items tidak ditolak';
    exception when insufficient_privilege then
      null;
    end;

    begin
      update public.order_items set quantity = 100 where order_id = pesanan_p1;
      raise exception 'Update ke order_items tidak ditolak';
    exception when insufficient_privilege then
      null;
    end;
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('Insert dan update langsung ke orders dan order_items ditolak', gagal);
end;
$$;

-- Kasus 8. AK-04: perubahan kolom role ditolak, baik lewat API maupun dari SQL Editor.
do $$
declare
  b1 uuid := current_setting('uji.b1');
  pesan text;
  gagal text;
begin
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', b1, 'role', 'authenticated')::text, true);
    set local role authenticated;
    begin
      update public.profiles set role = 'farmer' where id = b1;
      raise exception 'B1 dapat mengubah role';
    exception when insufficient_privilege then
      null;
    end;

    -- Pemilik database, seperti di SQL Editor, tetap ditolak oleh trigger prevent_role_change.
    reset role;
    begin
      update public.profiles set role = 'farmer' where id = b1;
    exception when raise_exception then
      pesan := sqlerrm;
    end;
    assert pesan = 'Peran tidak dapat diubah',
      'Trigger tidak menolak perubahan role: ' || coalesce(pesan, 'tidak ada error');
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('AK-04: perubahan kolom role di profiles ditolak', gagal);
end;
$$;

-- Kasus 9. Role anon tidak dapat membaca tabel apa pun.
do $$
declare
  tabel text;
  gagal text;
begin
  begin
    perform set_config('request.jwt.claims', '{"role":"anon"}', true);
    set local role anon;
    foreach tabel in array array['profiles', 'pickup_locations', 'categories', 'products', 'orders', 'order_items'] loop
      begin
        execute format('select 1 from public.%I', tabel);
        raise exception 'anon dapat membaca tabel %', tabel;
      exception when insufficient_privilege then
        null;
      end;
    end loop;
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('Role anon tidak dapat membaca tabel apa pun', gagal);
end;
$$;

-- Kasus 10. PS-04: transisi di luar tabel ditolak (petani langsung menandai Menunggu menjadi Selesai).
do $$
declare
  p1 uuid := current_setting('uji.p1');
  produk_a uuid := current_setting('uji.produk_a');
  pesanan_p1 uuid;
  pesan text;
  gagal text;
begin
  begin
    select order_id into pesanan_p1 from public.order_items where product_id = produk_a;
    assert pesanan_p1 is not null, 'Pesanan uji belum ada (lihat kasus 2)';

    perform set_config('request.jwt.claims', json_build_object('sub', p1, 'role', 'authenticated')::text, true);
    set local role authenticated;
    begin
      perform public.update_order_status(pesanan_p1, 'completed', null);
    exception when raise_exception then
      pesan := sqlerrm;
    end;
    assert pesan = 'Status pesanan sudah berubah',
      'Menunggu ke Selesai tidak ditolak dengan benar: ' || coalesce(pesan, 'tidak ada error');
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('PS-04: transisi di luar tabel ditolak (Menunggu ke Selesai)', gagal);
end;
$$;

-- Kasus 11. PS-04: pembeli tidak dapat menerima pesanan.
do $$
declare
  b1 uuid := current_setting('uji.b1');
  produk_a uuid := current_setting('uji.produk_a');
  pesanan_p1 uuid;
  pesan text;
  gagal text;
begin
  begin
    select order_id into pesanan_p1 from public.order_items where product_id = produk_a;
    assert pesanan_p1 is not null, 'Pesanan uji belum ada (lihat kasus 2)';

    perform set_config('request.jwt.claims', json_build_object('sub', b1, 'role', 'authenticated')::text, true);
    set local role authenticated;
    begin
      perform public.update_order_status(pesanan_p1, 'accepted', null);
    exception when raise_exception then
      pesan := sqlerrm;
    end;
    assert pesan = 'Status pesanan sudah berubah',
      'Pembeli menerima pesanan tidak ditolak dengan benar: ' || coalesce(pesan, 'tidak ada error');
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('PS-04: pembeli tidak dapat menerima pesanan', gagal);
end;
$$;

-- Kasus 12. PS-05: penolakan tanpa alasan dan pembatalan dengan alasan kosong ditolak.
do $$
declare
  p1 uuid := current_setting('uji.p1');
  b1 uuid := current_setting('uji.b1');
  produk_a uuid := current_setting('uji.produk_a');
  produk_c uuid := current_setting('uji.produk_c');
  pesanan_p1 uuid;
  pesanan_p2 uuid;
  pesan text;
  gagal text;
begin
  begin
    select order_id into pesanan_p1 from public.order_items where product_id = produk_a;
    select order_id into pesanan_p2 from public.order_items where product_id = produk_c;
    assert pesanan_p1 is not null and pesanan_p2 is not null, 'Pesanan uji belum ada (lihat kasus 2)';

    perform set_config('request.jwt.claims', json_build_object('sub', p1, 'role', 'authenticated')::text, true);
    set local role authenticated;
    begin
      perform public.update_order_status(pesanan_p1, 'rejected', null);
    exception when raise_exception then
      pesan := sqlerrm;
    end;
    assert pesan = 'Alasan wajib diisi',
      'Penolakan tanpa alasan tidak ditolak dengan benar: ' || coalesce(pesan, 'tidak ada error');

    reset role;
    pesan := null;
    perform set_config('request.jwt.claims', json_build_object('sub', b1, 'role', 'authenticated')::text, true);
    set local role authenticated;
    begin
      perform public.update_order_status(pesanan_p2, 'cancelled', '   ');
    exception when raise_exception then
      pesan := sqlerrm;
    end;
    assert pesan = 'Alasan wajib diisi',
      'Pembatalan dengan alasan kosong tidak ditolak dengan benar: ' || coalesce(pesan, 'tidak ada error');
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('PS-05: penolakan dan pembatalan tanpa alasan ditolak', gagal);
end;
$$;

-- Kasus 13. B2 tidak dapat mengubah status pesanan B1.
do $$
declare
  b2 uuid := current_setting('uji.b2');
  produk_a uuid := current_setting('uji.produk_a');
  pesanan_p1 uuid;
  pesan text;
  gagal text;
begin
  begin
    select order_id into pesanan_p1 from public.order_items where product_id = produk_a;
    assert pesanan_p1 is not null, 'Pesanan uji belum ada (lihat kasus 2)';

    perform set_config('request.jwt.claims', json_build_object('sub', b2, 'role', 'authenticated')::text, true);
    set local role authenticated;
    begin
      perform public.update_order_status(pesanan_p1, 'cancelled', 'Salah pesan');
    exception when raise_exception then
      pesan := sqlerrm;
    end;
    assert pesan = 'Pesanan tidak ditemukan',
      'B2 mengubah status pesanan B1 tidak ditolak dengan benar: ' || coalesce(pesan, 'tidak ada error');
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('B2 tidak dapat mengubah status pesanan B1', gagal);
end;
$$;

-- Kasus 14. PR-07, PS-05: penolakan oleh petani dengan alasan mengembalikan stok.
do $$
declare
  p1 uuid := current_setting('uji.p1');
  produk_a uuid := current_setting('uji.produk_a');
  produk_b uuid := current_setting('uji.produk_b');
  pesanan_p1 uuid;
  gagal text;
begin
  begin
    select order_id into pesanan_p1 from public.order_items where product_id = produk_a;
    assert pesanan_p1 is not null, 'Pesanan uji belum ada (lihat kasus 2)';

    perform set_config('request.jwt.claims', json_build_object('sub', p1, 'role', 'authenticated')::text, true);
    set local role authenticated;
    perform public.update_order_status(pesanan_p1, 'rejected', 'Stok habis atau tidak cukup');
    reset role;

    assert exists (
      select 1 from public.orders
      where id = pesanan_p1 and status = 'rejected' and reason = 'Stok habis atau tidak cukup'
        and cancelled_at is not null and cancelled_by is null
    ), 'Status atau alasan pesanan P1 tidak sesuai';
    assert (
      select array_agg(stock order by name) from public.products where id in (produk_a, produk_b)
    ) = '{10,10}', 'Stok Produk Uji A dan B tidak kembali ke 10';
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('PR-07: penolakan oleh petani mengembalikan stok', gagal);
end;
$$;

-- Kasus 15. PR-07, PS-05: pembatalan oleh pembeli dengan alasan mengembalikan stok.
do $$
declare
  b1 uuid := current_setting('uji.b1');
  produk_c uuid := current_setting('uji.produk_c');
  pesanan_p2 uuid;
  gagal text;
begin
  begin
    select order_id into pesanan_p2 from public.order_items where product_id = produk_c;
    assert pesanan_p2 is not null, 'Pesanan uji belum ada (lihat kasus 2)';

    perform set_config('request.jwt.claims', json_build_object('sub', b1, 'role', 'authenticated')::text, true);
    set local role authenticated;
    perform public.update_order_status(pesanan_p2, 'cancelled', 'Salah pesan');
    reset role;

    assert exists (
      select 1 from public.orders
      where id = pesanan_p2 and status = 'cancelled' and reason = 'Salah pesan'
        and cancelled_by = 'buyer' and cancelled_at is not null
    ), 'Status atau alasan pesanan P2 tidak sesuai';
    assert (select stock from public.products where id = produk_c) = 10, 'Stok Produk Uji C tidak kembali ke 10';
  exception when assert_failure or others then
    gagal := sqlerrm;
  end;
  reset role;
  perform pg_temp.catat('PR-07: pembatalan oleh pembeli mengembalikan stok', gagal);
end;
$$;

-- Hasil semua kasus. SQL Editor menampilkan hasil perintah terakhir yang mengembalikan baris,
-- jadi tabel ini tetap tampil walaupun rollback dijalankan sesudahnya.
select no, hasil, kasus, keterangan from hasil_uji order by no;

rollback;
