-- T02 (4/5): hak akses, ARCHITECTURE 4.6. GRANT menentukan operasi yang boleh dicoba,
-- RLS menentukan baris yang boleh disentuh.

-- authenticated ikut dicabut agar sisa hak bawaan (misalnya UPDATE semua kolom profiles
-- atau DELETE) tidak lolos; setelah itu hanya hak di bawah yang berlaku.
revoke all on all tables in schema public from anon, authenticated;
grant usage on schema public to authenticated;

grant select on public.categories, public.orders, public.order_items to authenticated;
grant select, insert, update on public.pickup_locations, public.products to authenticated;
grant select on public.profiles to authenticated;
grant update (full_name, phone, avatar_path, bio, updated_at) on public.profiles to authenticated;

-- Fungsi baru mendapat EXECUTE untuk PUBLIC (Postgres) serta anon dan authenticated (Supabase).
-- Cabut semuanya, termasuk fungsi trigger, lalu buka hanya empat RPC.
revoke execute on all functions in schema public from public, anon, authenticated;

grant execute on function
  public.get_catalog(double precision, double precision, text, smallint, integer, integer),
  public.get_farmer_map(double precision, double precision),
  public.place_orders(jsonb, jsonb),
  public.update_order_status(uuid, public.order_status, text)
to authenticated;
