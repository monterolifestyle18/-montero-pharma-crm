-- MONTERO CRM: Division master and PMT division mapping
-- Additive migration; existing records are preserved.
create table if not exists public.divisions (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  is_active boolean not null default true,
  created_by uuid not null default auth.uid() references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.contacts add column if not exists division_id uuid references public.divisions(id) on delete set null;
alter table public.divisions enable row level security;
drop policy if exists divisions_read_active on public.divisions;
create policy divisions_read_active on public.divisions for select to authenticated
using (public.is_active_user() and (is_active = true or public.is_admin()));
drop policy if exists divisions_admin_manage on public.divisions;
create policy divisions_admin_manage on public.divisions for all to authenticated
using (public.is_admin()) with check (public.is_admin());
-- Allow active signed-in staff (including Marketing) to add new Division master rows.
drop policy if exists divisions_staff_insert on public.divisions;
create policy divisions_staff_insert on public.divisions for insert to authenticated
with check (public.is_active_user() and created_by = auth.uid());
drop trigger if exists set_updated_at on public.divisions;
create trigger set_updated_at before update on public.divisions
for each row execute function public.set_updated_at();
create index if not exists contacts_division_id_idx on public.contacts(division_id);
