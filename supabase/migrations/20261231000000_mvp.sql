-- Kronendach MVP: Schema, Zugriffsregeln, Funktionen.
-- Schreibzugriffe auf Bäume und Bewertungen laufen nur über Funktionen,
-- damit die Geschäftsregeln (3-m-Dublettenprüfung usw.) nicht umgangen werden können.

create extension if not exists postgis with schema extensions;
create extension if not exists citext with schema extensions;

-- ---------- Tabellen ----------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  pseudonym extensions.citext not null,
  created_at timestamptz not null default now(),
  constraint profiles_pseudonym_key unique (pseudonym),
  constraint profiles_pseudonym_length check (char_length(pseudonym::text) between 3 and 24),
  constraint profiles_pseudonym_trimmed check (pseudonym::text = btrim(pseudonym::text))
);

-- created_by/user_id werden bei Kontolöschung NULL: Beiträge bleiben anonym erhalten.
create table public.trees (
  id uuid primary key default gen_random_uuid(),
  species text not null check (char_length(species) between 2 and 40),
  location extensions.geography(Point, 4326) not null,
  crown_diameter_m smallint not null default 6 check (crown_diameter_m between 1 and 40),
  trunk_girth_cm smallint check (trunk_girth_cm between 5 and 1500),
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);
create index trees_location_idx on public.trees using gist (location);
create index trees_created_by_idx on public.trees (created_by);

create table public.ratings (
  id uuid primary key default gen_random_uuid(),
  tree_id uuid not null references public.trees (id) on delete cascade,
  user_id uuid references public.profiles (id) on delete set null,
  condition smallint not null check (condition between 0 and 4),
  comment text not null default '' check (char_length(comment) <= 400),
  updated_at timestamptz not null default now(),
  constraint ratings_one_per_user unique (tree_id, user_id)
);
create index ratings_user_idx on public.ratings (user_id);

create table public.photos (
  id uuid primary key default gen_random_uuid(),
  tree_id uuid not null references public.trees (id) on delete cascade,
  path text not null unique,
  uploaded_by uuid default auth.uid() references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  constraint photos_path_format check (path ~ ('^' || tree_id::text || '/[0-9a-f-]{36}\.jpg$'))
);
create index photos_tree_idx on public.photos (tree_id);
create index photos_uploaded_by_idx on public.photos (uploaded_by);

create table public.feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid default auth.uid() references public.profiles (id) on delete cascade,
  kind text not null check (kind in ('praise', 'criticism', 'bug')),
  category text check (char_length(category) <= 60),
  tree_id uuid references public.trees (id) on delete set null,
  message text not null check (char_length(message) between 5 and 1000),
  created_at timestamptz not null default now()
);
create index feedback_user_idx on public.feedback (user_id);
create index feedback_tree_idx on public.feedback (tree_id);

-- ---------- Rechte und Row Level Security ----------
revoke all on public.profiles, public.trees, public.ratings, public.photos, public.feedback
  from anon, authenticated;
grant select on public.profiles, public.trees, public.ratings, public.photos to authenticated;
grant update (pseudonym) on public.profiles to authenticated;
grant insert (tree_id, path), delete on public.photos to authenticated;
grant insert (kind, category, tree_id, message) on public.feedback to authenticated;

alter table public.profiles enable row level security;
alter table public.trees enable row level security;
alter table public.ratings enable row level security;
alter table public.photos enable row level security;
alter table public.feedback enable row level security;

create policy profiles_read on public.profiles for select to authenticated using (true);
create policy profiles_update_own on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy trees_read on public.trees for select to authenticated using (true);
create policy ratings_read on public.ratings for select to authenticated using (true);
create policy photos_read on public.photos for select to authenticated using (true);
create policy photos_insert_own on public.photos for insert to authenticated
  with check (uploaded_by = (select auth.uid()));
create policy photos_delete_own on public.photos for delete to authenticated
  using (uploaded_by = (select auth.uid()));
create policy feedback_insert_own on public.feedback for insert to authenticated
  with check (user_id = (select auth.uid()));

-- ---------- Funktionen ----------
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, pseudonym)
  values (new.id, btrim(new.raw_user_meta_data ->> 'pseudonym')::extensions.citext);
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Vor der Registrierung aufrufbar (auch ohne Login), verrät nur frei/vergeben.
create function public.pseudonym_available(p_pseudonym text) returns boolean
language sql stable security definer set search_path = '' as $$
  select not exists (
    select 1 from public.profiles
    where lower(pseudonym::text) = lower(btrim(p_pseudonym)));
$$;

create function public.limit_photos_per_tree() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform 1 from public.trees where id = new.tree_id for update;
  if (select count(*) from public.photos where tree_id = new.tree_id) >= 10 then
    raise exception 'too_many_photos' using errcode = 'P0001';
  end if;
  return new;
end $$;
create trigger photos_limit before insert on public.photos
  for each row execute function public.limit_photos_per_tree();

create function public.create_tree(
  p_species text, p_lat double precision, p_lon double precision,
  p_crown_diameter_m int, p_trunk_girth_cm int, p_condition int, p_comment text
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_loc extensions.geography;
  v_id uuid;
begin
  if v_user is null then raise exception 'not_authenticated' using errcode = 'P0001'; end if;
  if p_lat is null or p_lon is null or p_lat not between -90 and 90 or p_lon not between -180 and 180 then
    raise exception 'invalid_location' using errcode = 'P0001';
  end if;
  v_loc := extensions.st_setsrid(extensions.st_makepoint(p_lon, p_lat), 4326)::extensions.geography;
  -- Verhindert, dass zwei gleichzeitige Anfragen denselben Baum doppelt anlegen.
  perform pg_advisory_xact_lock(hashtext('create_tree'));
  if exists (select 1 from public.trees t where extensions.st_dwithin(t.location, v_loc, 3)) then
    raise exception 'duplicate_tree' using errcode = 'P0001';
  end if;
  insert into public.trees (species, location, crown_diameter_m, trunk_girth_cm, created_by)
  values (btrim(p_species), v_loc, coalesce(p_crown_diameter_m, 6), p_trunk_girth_cm, v_user)
  returning id into v_id;
  insert into public.ratings (tree_id, user_id, condition, comment)
  values (v_id, v_user, p_condition, btrim(coalesce(p_comment, '')));
  return v_id;
end $$;

create function public.rate_tree(p_tree_id uuid, p_condition int, p_comment text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not_authenticated' using errcode = 'P0001'; end if;
  insert into public.ratings (tree_id, user_id, condition, comment)
  values (p_tree_id, auth.uid(), p_condition, btrim(coalesce(p_comment, '')))
  on conflict (tree_id, user_id) do update
    set condition = excluded.condition, comment = excluded.comment, updated_at = now();
end $$;

create function public.trees_nearby(
  p_lat double precision, p_lon double precision, p_radius_m double precision
) returns table (
  id uuid, species text, lat double precision, lon double precision,
  crown_diameter_m int, trunk_girth_cm int, created_by_name text, created_at timestamptz,
  avg_condition double precision, rating_count int, distance_m double precision
)
language sql stable security invoker set search_path = '' as $$
  with here as (
    select extensions.st_setsrid(extensions.st_makepoint(p_lon, p_lat), 4326)::extensions.geography as g
  ), near as (
    select t.*, extensions.st_distance(t.location, here.g) as dist
    from public.trees t, here
    where extensions.st_dwithin(t.location, here.g, least(p_radius_m, 20000))
    order by dist limit 300
  )
  select n.id, n.species,
    extensions.st_y(n.location::extensions.geometry), extensions.st_x(n.location::extensions.geometry),
    n.crown_diameter_m::int, n.trunk_girth_cm::int, p.pseudonym::text, n.created_at,
    r.avg_condition, r.rating_count, n.dist
  from near n
  left join public.profiles p on p.id = n.created_by
  cross join lateral (
    select avg(condition)::double precision as avg_condition, count(*)::int as rating_count
    from public.ratings where tree_id = n.id
  ) r
  order by n.dist;
$$;

-- Art. 17 DSGVO: löscht Konto, Profil und Feedback; Bäume und Bewertungen bleiben ohne Personenbezug.
create function public.delete_account() returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not_authenticated' using errcode = 'P0001'; end if;
  delete from auth.users where id = auth.uid();
end $$;

revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function public.pseudonym_available(text) to anon, authenticated;
grant execute on function
  public.create_tree(text, double precision, double precision, int, int, int, text),
  public.rate_tree(uuid, int, text),
  public.trees_nearby(double precision, double precision, double precision),
  public.delete_account()
  to authenticated;

-- ---------- Foto-Speicher ----------
-- Öffentlich lesbar (günstiges CDN-Caching), Pfade sind nicht erratbar.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('tree-photos', 'tree-photos', true, 1048576, array['image/jpeg'])
on conflict (id) do nothing;

-- Hochladen geht nur, wenn vorher eine eigene Zeile in photos angelegt wurde (max. 10 je Baum).
create policy tree_photos_upload on storage.objects for insert to authenticated
  with check (
    bucket_id = 'tree-photos'
    and exists (
      select 1 from public.photos p
      where p.path = storage.objects.name and p.uploaded_by = (select auth.uid())
    )
  );
