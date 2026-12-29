-- Actualité du site (affiche montrée à l'arrivée) — déjà appliqué par Claude, à garder pour mémoire
create table if not exists public.actualite (
  id int primary key default 1 check (id = 1),
  active boolean not null default false,
  image_url text, titre text, bouton text, fin date,
  updated_at timestamptz not null default now()
);
alter table public.actualite enable row level security;
create policy actualite_lecture on public.actualite for select to anon, authenticated using (true);
create policy actualite_admin on public.actualite for all to authenticated using (public.is_admin()) with check (public.is_admin());
grant select on public.actualite to anon, authenticated;
grant insert, update on public.actualite to authenticated;
