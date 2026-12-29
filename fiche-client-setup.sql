-- Fiches clients : Snapchat privé + infos modifiables (à lancer une fois dans Supabase)

-- 1) Pseudo Snapchat, dans les notes privées (invisible pour le client)
alter table public.client_notes add column if not exists snap text;

-- 2) Le client peut modifier son nom et son téléphone, mais rien d'autre
create or replace function public.protect_profile_fields()
returns trigger language plpgsql set search_path = public as $$
begin
  if current_user not in ('authenticated', 'anon') or public.is_admin() then
    return new;
  end if;
  if tg_op = 'INSERT' then
    new.points   := 0;
    new.is_admin := false;
    new.is_manual := false;
    new.member_number := 'SH-' || lpad((floor(random() * 900000) + 100000)::int::text, 6, '0');
    new.name  := left(btrim(coalesce(new.name, '')), 80);
    new.phone := nullif(left(btrim(coalesce(new.phone, '')), 20), '');
  else
    new.points        := old.points;
    new.is_admin      := old.is_admin;
    new.is_manual     := old.is_manual;
    new.member_number := old.member_number;
    new.id            := old.id;
    new.email         := old.email;
    new.created_at    := old.created_at;
    new.name  := left(btrim(coalesce(new.name, '')), 80);
    new.phone := nullif(left(btrim(coalesce(new.phone, '')), 20), '');
  end if;
  return new;
end; $$;

-- 3) L'admin peut corriger nom / téléphone de tous les clients
--    (l'email seulement pour les cartes boutique : pour un compte en ligne c'est son identifiant)
create or replace function public.admin_modifier_client(p_member text, p_nom text, p_email text, p_tel text)
returns void language plpgsql security definer set search_path = public as $$
declare mail text := nullif(lower(btrim(coalesce(p_email, ''))), '');
begin
  if not public.is_admin() then raise exception 'NOT_ADMIN'; end if;
  if coalesce(btrim(p_nom), '') = '' then raise exception 'NOM_MANQUANT'; end if;
  if mail is not null and exists (select 1 from public.profiles where lower(email) = mail and member_number <> p_member) then
    raise exception 'EMAIL_EXISTE';
  end if;
  update public.profiles
     set name  = btrim(p_nom),
         email = case when is_manual then mail else email end,
         phone = nullif(btrim(coalesce(p_tel, '')), '')
   where member_number = p_member;
  if not found then raise exception 'CLIENT_INTROUVABLE'; end if;
end; $$;
