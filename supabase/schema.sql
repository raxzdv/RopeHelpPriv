-- =====================================================================
-- RopeHelp · esquema para Supabase
-- Ejecutar completo en: Supabase > SQL Editor > New query > Run
-- =====================================================================

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------
-- Tablas
-- ---------------------------------------------------------------------

-- Perfil público del artista. Los datos privados (correo, contraseña)
-- viven en auth.users, que Supabase protege y no es accesible desde la web.
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 40),
  bio text not null default '' check (char_length(bio) <= 160),
  genre text not null default 'Indie',
  links jsonb not null default '{}'::jsonb,
  avatar_path text,
  banner_path text,
  banner_color text not null default '#B8441F' check (banner_color ~ '^#[0-9A-Fa-f]{6}$'),
  -- Consentimiento: versión aceptada de Términos y de Aviso de privacidad
  terms_version text not null,
  privacy_version text not null,
  consented_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.tracks (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 60),
  album text not null default '' check (char_length(album) <= 60),
  genre text not null,
  year int check (year between 1950 and 2030),
  duration numeric not null default 0 check (duration >= 0),
  cover_path text not null,
  audio_path text not null,
  views int not null default 0 check (views >= 0),
  likes_count int not null default 0 check (likes_count >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.likes (
  user_id uuid not null references public.profiles(id) on delete cascade,
  track_id uuid not null references public.tracks(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, track_id)
);

-- ---------------------------------------------------------------------
-- Creación de perfil al registrarse. No deja crear la cuenta sin
-- aceptar términos y aviso de privacidad.
-- ---------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(new.raw_user_meta_data->>'terms_version', '') = ''
     or coalesce(new.raw_user_meta_data->>'privacy_version', '') = '' then
    raise exception 'Debes aceptar los términos y el aviso de privacidad.';
  end if;

  insert into public.profiles (id, display_name, terms_version, privacy_version)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data->>'display_name', ''), 'Artista'),
    new.raw_user_meta_data->>'terms_version',
    new.raw_user_meta_data->>'privacy_version'
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------
-- Contador de likes: se mantiene solo desde el servidor
-- ---------------------------------------------------------------------
create or replace function public.sync_likes_count()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    update public.tracks set likes_count = likes_count + 1 where id = new.track_id;
  elsif tg_op = 'DELETE' then
    update public.tracks set likes_count = greatest(likes_count - 1, 0) where id = old.track_id;
  end if;
  return null;
end;
$$;

drop trigger if exists likes_count_sync on public.likes;
create trigger likes_count_sync
  after insert or delete on public.likes
  for each row execute function public.sync_likes_count();

-- ---------------------------------------------------------------------
-- Vistas: una por persona y canción al día. Nadie puede escribir la
-- tabla directamente; solo la función register_view suma.
-- ---------------------------------------------------------------------
create table if not exists public.track_views (
  user_id uuid not null references public.profiles(id) on delete cascade,
  track_id uuid not null references public.tracks(id) on delete cascade,
  day date not null default current_date,
  primary key (user_id, track_id, day)
);

alter table public.track_views enable row level security;
-- Sin políticas: ni anon ni authenticated pueden leer ni escribir esta tabla.

create or replace function public.register_view(p_track_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  n int;
begin
  if auth.uid() is null then
    return false;
  end if;

  insert into public.track_views (user_id, track_id)
  values (auth.uid(), p_track_id)
  on conflict do nothing;

  get diagnostics n = row_count;
  if n = 0 then
    return false; -- ya contó hoy
  end if;

  update public.tracks set views = views + 1 where id = p_track_id;
  return true;
end;
$$;

revoke all on function public.register_view(uuid) from public;
grant execute on function public.register_view(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- Reglas de acceso (RLS)
-- ---------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.tracks   enable row level security;
alter table public.likes    enable row level security;

-- Perfiles: cualquiera los ve; solo el dueño los edita
drop policy if exists "perfiles visibles" on public.profiles;
create policy "perfiles visibles" on public.profiles
  for select using (true);

drop policy if exists "editar mi perfil" on public.profiles;
create policy "editar mi perfil" on public.profiles
  for update to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Canciones: cualquiera las ve; solo el dueño sube y borra
drop policy if exists "canciones visibles" on public.tracks;
create policy "canciones visibles" on public.tracks
  for select using (true);

drop policy if exists "subir mis canciones" on public.tracks;
create policy "subir mis canciones" on public.tracks
  for insert to authenticated
  with check (auth.uid() = owner_id);

drop policy if exists "borrar mis canciones" on public.tracks;
create policy "borrar mis canciones" on public.tracks
  for delete to authenticated
  using (auth.uid() = owner_id);

-- Likes: cada quien administra solo los suyos
drop policy if exists "likes visibles" on public.likes;
create policy "likes visibles" on public.likes
  for select using (true);

drop policy if exists "dar mi like" on public.likes;
create policy "dar mi like" on public.likes
  for insert to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "quitar mi like" on public.likes;
create policy "quitar mi like" on public.likes
  for delete to authenticated
  using (auth.uid() = user_id);

-- ---------------------------------------------------------------------
-- Almacenamiento: portadas, banners, fotos y audio
-- Cada archivo va en una carpeta con el id del usuario: uid/...
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('covers', 'covers', true, 5242880,
     array['image/jpeg', 'image/png', 'image/webp']),
  ('audio', 'audio', true, 31457280,
     array['audio/mpeg', 'audio/mp3', 'audio/mp4', 'audio/x-m4a', 'audio/aac',
           'audio/wav', 'audio/x-wav', 'audio/ogg', 'audio/flac'])
on conflict (id) do nothing;

-- Lectura pública (las portadas y el audio son públicos por diseño)
drop policy if exists "archivos: leer covers" on storage.objects;
create policy "archivos: leer covers" on storage.objects
  for select using (bucket_id = 'covers');

drop policy if exists "archivos: leer audio" on storage.objects;
create policy "archivos: leer audio" on storage.objects
  for select using (bucket_id = 'audio');

-- Subir y borrar solo dentro de tu propia carpeta
drop policy if exists "archivos: subir covers" on storage.objects;
create policy "archivos: subir covers" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'covers' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "archivos: borrar covers" on storage.objects;
create policy "archivos: borrar covers" on storage.objects
  for delete to authenticated
  using (bucket_id = 'covers' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "archivos: subir audio" on storage.objects;
create policy "archivos: subir audio" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'audio' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "archivos: borrar audio" on storage.objects;
create policy "archivos: borrar audio" on storage.objects
  for delete to authenticated
  using (bucket_id = 'audio' and (storage.foldername(name))[1] = auth.uid()::text);
