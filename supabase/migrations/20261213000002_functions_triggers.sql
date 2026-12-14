-- T02 (2/5): fungsi dan trigger, ARCHITECTURE 4.4; bentuk masukan dan hasil di 4.4.1.

-- AK-04: profil dibuat dari metadata pendaftaran. Akun tanpa role (dibuat lewat Dashboard) dilewati.
-- security definer tanpa cek auth.uid(): saat mendaftar belum ada sesi, dan fungsi ini hanya
-- terpicu oleh insert ke auth.users (dilakukan Supabase Auth), tidak bisa dipanggil lewat API.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.raw_user_meta_data ->> 'role' is not null then
    insert into public.profiles (id, role, full_name, phone)
    values (
      new.id,
      (new.raw_user_meta_data ->> 'role')::public.user_role,
      new.raw_user_meta_data ->> 'full_name',
      new.raw_user_meta_data ->> 'phone'
    );
  end if;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- AK-04: peran tidak dapat diubah, termasuk dari SQL Editor.
create function public.prevent_role_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.role <> old.role then
    raise exception 'Peran tidak dapat diubah';
  end if;
  return new;
end;
$$;

create trigger profiles_prevent_role_change
  before update on public.profiles
  for each row execute function public.prevent_role_change();

-- PR-06, LK-02, LK-04, LK-05: produk tersedia beserta petani dan jarak Haversine (km).
-- Tanpa lat/lng jaraknya null, sehingga urutan jatuh ke produk terbaru.
-- security invoker: RLS pembaca tetap berlaku.
create function public.get_catalog(
  lat double precision,
  lng double precision,
  search text,
  category_id smallint,
  "limit" integer,
  "offset" integer
)
returns table (
  id uuid,
  farmer_id uuid,
  farmer_name text,
  farmer_avatar_path text,
  farmer_lat double precision,
  farmer_lng double precision,
  name text,
  price integer,
  unit public.product_unit,
  unit_note text,
  stock integer,
  photo_paths text[],
  created_at timestamptz,
  distance_km double precision
)
language sql
stable
set search_path = ''
as $$
  select
    p.id, p.farmer_id, f.full_name, f.avatar_path, l.lat, l.lng,
    p.name, p.price, p.unit, p.unit_note, p.stock, p.photo_paths, p.created_at,
    6371 * 2 * asin(sqrt(
      sin(radians(l.lat - get_catalog.lat) / 2) ^ 2
      + cos(radians(get_catalog.lat)) * cos(radians(l.lat))
        * sin(radians(l.lng - get_catalog.lng) / 2) ^ 2
    )) as distance_km
  from public.products p
  join public.profiles f on f.id = p.farmer_id
  join public.pickup_locations l on l.farmer_id = p.farmer_id
  where p.is_active
    and p.archived_at is null
    and p.stock > 0
    and (get_catalog.search is null or p.name ilike ('%' || get_catalog.search || '%'))
    and (get_catalog.category_id is null or p.category_id = get_catalog.category_id)
  order by distance_km, p.created_at desc, p.id
  limit get_catalog."limit"
  offset get_catalog."offset";
$$;

-- S12: petani dengan minimal satu produk tersedia. Memakai get_catalog agar aturan PR-06
-- dan rumus jarak hanya ditulis sekali.
create function public.get_farmer_map(lat double precision, lng double precision)
returns table (
  farmer_id uuid,
  farmer_name text,
  farmer_avatar_path text,
  farmer_lat double precision,
  farmer_lng double precision,
  product_count integer,
  distance_km double precision
)
language sql
stable
set search_path = ''
as $$
  select
    c.farmer_id, c.farmer_name, c.farmer_avatar_path, c.farmer_lat, c.farmer_lng,
    count(*)::integer, c.distance_km
  from public.get_catalog(get_farmer_map.lat, get_farmer_map.lng, null, null, null, 0) c
  group by c.farmer_id, c.farmer_name, c.farmer_avatar_path, c.farmer_lat, c.farmer_lng, c.distance_km;
$$;

-- PS-01, PS-02, PS-03, PR-07, PR-08, KR-07: semua pesanan dibuat dalam satu transaksi,
-- atau tidak ada sama sekali dan yang dikembalikan adalah daftar perubahan.
create function public.place_orders(items jsonb, notes jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  changes jsonb;
  created jsonb := '[]';
  f record;
  new_order public.orders;
begin
  if not exists (select 1 from public.profiles where id = auth.uid() and role = 'buyer') then
    raise exception 'Hanya pembeli yang dapat membuat pesanan';
  end if;

  -- Produk ganda akan dicatat dua kali di item tetapi stoknya hanya berkurang sekali.
  if exists (
    select 1 from jsonb_to_recordset(items) as i(product_id uuid)
    group by i.product_id
    having count(*) > 1
  ) then
    raise exception 'Produk yang sama dikirim lebih dari sekali';
  end if;

  -- Kunci berurutan agar dua checkout bersamaan tidak saling menunggu (deadlock).
  perform 1 from public.products
  where id in (select i.product_id from jsonb_to_recordset(items) as i(product_id uuid))
  order by id
  for update;

  select jsonb_agg(jsonb_build_object(
    'product_id', i.product_id,
    'name', p.name,
    'price', p.price,
    'stock', p.stock,
    'available', coalesce(p.is_active and p.archived_at is null, false)
  ))
  into changes
  from jsonb_to_recordset(items) as i(product_id uuid, quantity integer, price integer)
  left join public.products p on p.id = i.product_id
  where p.id is null
    or not p.is_active
    or p.archived_at is not null
    or p.price is distinct from i.price
    or p.stock < i.quantity;

  if changes is not null then
    return jsonb_build_object('changes', changes);
  end if;

  for f in
    select p.farmer_id, sum(p.price * i.quantity) as total
    from jsonb_to_recordset(items) as i(product_id uuid, quantity integer)
    join public.products p on p.id = i.product_id
    group by p.farmer_id
  loop
    -- shortcut: kode yang bertabrakan (~1 banding 887 juta) menggagalkan checkout dan pembeli
    -- mengulang; tambahkan pengulangan pembuatan kode jika jumlah pesanan sudah sangat besar.
    insert into public.orders (code, buyer_id, farmer_id, note, total)
    values (
      'NYR-' || (
        select string_agg(substr('23456789ABCDEFGHJKMNPQRSTUVWXYZ', 1 + floor(random() * 31)::integer, 1), '')
        from generate_series(1, 6)
      ),
      auth.uid(),
      f.farmer_id,
      notes ->> f.farmer_id::text,
      f.total
    )
    returning * into new_order;

    insert into public.order_items (order_id, product_id, product_name, unit, price, quantity)
    select new_order.id, p.id, p.name, p.unit, p.price, i.quantity
    from jsonb_to_recordset(items) as i(product_id uuid, quantity integer)
    join public.products p on p.id = i.product_id
    where p.farmer_id = f.farmer_id;

    created := created || jsonb_build_object(
      'id', new_order.id,
      'code', new_order.code,
      'farmer_id', new_order.farmer_id,
      'total', new_order.total
    );
  end loop;

  update public.products p
  set stock = p.stock - i.quantity
  from jsonb_to_recordset(items) as i(product_id uuid, quantity integer)
  where p.id = i.product_id;

  return jsonb_build_object('orders', created);
end;
$$;

-- PS-04, PS-05, PR-07: hanya transisi di tabel PS-04, oleh pihak yang berhak.
-- Nama parameter sama dengan kolom orders, jadi parameter selalu ditulis update_order_status.<nama>.
create function public.update_order_status(order_id uuid, status public.order_status, reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders;
  actor public.user_role;
begin
  select * into o
  from public.orders
  where id = update_order_status.order_id
    and auth.uid() in (buyer_id, farmer_id)
  for update;

  if not found then
    raise exception 'Pesanan tidak ditemukan';
  end if;

  actor := case when o.farmer_id = auth.uid() then 'farmer'::public.user_role else 'buyer' end;

  if (o.status, update_order_status.status, actor) not in (
    ('pending', 'accepted', 'farmer'),
    ('pending', 'rejected', 'farmer'),
    ('pending', 'cancelled', 'buyer'),
    ('accepted', 'ready', 'farmer'),
    ('accepted', 'cancelled', 'farmer'),
    ('ready', 'completed', 'farmer'),
    ('ready', 'cancelled', 'farmer')
  ) then
    raise exception 'Status pesanan sudah berubah';
  end if;

  if update_order_status.status in ('rejected', 'cancelled')
    and coalesce(trim(update_order_status.reason), '') = '' then
    raise exception 'Alasan wajib diisi';
  end if;

  update public.orders
  set
    status = update_order_status.status,
    reason = case when update_order_status.status in ('rejected', 'cancelled') then update_order_status.reason end,
    cancelled_by = case when update_order_status.status = 'cancelled' then actor end,
    accepted_at = case when update_order_status.status = 'accepted' then now() else accepted_at end,
    ready_at = case when update_order_status.status = 'ready' then now() else ready_at end,
    completed_at = case when update_order_status.status = 'completed' then now() else completed_at end,
    cancelled_at = case when update_order_status.status in ('rejected', 'cancelled') then now() else cancelled_at end
  where id = o.id;

  if update_order_status.status in ('rejected', 'cancelled') then
    perform 1 from public.products
    where id in (select i.product_id from public.order_items i where i.order_id = o.id)
    order by id
    for update;

    update public.products p
    set stock = p.stock + i.quantity
    from public.order_items i
    where i.order_id = o.id
      and p.id = i.product_id;
  end if;
end;
$$;
