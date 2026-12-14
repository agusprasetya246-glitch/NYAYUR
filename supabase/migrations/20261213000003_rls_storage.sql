-- T02 (3/5): Row Level Security dan Storage, ARCHITECTURE 4.5.
-- Tidak ada policy insert/delete selain yang tertulis: profil dibuat trigger, pesanan lewat RPC.

alter table public.profiles enable row level security;
alter table public.pickup_locations enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;

-- AK-05: petani terlihat semua pengguna; pembeli hanya oleh dirinya dan petani yang punya pesanan dengannya.
create policy "profiles: baca" on public.profiles
  for select to authenticated
  using (
    id = (select auth.uid())
    or role = 'farmer'
    or exists (
      select 1 from public.orders o
      where o.buyer_id = profiles.id
        and o.farmer_id = (select auth.uid())
    )
  );

create policy "profiles: ubah milik sendiri" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy "pickup_locations: baca" on public.pickup_locations
  for select to authenticated
  using (true);

create policy "pickup_locations: tambah oleh petani" on public.pickup_locations
  for insert to authenticated
  with check (
    farmer_id = (select auth.uid())
    and exists (select 1 from public.profiles where id = (select auth.uid()) and role = 'farmer')
  );

create policy "pickup_locations: ubah oleh pemilik" on public.pickup_locations
  for update to authenticated
  using (farmer_id = (select auth.uid()))
  with check (farmer_id = (select auth.uid()));

create policy "categories: baca" on public.categories
  for select to authenticated
  using (true);

create policy "products: baca" on public.products
  for select to authenticated
  using ((is_active and archived_at is null) or farmer_id = (select auth.uid()));

create policy "products: tambah oleh petani" on public.products
  for insert to authenticated
  with check (
    farmer_id = (select auth.uid())
    and exists (select 1 from public.profiles where id = (select auth.uid()) and role = 'farmer')
  );

create policy "products: ubah oleh pemilik" on public.products
  for update to authenticated
  using (farmer_id = (select auth.uid()))
  with check (farmer_id = (select auth.uid()));

create policy "orders: baca pihak pesanan" on public.orders
  for select to authenticated
  using ((select auth.uid()) in (buyer_id, farmer_id));

create policy "order_items: baca pihak pesanan" on public.order_items
  for select to authenticated
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_items.order_id
        and (select auth.uid()) in (o.buyer_id, o.farmer_id)
    )
  );

-- Bucket publik: foto dibaca lewat URL publik tanpa policy select umum.
insert into storage.buckets (id, name, public)
values
  ('product-photos', 'product-photos', true),
  ('avatars', 'avatars', true);

-- Unggah, ganti, dan hapus hanya di folder <user_id> milik sendiri (folder pertama path).
create policy "storage: kelola folder sendiri" on storage.objects
  for all to authenticated
  using (
    bucket_id in ('product-photos', 'avatars')
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id in ('product-photos', 'avatars')
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
