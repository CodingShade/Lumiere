insert into public.services (nome, descricao, duracao_min, preco, fotos_entregues)
select seed.nome, seed.descricao, seed.duracao_min, seed.preco, seed.fotos_entregues
from (values
  ('Ensaio Essencial', 'Um registro leve e natural para guardar seus momentos.', 60, 350.00, 15),
  ('Ensaio Afeto', 'Uma sessão especial para casais, famílias e encontros.', 90, 590.00, 30),
  ('Ensaio Editorial', 'Uma experiência autoral com direção e produção cuidadosa.', 120, 890.00, 45)
) as seed(nome, descricao, duracao_min, preco, fotos_entregues)
where not exists (
  select 1 from public.services existing where existing.nome = seed.nome
);

insert into public.locations (nome, endereco, tipo)
select seed.nome, seed.endereco, seed.tipo::public.location_type
from (values
  ('Estúdio Lumiere', 'Rua das Flores, 120 - Centro', 'estudio'),
  ('Jardim das Palmeiras', 'Av. das Palmeiras, 500 - Jardim', 'externo')
) as seed(nome, endereco, tipo)
where not exists (
  select 1 from public.locations existing where existing.nome = seed.nome
);

with demo_users (id, email, nome, especialidade) as (
  values
    ('00000000-0000-4000-8000-000000000001'::uuid, 'ana.demo@lumiere.example.com', 'Ana Clara Souza', 'Retratos e família'),
    ('00000000-0000-4000-8000-000000000002'::uuid, 'bruno.demo@lumiere.example.com', 'Bruno Martins', 'Eventos e retratos'),
    ('00000000-0000-4000-8000-000000000003'::uuid, 'camila.demo@lumiere.example.com', 'Camila Rocha', 'Casais e lifestyle')
)
insert into auth.users (
  instance_id,
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at
)
select
  '00000000-0000-0000-0000-000000000000'::uuid,
  demo.id,
  'authenticated',
  'authenticated',
  demo.email,
  '',
  now(),
  jsonb_build_object('provider', 'email', 'providers', jsonb_build_array('email'), 'lumiere_demo_photographer', true),
  jsonb_build_object('nome', demo.nome),
  now(),
  now()
from demo_users as demo
where not exists (
  select 1
  from auth.users as existing
  where lower(existing.email) = demo.email
)
on conflict do nothing;

with demo_users (email, nome, especialidade) as (
  values
    ('ana.demo@lumiere.example.com', 'Ana Clara Souza', 'Retratos e família'),
    ('bruno.demo@lumiere.example.com', 'Bruno Martins', 'Eventos e retratos'),
    ('camila.demo@lumiere.example.com', 'Camila Rocha', 'Casais e lifestyle')
)
insert into public.profiles (id, nome, role)
select users.id, demo.nome, 'fotografo'
from demo_users as demo
join auth.users as users on lower(users.email) = demo.email
where users.raw_app_meta_data ->> 'lumiere_demo_photographer' = 'true'
on conflict (id) do update
  set nome = excluded.nome,
      role = excluded.role;

with demo_users (email, nome, especialidade) as (
  values
    ('ana.demo@lumiere.example.com', 'Ana Clara Souza', 'Retratos e família'),
    ('bruno.demo@lumiere.example.com', 'Bruno Martins', 'Eventos e retratos'),
    ('camila.demo@lumiere.example.com', 'Camila Rocha', 'Casais e lifestyle')
)
insert into public.photographers (profile_id, especialidade, portfolio_url, ativo)
select profiles.id, demo.especialidade, null, true
from demo_users as demo
join auth.users as users on lower(users.email) = demo.email
join public.profiles as profiles on profiles.id = users.id
where users.raw_app_meta_data ->> 'lumiere_demo_photographer' = 'true'
on conflict (profile_id) do update
  set especialidade = excluded.especialidade,
      portfolio_url = excluded.portfolio_url,
      ativo = excluded.ativo;
