create table if not exists public.packings (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text,
  is_active boolean not null default true,
  created_by uuid not null default auth.uid() references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.packings enable row level security;

drop policy if exists packings_read_active on public.packings;
create policy packings_read_active on public.packings
for select to authenticated
using ((select private.is_active_user()) and (is_active=true or (select private.is_admin())));

drop policy if exists packings_insert_active_user_or_admin on public.packings;
create policy packings_insert_active_user_or_admin on public.packings
for insert to authenticated
with check ((select private.is_admin()) or ((select private.is_active_user()) and created_by=(select auth.uid())));

drop policy if exists packings_admin_update on public.packings;
create policy packings_admin_update on public.packings
for update to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));

drop policy if exists packings_admin_delete on public.packings;
create policy packings_admin_delete on public.packings
for delete to authenticated
using ((select private.is_admin()));

drop trigger if exists set_updated_at on public.packings;
create trigger set_updated_at before update on public.packings
for each row execute function public.set_updated_at();

create index if not exists packings_created_by_idx on public.packings(created_by);

alter table public.quotation_items
  add column if not exists packing_id uuid references public.packings(id) on delete set null,
  add column if not exists packing_name text;

notify pgrst, 'reload schema';
