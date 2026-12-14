-- T02 (1/5): enum dan tabel, ARCHITECTURE 4.3.
-- CHECK mengikuti 4.3 dan batas form di bagian 2, karena aplikasi menulis langsung ke database.
-- on delete cascade: akun uji dapat dihapus lewat dashboard (AK-07); datanya ikut terhapus.

create type public.user_role as enum ('farmer', 'buyer');
create type public.product_unit as enum ('kg', 'ikat', 'buah', 'pack');
create type public.order_status as enum ('pending', 'accepted', 'ready', 'completed', 'rejected', 'cancelled');

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role public.user_role not null,
  full_name text not null check (char_length(full_name) between 3 and 50),
  phone text not null check (phone ~ '^08[0-9]{8,11}$'),
  avatar_path text,
  bio text check (char_length(bio) <= 300),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.pickup_locations (
  farmer_id uuid primary key references public.profiles (id) on delete cascade,
  lat double precision not null,
  lng double precision not null,
  landmark text not null check (char_length(landmark) between 5 and 200),
  opening_hours text not null check (char_length(opening_hours) between 3 and 100),
  updated_at timestamptz not null default now()
);

create table public.categories (
  id smallint primary key,
  name text not null,
  sort_order smallint not null
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  farmer_id uuid not null references public.profiles (id) on delete cascade,
  category_id smallint not null references public.categories (id),
  name text not null check (char_length(name) between 3 and 50),
  description text check (char_length(description) <= 500),
  price integer not null check (price between 100 and 10000000),
  unit public.product_unit not null,
  unit_note text check (char_length(unit_note) <= 30),
  -- Tanpa batas atas 9.999: stok yang dikembalikan saat batal (PR-07) boleh melewatinya.
  stock integer not null check (stock >= 0),
  photo_paths text[] not null check (cardinality(photo_paths) between 1 and 3),
  is_active boolean not null default true,
  archived_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  buyer_id uuid not null references public.profiles (id) on delete cascade,
  farmer_id uuid not null references public.profiles (id) on delete cascade,
  status public.order_status not null default 'pending',
  note text check (char_length(note) <= 200),
  total integer not null,
  reason text check (char_length(reason) between 5 and 200),
  cancelled_by public.user_role,
  created_at timestamptz not null default now(),
  accepted_at timestamptz,
  ready_at timestamptz,
  completed_at timestamptz,
  cancelled_at timestamptz
);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  product_id uuid not null references public.products (id) on delete cascade,
  product_name text not null,
  unit public.product_unit not null,
  price integer not null,
  quantity integer not null check (quantity > 0),
  subtotal integer generated always as (price * quantity) stored
);

create index products_farmer_id_idx on public.products (farmer_id);
create index products_category_id_idx on public.products (category_id);
create index orders_buyer_id_created_at_idx on public.orders (buyer_id, created_at desc);
create index orders_farmer_id_created_at_idx on public.orders (farmer_id, created_at desc);
create index order_items_order_id_idx on public.order_items (order_id);
create index order_items_product_id_idx on public.order_items (product_id);
