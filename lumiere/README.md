# Lumiere

Aplicação web para apresentação e agendamento de ensaios fotográficos. O sistema reúne o catálogo de serviços, fotógrafos e locais, além de uma área autenticada para clientes, fotógrafos e administradores.

Este documento descreve os requisitos, a instalação, a configuração do Supabase, os recursos disponíveis e os procedimentos para executar e validar o projeto.

## Sumário

- [Visão geral](#visão-geral)
- [Tecnologias](#tecnologias)
- [Requisitos](#requisitos)
- [Instalação local](#instalação-local)
- [Configuração do Supabase](#configuração-do-supabase)
- [Variáveis de ambiente](#variáveis-de-ambiente)
- [Contas, autenticação e permissões](#contas-autenticação-e-permissões)
- [Funcionalidades e rotas](#funcionalidades-e-rotas)
- [Modelo de dados](#modelo-de-dados)
- [Comandos disponíveis](#comandos-disponíveis)
- [Estrutura do projeto](#estrutura-do-projeto)
- [Solução de problemas](#solução-de-problemas)
- [Segurança e publicação](#segurança-e-publicação)
- [Limitações conhecidas](#limitações-conhecidas)

## Visão geral

O Lumiere foi desenvolvido para demonstrar um fluxo de agendamento de ensaios fotográficos de ponta a ponta:

1. A pessoa visitante consulta a apresentação e os serviços disponíveis.
2. O cliente cria uma conta e confirma o endereço de e-mail quando a confirmação estiver habilitada no Supabase.
3. O cliente solicita um ensaio escolhendo serviço, fotógrafo, local, data e horário.
4. A equipe acompanha as solicitações e atualiza o status do agendamento.
5. Administradores mantêm os cadastros e as permissões na área administrativa.

O horário de agendamento é apresentado no fuso de Brasília (`America/Sao_Paulo`). A disponibilidade é protegida no banco contra conflitos de horário do fotógrafo e do local.

## Tecnologias

- [Next.js 16](https://nextjs.org/) com App Router e Server Actions
- [React 19](https://react.dev/) e [TypeScript](https://www.typescriptlang.org/)
- [Tailwind CSS 4](https://tailwindcss.com/)
- [Supabase](https://supabase.com/): PostgreSQL, Auth, Row Level Security (RLS) e API
- [Zod](https://zod.dev/) para validação de dados
- React Hook Form para formulários
- date-fns e date-fns-tz para datas e fusos horários

## Requisitos

- Node.js 22 ou superior (recomendado: versão LTS suportada pelo Next.js).
- npm, incluído na instalação padrão do Node.js.
- Um projeto Supabase com acesso ao Dashboard e ao SQL Editor.
- Git, caso deseje clonar o repositório.

## Instalação local

Na raiz do repositório, entre na pasta da aplicação:

```powershell
cd lumiere
```

Instale as dependências:

```powershell
npm install
```

Crie o arquivo local de variáveis de ambiente:

```powershell
Copy-Item .env.example .env.local
```

Preencha `.env.local` com os dados do Supabase conforme a seção [Variáveis de ambiente](#variáveis-de-ambiente). Esse arquivo é local e não deve ser enviado ao Git.

Depois de preparar o banco seguindo [Configuração do Supabase](#configuração-do-supabase), inicie o servidor de desenvolvimento:

```powershell
npm run dev
```

Abra <http://localhost:3000>. Caso a porta já esteja ocupada, o Next.js poderá iniciar em outra porta e informará o endereço no terminal. Use a URL informada também nas configurações de redirecionamento do Supabase.

Para encerrar o servidor, pressione `Ctrl+C` no terminal em que `npm run dev` está rodando.

## Configuração do Supabase

### 1. Criar e configurar o projeto

Crie um projeto no Supabase e localize a URL e a chave pública em **Project Settings → API** (a localização exata dos menus pode variar conforme a versão do Dashboard).

### 2. Criar as tabelas e políticas

No **SQL Editor**, execute os arquivos do diretório `supabase` nesta ordem:

1. [`supabase/schema.sql`](./supabase/schema.sql) — cria enums, tabelas, índices, trigger de perfil, função de leitura do papel, view de fotógrafos ativos, grants e políticas RLS.
2. [`supabase/functions.sql`](./supabase/functions.sql) — cria as RPCs usadas para vincular e desvincular fotógrafos e para a criação controlada de contas de demonstração.
3. [`supabase/seed.sql`](./supabase/seed.sql) — insere serviços, locais e três fotógrafos de demonstração disponíveis para todos os clientes autenticados.

Execute o schema apenas uma vez em uma instalação nova. Execute `seed.sql` após schema e funções; ele pode ser executado novamente com segurança para garantir os dados de exemplo. Se estiver atualizando um banco já existente, faça backup e execute [`supabase/fixes.sql`](./supabase/fixes.sql) e `supabase/functions.sql` para aplicar as permissões e views atualizadas.

### 3. Configurar autenticação e URLs

Em **Authentication → URL Configuration**:

- Configure **Site URL** para `http://localhost:3000` durante o desenvolvimento.
- Adicione `http://localhost:3000/auth/callback` às URLs de redirecionamento permitidas.
- Se o servidor iniciar em outra porta, por exemplo `3001`, adicione também a URL correspondente com essa porta.
- Em produção, configure o domínio real da aplicação e suas URLs de callback HTTPS.

O cadastro usa Supabase Auth. Quando a confirmação por e-mail está ligada, o usuário recebe um link que retorna à rota `/auth/callback`.

### 4. Configurar envio de e-mail

O SMTP padrão disponibilizado pelo Supabase é limitado para testes e pode não enviar para todos os endereços. Para uma entrega confiável, configure um provedor SMTP em **Authentication → SMTP Settings** e confira os limites em **Authentication → Rate Limits**. Se não chegar o e-mail:

- Confira spam, promoções e filtros do provedor de e-mail.
- Verifique se a conta já aparece em **Authentication → Users** e se está confirmada.
- Consulte os logs de Auth no Dashboard.
- Confirme o SMTP, os limites de envio e a URL de redirecionamento.

Durante desenvolvimento local, a confirmação pode ser desabilitada nas opções do provedor de e-mail do Supabase. Faça isso apenas em ambiente de teste; em produção, mantenha as políticas adequadas de confirmação.

## Variáveis de ambiente

Configure `.env.local` na pasta `lumiere`:

| Variável | Obrigatória | Uso |
|---|---:|---|
| `NEXT_PUBLIC_SUPABASE_URL` | Sim | URL do projeto Supabase. |
| `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | Sim* | Chave pública publishable do Supabase. |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Sim* | Chave pública anon legada; use como alternativa à publishable. |
| `SUPABASE_SERVICE_ROLE_KEY` | Não | Acesso administrativo no servidor usado somente para criar fotógrafos de demonstração. |

`*` Configure uma das duas chaves públicas. A aplicação aceita ambas e prioriza a chave anon se as duas estiverem preenchidas.

Exemplo de formato (substitua pelos valores do seu projeto; não use os valores de exemplo literalmente):

```dotenv
NEXT_PUBLIC_SUPABASE_URL=https://seu-projeto.supabase.co
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=sua-chave-publica
NEXT_PUBLIC_SUPABASE_ANON_KEY=
SUPABASE_SERVICE_ROLE_KEY=
```

As variáveis com prefixo `NEXT_PUBLIC_` são disponibilizadas ao navegador e devem conter somente dados públicos apropriados. **Nunca** coloque a chave `service_role`, senha de banco, token SMTP ou outra credencial privada em uma variável `NEXT_PUBLIC_`, no código-fonte, em capturas de tela ou no repositório.

Após alterar `.env.local`, reinicie o servidor de desenvolvimento.

## Contas, autenticação e permissões

### Cadastro e login

- O cadastro público cria uma conta pelo Supabase Auth.
- Um trigger do banco cria o perfil correspondente com o papel inicial `cliente`.
- O login é feito com e-mail e senha.
- O callback de confirmação de e-mail está em `/auth/callback`.
- A sessão é atualizada pelo proxy do Next.js e as rotas privadas são protegidas por autenticação e papel.

### Papéis disponíveis

| Papel | Permissões principais |
|---|---|
| `cliente` | Solicitar e acompanhar seus próprios agendamentos; gerenciar serviços, locais e fotógrafos. |
| `fotografo` | Consultar a agenda e os agendamentos vinculados ao seu perfil; gerenciar serviços, locais e fotógrafos. |
| `admin` | Gerenciar serviços, locais, fotógrafos, usuários e status de agendamentos. |

### Criar o primeiro administrador

1. Cadastre uma conta pela interface do app.
2. No SQL Editor do Supabase, execute o comando abaixo, substituindo o e-mail pelo endereço cadastrado:

```sql
update public.profiles
set role = 'admin'
where id = (
  select id
  from auth.users
  where email = 'seu-email@exemplo.com'
);
```

3. Saia e entre novamente no app para renovar a sessão e carregar as permissões atualizadas.

Execute essa alteração somente no projeto correto e para uma conta sob seu controle. A tabela `profiles` é protegida por RLS; não conceda papel administrativo por meio de operações públicas ou código no navegador.

### Contas de fotógrafos de demonstração

O `seed.sql` cria três fotógrafos ativos de demonstração, visíveis para clientes autenticados no formulário de agendamento. As contas são confirmadas sem envio de e-mail e não possuem uma senha utilizável; não é necessário entrar nelas para agendar. A opção administrativa de criação continua disponível e requer `SUPABASE_SERVICE_ROLE_KEY` no servidor, além das funções de [`supabase/functions.sql`](./supabase/functions.sql) instaladas.

## Funcionalidades e rotas

### Área pública

| Rota | Descrição |
|---|---|
| `/` | Página inicial e apresentação dos serviços ativos. |
| `/cadastro` | Criação de conta de cliente. |
| `/login` | Autenticação por e-mail e senha. |
| `/auth/callback` | Retorno do fluxo de confirmação do Supabase Auth. |

### Área do cliente e agenda

| Rota | Descrição |
|---|---|
| `/dashboard` | Resumo da área autenticada e acesso às ações principais. |
| `/agendamentos` | Lista de agendamentos disponíveis para o perfil autenticado. |
| `/agendamentos/novo` | Solicitação de um ensaio com serviço, fotógrafo, local e horário. |
| `/agendamentos/[id]` | Detalhes de um agendamento e ações permitidas ao usuário. |
| `/fotografo/agenda` | Agenda dos ensaios para fotógrafos e administradores. |

### Administração

| Rota | Descrição |
|---|---|
| `/admin/servicos` | CRUD compartilhado de serviços, disponível a qualquer usuário autenticado. |
| `/admin/locais` | CRUD compartilhado de estúdios e locais externos; disponível a qualquer usuário autenticado. |
| `/admin/fotografos` | CRUD compartilhado de fotógrafos; disponível a qualquer usuário autenticado. |
| `/admin/usuarios` | Consulta de perfis e alteração dos papéis de usuário. |

Os CRUDs de serviços, locais e fotógrafos oferecem listagem responsiva, criação, edição, ativação/inativação e exclusão com confirmação a todos os usuários autenticados. A gestão de usuários e a alteração de status de agendamentos continuam restritas a administradores. Registros com agendamentos vinculados podem ter a exclusão bloqueada pelo banco; nesses casos, desative-os.

No agendamento, a duração final é calculada no servidor a partir do serviço escolhido. O PostgreSQL impede sobreposição de horários não cancelados para o mesmo fotógrafo ou local, evitando conflito mesmo quando solicitações simultâneas chegam à aplicação.

## Modelo de dados

As entidades principais no schema são:

- `profiles`: dados de perfil associados a uma conta do Supabase Auth e papel (`cliente`, `fotografo` ou `admin`).
- `services`: pacotes de ensaio, duração, preço, quantidade de fotos e estado ativo.
- `locations`: estúdios e locais externos.
- `photographers`: especialidade, portfólio, estado ativo e vínculo com `profiles`.
- `bookings`: cliente, fotógrafo, serviço, local, horário, estado e observações.
- `photographer_directory`: view com os dados mínimos de fotógrafos ativos necessários para a seleção no formulário.
- `photographer_management_directory` e `available_photographer_profiles`: views autenticadas com os dados mínimos para gerenciar fotógrafos sem expor telefones de clientes. Os nomes de clientes elegíveis ficam visíveis aos usuários autenticados para que possam ser vinculados como fotógrafos.

O schema habilita Row Level Security (RLS). Todos os usuários autenticados podem gerenciar serviços, locais e fotógrafos; as operações de gestão de usuários e de status de agendamentos permanecem exclusivas de administradores. As regras de agendamento continuam limitando os registros aos participantes e administradores.

## Comandos disponíveis

Execute na pasta `lumiere`:

| Comando | Finalidade |
|---|---|
| `npm run dev` | Inicia o servidor de desenvolvimento. |
| `npm run lint` | Executa o ESLint. |
| `npm run build` | Gera a versão otimizada e verifica a compilação e os tipos TypeScript. |
| `npm start` | Inicia a versão de produção já compilada; execute `npm run build` antes. |

## Estrutura do projeto

```text
lumiere/
├── src/
│   ├── actions/          # Server Actions: autenticação e operações do domínio
│   ├── app/              # Rotas, layouts e páginas do Next.js
│   ├── components/       # Formulários, componentes de UI e telas administrativas
│   ├── lib/              # Supabase, autenticação, validações e utilitários
│   ├── types/            # Tipos compartilhados e modelo do banco
│   └── proxy.ts          # Atualização de sessão e proteção de rotas
├── supabase/
│   ├── schema.sql        # Estrutura do banco, RLS e funções base
│   ├── functions.sql     # RPCs usadas pela aplicação
│   ├── fixes.sql         # Ajustes para bancos já existentes
│   └── seed.sql          # Dados opcionais de demonstração
├── .env.example          # Modelo de variáveis de ambiente
└── package.json          # Dependências e comandos
```

## Solução de problemas

### `npm` não é reconhecido no PowerShell

O Node.js/npm pode não estar no `PATH` do terminal atual. Instale o Node.js LTS ou habilite seu gerenciador de versões (por exemplo, FNM), feche e reabra o terminal e confira:

```powershell
node --version
npm --version
```

### O app redireciona para `/login` ou não conecta ao Supabase

- Verifique se `NEXT_PUBLIC_SUPABASE_URL` e uma das chaves públicas estão preenchidas corretamente em `.env.local`.
- Reinicie `npm run dev` depois de alterar as variáveis.
- Confirme que as consultas e tabelas necessárias foram instaladas no projeto Supabase.
- Verifique se a conta está autenticada e possui o papel necessário para a rota.

### O cadastro não envia e-mail de confirmação

- Confirme que o usuário não está confirmado em **Authentication → Users**.
- Confira a caixa de spam e os logs de Auth.
- O SMTP padrão do Supabase pode limitar os destinatários e a quantidade de mensagens; configure SMTP próprio para testes com outros destinatários e para produção.
- Confira a URL do site e a allowlist de redirecionamento, incluindo `/auth/callback`.
- O projeto não possui atualmente uma ação própria de reenvio de confirmação; use as opções administrativas do Supabase ou implemente o fluxo antes de depender dele em produção.

### A página administrativa redireciona para o painel

As rotas `/admin/*` requerem o papel `admin`. Promova uma conta controlada conforme [Criar o primeiro administrador](#criar-o-primeiro-administrador), encerre a sessão e entre novamente.

### O CRUD informa que uma função SQL não existe

Execute [`supabase/functions.sql`](./supabase/functions.sql) no SQL Editor. Se o banco foi criado com uma versão antiga do schema, revise e aplique também as instruções de [`supabase/fixes.sql`](./supabase/fixes.sql).

### A porta 3000 já está sendo usada

Encerre o servidor anterior com `Ctrl+C` no terminal correspondente ou use a porta alternativa indicada pelo Next.js. Atualize as URLs de redirecionamento no Supabase para incluir a porta efetivamente utilizada.

## Segurança e publicação

- Não versionar `.env.local` nem compartilhar valores secretos em issues, capturas de tela ou mensagens.
- A chave `SUPABASE_SERVICE_ROLE_KEY` deve existir somente no ambiente de servidor e é opcional para a maioria dos fluxos.
- Mantenha RLS habilitado e revise as policies antes de publicar alterações no schema.
- Configure SMTP, URLs HTTPS, domínio e variáveis de ambiente próprios para produção.
- Não desabilite confirmação de e-mail em produção sem avaliar os efeitos de segurança e operação.
- Faça backup do banco antes de aplicar alterações SQL em um projeto com dados.
- Use `npm run lint` e `npm run build` antes da entrega ou publicação.

## Limitações conhecidas

- Não há suíte de testes automatizados configurada no `package.json`; a validação disponível inclui lint e build.
- Não há fluxo de reenvio de e-mail de confirmação implementado na interface.
- O fluxo de agendamento cobre solicitação, acompanhamento, cancelamento e atualização de status; pagamentos, disponibilidade recorrente, notificações e gestão de galerias não fazem parte do escopo atual.

