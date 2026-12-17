-- Data uji pengembangan, ARCHITECTURE 4.7. Bukan migrasi dan tidak berisi password.
-- Jalankan di SQL Editor setelah semua migrasi dan setelah dua akun petani uji (P1, P2)
-- didaftarkan lewat layar Daftar (S02) sebagai Petani. Boleh dijalankan ulang: data contoh
-- kembali ke kondisi awal.
-- Foto contoh diunggah ke bucket product-photos, folder seed/: bayam.jpg, tomat.jpg, wortel.jpg,
-- cabai-rawit.jpg, kangkung.jpg, timun.jpg, buncis.jpg, jamur-tiram.jpg.

do $$
declare
  -- ===== Isi sebelum menjalankan. Nilai di bawah hanya contoh. =====
  p1_email text := 'petani1@contoh.com';
  p1_name text := 'Made Sutama';
  p1_phone text := '081234567801';
  p1_lat double precision := -8.1120;
  p1_lng double precision := 115.0880;

  p2_email text := 'petani2@contoh.com';
  p2_name text := 'Ketut Ayu';
  p2_phone text := '081234567802';
  p2_lat double precision := -8.1300;
  p2_lng double precision := 115.1000;
  -- ==================================================================

  p1 uuid;
  p2 uuid;
begin
  select id into p1 from auth.users where email = lower(p1_email);
  if p1 is null then
    raise exception 'Email % tidak ditemukan di auth.users', p1_email;
  end if;

  select id into p2 from auth.users where email = lower(p2_email);
  if p2 is null then
    raise exception 'Email % tidak ditemukan di auth.users', p2_email;
  end if;

  if exists (select 1 from public.profiles where id in (p1, p2) and role = 'buyer') then
    raise exception 'Akun petani uji sudah terdaftar sebagai pembeli. Pakai akun lain.';
  end if;

  -- role hanya diisi saat baris baru dibuat, jadi tidak bertabrakan dengan prevent_role_change.
  insert into public.profiles (id, role, full_name, phone)
  values
    (p1, 'farmer', p1_name, p1_phone),
    (p2, 'farmer', p2_name, p2_phone)
  on conflict (id) do update
  set full_name = excluded.full_name,
      phone = excluded.phone,
      updated_at = now();

  insert into public.pickup_locations (farmer_id, lat, lng, landmark, opening_hours)
  values
    (p1, p1_lat, p1_lng, 'Kebun sayur di samping balai banjar', 'Setiap hari 07.00–17.00'),
    (p2, p2_lat, p2_lng, 'Rumah bercat hijau dekat pasar desa', 'Senin–Sabtu 08.00–16.00')
  on conflict (farmer_id) do update
  set lat = excluded.lat,
      lng = excluded.lng,
      landmark = excluded.landmark,
      opening_hours = excluded.opening_hours,
      updated_at = now();

  -- Cabai Rawit berstok 0 (label "Habis"), Buncis nonaktif.
  insert into public.products
    (id, farmer_id, category_id, name, description, price, unit, unit_note, stock, photo_paths, is_active)
  values
    ('5eed0000-0000-4000-8000-000000000001', p1, 1, 'Bayam Hijau', 'Dipetik pagi hari.', 3000, 'ikat', '±250 g', 25, '{seed/bayam.jpg}', true),
    ('5eed0000-0000-4000-8000-000000000002', p1, 2, 'Tomat Merah', 'Untuk sayur dan sambal.', 12000, 'kg', null, 15, '{seed/tomat.jpg}', true),
    ('5eed0000-0000-4000-8000-000000000003', p1, 3, 'Wortel', 'Wortel lokal, manis dan renyah.', 10000, 'kg', null, 20, '{seed/wortel.jpg}', true),
    ('5eed0000-0000-4000-8000-000000000004', p1, 4, 'Cabai Rawit', 'Pedas, cocok untuk sambal.', 8000, 'pack', '±100 g', 0, '{seed/cabai-rawit.jpg}', true),
    ('5eed0000-0000-4000-8000-000000000005', p2, 1, 'Kangkung', 'Batang muda, cocok ditumis.', 2500, 'ikat', '±250 g', 30, '{seed/kangkung.jpg}', true),
    ('5eed0000-0000-4000-8000-000000000006', p2, 2, 'Timun', 'Segar untuk lalapan.', 2000, 'buah', null, 40, '{seed/timun.jpg}', true),
    ('5eed0000-0000-4000-8000-000000000007', p2, 5, 'Buncis', 'Buncis muda.', 14000, 'kg', null, 10, '{seed/buncis.jpg}', false),
    ('5eed0000-0000-4000-8000-000000000008', p2, 6, 'Jamur Tiram', 'Dipanen hari ini.', 7000, 'pack', '±200 g', 12, '{seed/jamur-tiram.jpg}', true)
  on conflict (id) do update
  set farmer_id = excluded.farmer_id,
      category_id = excluded.category_id,
      name = excluded.name,
      description = excluded.description,
      price = excluded.price,
      unit = excluded.unit,
      unit_note = excluded.unit_note,
      stock = excluded.stock,
      photo_paths = excluded.photo_paths,
      is_active = excluded.is_active,
      archived_at = null,
      updated_at = now();
end;
$$;
