-- SalesOS v2: paste whole file in Supabase > SQL Editor > Run. Safe to run again on top of v1.
create table if not exists profiles (id uuid primary key references auth.users on delete cascade, name text, emp_id text unique, email text, phone text, designation text,
  manager_id uuid references profiles(id) on delete set null, photo text, role text default 'employee', created_at timestamptz default now());
create table if not exists prospects (
  id uuid primary key default gen_random_uuid(), owner uuid not null default auth.uid() references auth.users on delete cascade, owner_name text,
  client_name text not null, company text not null, location text, mobile text, email text, website text, added_on date default current_date,
  call_status text, stage text, meeting_date timestamptz, meeting_lead int default 30, followup_date timestamptz, followup_lead int default 30,
  requirements text[] default '{}', note text, paid boolean default false, deal jsonb, created_at timestamptz default now());
create table if not exists updates (id uuid primary key default gen_random_uuid(), prospect_id uuid references prospects on delete cascade, owner uuid not null default auth.uid(), text text not null, created_at timestamptz default now());
create table if not exists invoices (id uuid primary key default gen_random_uuid(), prospect_id uuid references prospects on delete cascade, owner uuid not null default auth.uid(), number text, data jsonb, created_at timestamptz default now());
create table if not exists activity (id uuid primary key default gen_random_uuid(), owner uuid not null default auth.uid(), owner_name text, text text, created_at timestamptz default now());
alter table profiles enable row level security; alter table prospects enable row level security; alter table updates enable row level security;
alter table invoices enable row level security; alter table activity enable row level security;

create or replace function is_admin() returns boolean language sql security definer stable set search_path=public as $$ select exists(select 1 from profiles where id=auth.uid() and role='admin') $$;
create or replace function my_role() returns text language sql security definer stable set search_path=public as $$ select coalesce((select role from profiles where id=auth.uid()),'employee') $$;

-- auto-create profile on sign-up; Employee ID is mandatory (admin email is exempt)
create or replace function handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
declare adm boolean := lower(new.email)='jjatan220@gmail.com';
begin
  if not adm and coalesce(trim(new.raw_user_meta_data->>'emp_id'),'')='' then raise exception 'Employee ID is required'; end if;
  insert into profiles(id,name,emp_id,email,manager_id,role) values (new.id, new.raw_user_meta_data->>'name',
    case when adm then 'ADMIN' else trim(new.raw_user_meta_data->>'emp_id') end, new.email,
    nullif(new.raw_user_meta_data->>'manager_id','')::uuid, case when adm then 'admin' else 'employee' end) on conflict do nothing;
  return new; end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();

drop policy if exists own_prospects on prospects; drop policy if exists own_updates on updates; drop policy if exists own_invoices on invoices;
drop policy if exists admin_read_p on prospects; drop policy if exists admin_read_u on updates; drop policy if exists admin_read_i on invoices;
drop policy if exists own_act on activity; drop policy if exists admin_act on activity;
drop policy if exists prof_read on profiles; drop policy if exists prof_ins on profiles; drop policy if exists prof_upd on profiles;
create policy own_prospects on prospects for all to authenticated using (owner=auth.uid()) with check (owner=auth.uid());
create policy own_updates on updates for all to authenticated using (owner=auth.uid()) with check (owner=auth.uid());
create policy own_invoices on invoices for all to authenticated using (owner=auth.uid()) with check (owner=auth.uid());
create policy admin_read_p on prospects for select to authenticated using (is_admin());
create policy admin_read_u on updates for select to authenticated using (is_admin());
create policy admin_read_i on invoices for select to authenticated using (is_admin());
create policy own_act on activity for all to authenticated using (owner=auth.uid()) with check (owner=auth.uid());
create policy admin_act on activity for select to authenticated using (is_admin());
create policy prof_read on profiles for select to authenticated using (true);
create policy prof_ins on profiles for insert to authenticated with check (id=auth.uid() and role='employee');
create policy prof_upd on profiles for update to authenticated using (id=auth.uid()) with check (id=auth.uid() and role=my_role());

-- company search across team (read-only, shows owner name)
create or replace function search_prospects(q text) returns setof prospects language sql security definer set search_path=public as $$
  select * from prospects where company ilike '%'||q||'%' order by company limit 50 $$;
grant execute on function search_prospects(text) to authenticated;
-- list of employees for the "reporting manager" dropdown (works before login, for sign-up)
create or replace function list_managers() returns table(id uuid,name text,emp_id text) language sql security definer set search_path=public as $$
  select id,name,emp_id from profiles where name is not null order by name $$;
grant execute on function list_managers() to anon, authenticated;

-- v3: daily activity calendar
alter table activity add column if not exists kind text;
alter table activity add column if not exists prospect_id uuid references prospects on delete cascade;
