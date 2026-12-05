alter table public.locations
  alter column endereco drop not null;

create or replace view public.photographer_directory as
select
  photographers.profile_id,
  profiles.nome,
  photographers.especialidade
from public.photographers as photographers
join public.profiles as profiles on profiles.id = photographers.profile_id
where photographers.ativo = true;

create or replace view public.photographer_management_directory as
select
  photographers.profile_id,
  profiles.nome,
  photographers.especialidade,
  photographers.portfolio_url,
  photographers.ativo,
  photographers.created_at
from public.photographers as photographers
join public.profiles as profiles on profiles.id = photographers.profile_id;

create or replace view public.available_photographer_profiles as
select
  profiles.id,
  profiles.nome
from public.profiles as profiles
where profiles.role = 'cliente'
  and not exists (
    select 1
    from public.photographers as photographers
    where photographers.profile_id = profiles.id
  );

revoke all on public.photographer_directory from public, anon;
grant select on public.photographer_directory to authenticated;
revoke all on public.photographer_management_directory from public, anon;
grant select on public.photographer_management_directory to authenticated;
revoke all on public.available_photographer_profiles from public, anon;
grant select on public.available_photographer_profiles to authenticated;

drop policy if exists "services_write_admin" on public.services;
drop policy if exists "services_manage_authenticated" on public.services;
create policy "services_manage_authenticated"
  on public.services for all to authenticated
  using (true)
  with check (true);

drop policy if exists "locations_write_admin" on public.locations;
drop policy if exists "locations_manage_authenticated" on public.locations;
create policy "locations_manage_authenticated"
  on public.locations for all to authenticated
  using (true)
  with check (true);

drop policy if exists "photographers_write_admin" on public.photographers;
drop policy if exists "photographers_manage_authenticated" on public.photographers;
create policy "photographers_manage_authenticated"
  on public.photographers for all to authenticated
  using (true)
  with check (true);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, nome, role)
  values (
    new.id,
    coalesce(
      nullif(new.raw_user_meta_data ->> 'nome', ''),
      nullif(split_part(coalesce(new.email, new.phone, ''), '@', 1), ''),
      'Novo usuário'
    ),
    'cliente'
  );
  return new;
end;
$$;
