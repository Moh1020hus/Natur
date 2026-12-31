-- Anfragen an Baumpflegefirmen. Enthalten Kontaktdaten: lesbar nur für die
-- absendende Person und im Supabase-Dashboard. Der Betreiber leitet sie von Hand weiter.

create table public.care_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  tree_id uuid references public.trees (id) on delete set null,
  postcode text not null check (postcode ~ '^[0-9]{5}$'),
  problem text not null check (char_length(problem) between 5 and 1000),
  contact text not null check (char_length(contact) between 5 and 120),
  -- Zeitpunkt der Einwilligung zur Weitergabe, als Nachweis nach Art. 7 DSGVO.
  consent_at timestamptz not null default now(),
  -- Vom Betreiber beim Weiterleiten auszufüllen.
  forwarded_at timestamptz,
  forwarded_to text
);
create index care_requests_user_idx on public.care_requests (user_id);
create index care_requests_tree_idx on public.care_requests (tree_id);

revoke all on public.care_requests from anon, authenticated;
grant select on public.care_requests to authenticated;
grant insert (tree_id, postcode, problem, contact) on public.care_requests to authenticated;
alter table public.care_requests enable row level security;
create policy care_requests_read_own on public.care_requests for select to authenticated
  using (user_id = (select auth.uid()));
create policy care_requests_insert_own on public.care_requests for insert to authenticated
  with check (user_id = (select auth.uid()));

-- Übersicht für den Betreiber mit Baumdaten und Fotos. Das Schema ist nicht über die API erreichbar.
create schema operator;
revoke all on schema operator from public, anon, authenticated;
create view operator.care_requests as
select r.id, r.consent_at as requested_at, r.forwarded_at, r.forwarded_to,
  r.postcode, r.problem, r.contact,
  t.species, t.crown_diameter_m, t.trunk_girth_cm,
  extensions.st_y(t.location::extensions.geometry) as lat,
  extensions.st_x(t.location::extensions.geometry) as lon,
  (select array_agg(p.path order by p.created_at) from public.photos p where p.tree_id = t.id) as photo_paths
from public.care_requests r
left join public.trees t on t.id = r.tree_id
order by r.consent_at desc;
revoke all on operator.care_requests from public, anon, authenticated;
