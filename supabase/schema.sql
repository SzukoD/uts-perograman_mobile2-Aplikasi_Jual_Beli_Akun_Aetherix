-- =====================================================================
--  AETHERIX - Skema Supabase Lengkap (Buyer, Seller, Admin, Rating, Chat)
--  Dashboard Supabase -> SQL Editor -> New query -> paste -> Run
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------- PROFILES
create table if not exists public.profiles (
  id                 uuid primary key references auth.users(id) on delete cascade,
  full_name          text not null default '',
  email              text,
  phone              text,
  role               text not null default 'buyer' check (role in ('buyer','seller','admin')),
  store_name         text,
  avatar_url         text,
  is_verified_seller boolean not null default false,
  is_banned          boolean not null default false,
  created_at         timestamptz not null default now()
);

alter table public.profiles add column if not exists is_verified_seller boolean not null default false;
alter table public.profiles add column if not exists is_banned boolean not null default false;

do $$
declare c text;
begin
  for c in
    select conname from pg_constraint
    where conrelid = 'public.profiles'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%role%'
  loop
    execute format('alter table public.profiles drop constraint %I', c);
  end loop;
  alter table public.profiles
    add constraint profiles_role_check check (role in ('buyer','seller','admin'));
end $$;

create or replace function public.is_admin()
returns boolean language sql security definer stable set search_path = public as $$
  select exists (
    select 1 from public.profiles where id = auth.uid() and role = 'admin'
  );
$$;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name, email, phone, role, store_name)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data->>'full_name', ''), split_part(coalesce(new.email,'Gamer'), '@', 1)),
    new.email,
    new.raw_user_meta_data->>'phone',
    case when new.raw_user_meta_data->>'role' = 'seller' then 'seller' else 'buyer' end,
    new.raw_user_meta_data->>'store_name'
  )
  on conflict (id) do update set email = excluded.email;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Backfill akun lama agar tidak gagal login ke beranda
insert into public.profiles (id, full_name, email, phone, role, store_name)
select
  u.id,
  coalesce(nullif(u.raw_user_meta_data->>'full_name', ''), split_part(coalesce(u.email,'Gamer'), '@', 1)),
  u.email,
  u.raw_user_meta_data->>'phone',
  case when u.raw_user_meta_data->>'role' = 'seller' then 'seller' else 'buyer' end,
  u.raw_user_meta_data->>'store_name'
from auth.users u
on conflict (id) do nothing;

create or replace function public.profiles_lock_role()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not public.is_admin() then
    new.role := old.role;
    new.is_verified_seller := old.is_verified_seller;
    new.is_banned := old.is_banned;
  end if;
  return new;
end $$;

drop trigger if exists profiles_lock_role on public.profiles;
create trigger profiles_lock_role before update on public.profiles
  for each row execute function public.profiles_lock_role();

-- ---------------------------------------------------------------- PRODUCTS
create table if not exists public.products (
  id          uuid primary key default gen_random_uuid(),
  seller_id   uuid not null references public.profiles(id) on delete cascade,
  title       text not null check (char_length(title) between 5 and 80),
  category    text not null default 'akun' check (category in ('akun','item','topup')),
  game        text not null default '',
  price       bigint not null check (price >= 1000),
  description text not null default '',
  image_url   text,
  stock       int  not null default 1 check (stock >= 0),
  created_at  timestamptz not null default now()
);
create index if not exists products_seller_idx on public.products(seller_id);
create index if not exists products_game_idx on public.products(game);

-- ---------------------------------------------------------- WISHLIST & CART
create table if not exists public.wishlist (
  user_id    uuid not null references public.profiles(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, product_id)
);

create table if not exists public.cart_items (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  qty        int  not null default 1 check (qty >= 1),
  created_at timestamptz not null default now(),
  unique (user_id, product_id)
);

-- ------------------------------------------------------------------ ORDERS
create table if not exists public.orders (
  id             uuid primary key default gen_random_uuid(),
  buyer_id       uuid not null references public.profiles(id) on delete cascade,
  seller_id      uuid not null references public.profiles(id) on delete cascade,
  product_id     uuid references public.products(id) on delete set null,
  product_title  text not null,
  product_image  text,
  price          bigint not null,
  qty            int not null check (qty >= 1),
  total          bigint not null,
  payment_method text not null,
  status         text not null default 'menunggu'
                 check (status in ('menunggu','diproses','selesai','dibatalkan')),
  buyer_name     text not null default 'Pembeli',
  seller_name    text not null default 'Penjual',
  created_at     timestamptz not null default now()
);
create index if not exists orders_buyer_idx  on public.orders(buyer_id);
create index if not exists orders_seller_idx on public.orders(seller_id);

-- ----------------------------------------------------------------- REVIEWS
create table if not exists public.reviews (
  id          uuid primary key default gen_random_uuid(),
  order_id    uuid not null unique references public.orders(id) on delete cascade,
  product_id  uuid references public.products(id) on delete cascade,
  seller_id   uuid not null references public.profiles(id) on delete cascade,
  buyer_id    uuid not null references public.profiles(id) on delete cascade,
  buyer_name  text not null default 'Pembeli',
  rating      int  not null check (rating between 1 and 5),
  comment     text not null default '',
  created_at  timestamptz not null default now()
);
create index if not exists reviews_product_idx on public.reviews(product_id);
create index if not exists reviews_seller_idx  on public.reviews(seller_id);

-- --------------------------------------------------------------- MESSAGES
create table if not exists public.messages (
  id          uuid primary key default gen_random_uuid(),
  sender_id   uuid not null references public.profiles(id) on delete cascade,
  receiver_id uuid not null references public.profiles(id) on delete cascade,
  content     text not null check (char_length(content) between 1 and 1000),
  is_read     boolean not null default false,
  created_at  timestamptz not null default now(),
  check (sender_id <> receiver_id)
);
create index if not exists messages_sender_idx   on public.messages(sender_id);
create index if not exists messages_receiver_idx on public.messages(receiver_id);

-- ----------------------------------------------------------- NOTIFICATIONS
create table if not exists public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles(id) on delete cascade,
  title      text not null,
  body       text not null default '',
  type       text not null default 'system',
  is_read    boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_idx on public.notifications(user_id);

-- =====================================================================
--  TRIGGER LOGIKA BISNIS
-- =====================================================================
create or replace function public.orders_before_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare p record;
begin
  select * into p from public.products where id = new.product_id for update;
  if not found then raise exception 'Produk tidak ditemukan'; end if;
  if p.seller_id = new.buyer_id then
    raise exception 'Kamu tidak bisa membeli produk sendiri';
  end if;
  if new.qty < 1 then raise exception 'Jumlah tidak valid'; end if;
  if p.stock < new.qty then
    raise exception 'Stok "%" tidak mencukupi (tersisa %)', p.title, p.stock;
  end if;
  update public.products set stock = stock - new.qty where id = p.id;
  new.seller_id := p.seller_id;
  new.price     := p.price;
  new.total     := p.price * new.qty;
  new.status    := 'menunggu';
  return new;
end $$;
drop trigger if exists orders_before_insert on public.orders;
create trigger orders_before_insert before insert on public.orders
  for each row execute function public.orders_before_insert();

create or replace function public.orders_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.notifications (user_id, title, body, type)
  values (new.seller_id, 'Pesanan baru masuk',
          new.buyer_name || ' memesan "' || new.product_title || '" (' || new.qty || 'x)', 'order');
  return new;
end $$;
drop trigger if exists orders_after_insert on public.orders;
create trigger orders_after_insert after insert on public.orders
  for each row execute function public.orders_after_insert();

create or replace function public.orders_before_update()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  new.buyer_id := old.buyer_id;   new.seller_id := old.seller_id;
  new.product_id := old.product_id; new.price := old.price;
  new.qty := old.qty;             new.total := old.total;
  new.payment_method := old.payment_method;

  if new.status = old.status then return new; end if;
  if auth.uid() is null or public.is_admin() then return new; end if;

  if auth.uid() = old.buyer_id then
    if not (old.status = 'menunggu' and new.status = 'dibatalkan') then
      raise exception 'Pembeli hanya dapat membatalkan pesanan yang belum diproses';
    end if;
  elsif auth.uid() = old.seller_id then
    if not ((old.status = 'menunggu' and new.status in ('diproses','dibatalkan'))
         or (old.status = 'diproses' and new.status in ('selesai','dibatalkan'))) then
      raise exception 'Perubahan status tidak valid';
    end if;
  else
    raise exception 'Tidak diizinkan';
  end if;
  return new;
end $$;
drop trigger if exists orders_before_update on public.orders;
create trigger orders_before_update before update on public.orders
  for each row execute function public.orders_before_update();

create or replace function public.orders_after_update()
returns trigger language plpgsql security definer set search_path = public as $$
declare label text;
begin
  if new.status = old.status then return new; end if;

  if new.status = 'dibatalkan' and new.product_id is not null then
    update public.products set stock = stock + new.qty where id = new.product_id;
  end if;

  label := case new.status
    when 'diproses'   then 'sedang diproses oleh penjual'
    when 'selesai'    then 'telah selesai'
    when 'dibatalkan' then 'dibatalkan'
    else new.status end;

  insert into public.notifications (user_id, title, body, type)
  values (new.buyer_id, 'Status pesanan diperbarui',
          'Pesanan ' || new.product_title || ' ' || label, 'order');

  if new.status = 'dibatalkan' and auth.uid() = new.buyer_id then
    insert into public.notifications (user_id, title, body, type)
    values (new.seller_id, 'Pesanan dibatalkan',
            new.buyer_name || ' membatalkan pesanan ' || new.product_title, 'order');
  end if;
  return new;
end $$;
drop trigger if exists orders_after_update on public.orders;
create trigger orders_after_update after update on public.orders
  for each row execute function public.orders_after_update();

create or replace function public.reviews_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.notifications (user_id, title, body, type)
  values (
    new.seller_id,
    'Ulasan baru (' || new.rating || '★)',
    new.buyer_name || ': ' || coalesce(nullif(left(new.comment, 100), ''), 'Memberikan rating ' || new.rating || ' bintang'),
    'order'
  );
  return new;
end $$;
drop trigger if exists reviews_after_insert on public.reviews;
create trigger reviews_after_insert after insert on public.reviews
  for each row execute function public.reviews_after_insert();

create or replace function public.messages_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare sname text;
begin
  select coalesce(nullif(store_name,''), full_name) into sname
    from public.profiles where id = new.sender_id;
  insert into public.notifications (user_id, title, body, type)
  values (new.receiver_id, 'Pesan baru dari ' || coalesce(sname,'pengguna'),
          left(new.content, 120), 'chat');
  return new;
end $$;
drop trigger if exists messages_after_insert on public.messages;
create trigger messages_after_insert after insert on public.messages
  for each row execute function public.messages_after_insert();

-- =====================================================================
--  ROW LEVEL SECURITY
-- =====================================================================
alter table public.profiles      enable row level security;
alter table public.products      enable row level security;
alter table public.wishlist      enable row level security;
alter table public.cart_items    enable row level security;
alter table public.orders        enable row level security;
alter table public.reviews       enable row level security;
alter table public.messages      enable row level security;
alter table public.notifications enable row level security;

drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select to authenticated using (true);
drop policy if exists profiles_insert on public.profiles;
create policy profiles_insert on public.profiles for insert to authenticated
  with check (id = auth.uid() and role in ('buyer','seller'));
drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles for update to authenticated
  using (id = auth.uid() or public.is_admin())
  with check (id = auth.uid() or public.is_admin());

drop policy if exists products_select on public.products;
create policy products_select on public.products for select to authenticated using (true);
drop policy if exists products_insert on public.products;
create policy products_insert on public.products for insert to authenticated
  with check (seller_id = auth.uid()
    and exists (select 1 from public.profiles where id = auth.uid() and role = 'seller'));
drop policy if exists products_update on public.products;
create policy products_update on public.products for update to authenticated
  using (seller_id = auth.uid() or public.is_admin())
  with check (seller_id = auth.uid() or public.is_admin());
drop policy if exists products_delete on public.products;
create policy products_delete on public.products for delete to authenticated
  using (seller_id = auth.uid() or public.is_admin());

drop policy if exists wishlist_all on public.wishlist;
create policy wishlist_all on public.wishlist for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists cart_all on public.cart_items;
create policy cart_all on public.cart_items for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists orders_select on public.orders;
create policy orders_select on public.orders for select to authenticated
  using (buyer_id = auth.uid() or seller_id = auth.uid() or public.is_admin());
drop policy if exists orders_insert on public.orders;
create policy orders_insert on public.orders for insert to authenticated
  with check (buyer_id = auth.uid());
drop policy if exists orders_update on public.orders;
create policy orders_update on public.orders for update to authenticated
  using (buyer_id = auth.uid() or seller_id = auth.uid() or public.is_admin());

drop policy if exists reviews_select on public.reviews;
create policy reviews_select on public.reviews for select to authenticated using (true);
drop policy if exists reviews_insert on public.reviews;
create policy reviews_insert on public.reviews for insert to authenticated
  with check (
    buyer_id = auth.uid()
    and exists (
      select 1 from public.orders
      where id = order_id and buyer_id = auth.uid() and status = 'selesai'
    )
  );
drop policy if exists reviews_delete on public.reviews;
create policy reviews_delete on public.reviews for delete to authenticated
  using (buyer_id = auth.uid() or public.is_admin());

drop policy if exists messages_select on public.messages;
create policy messages_select on public.messages for select to authenticated
  using (sender_id = auth.uid() or receiver_id = auth.uid());
drop policy if exists messages_insert on public.messages;
create policy messages_insert on public.messages for insert to authenticated
  with check (sender_id = auth.uid());
drop policy if exists messages_update on public.messages;
create policy messages_update on public.messages for update to authenticated
  using (receiver_id = auth.uid());

drop policy if exists notif_select on public.notifications;
create policy notif_select on public.notifications for select to authenticated
  using (user_id = auth.uid());
drop policy if exists notif_insert_admin on public.notifications;
create policy notif_insert_admin on public.notifications for insert to authenticated
  with check (public.is_admin());
drop policy if exists notif_update on public.notifications;
create policy notif_update on public.notifications for update to authenticated
  using (user_id = auth.uid());
drop policy if exists notif_delete on public.notifications;
create policy notif_delete on public.notifications for delete to authenticated
  using (user_id = auth.uid());

-- =====================================================================
--  STORAGE (gambar produk)
-- =====================================================================
insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', true)
on conflict (id) do nothing;

drop policy if exists "product images read" on storage.objects;
create policy "product images read" on storage.objects for select
  using (bucket_id = 'product-images');
drop policy if exists "product images upload" on storage.objects;
create policy "product images upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'product-images'
              and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "product images delete" on storage.objects;
create policy "product images delete" on storage.objects for delete to authenticated
  using (bucket_id = 'product-images'
         and (storage.foldername(name))[1] = auth.uid()::text);

-- =====================================================================
--  REALTIME
-- =====================================================================
do $$
begin
  begin alter publication supabase_realtime add table public.messages;      exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.notifications; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.orders;        exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.reviews;       exception when duplicate_object then null; end;
end $$;
