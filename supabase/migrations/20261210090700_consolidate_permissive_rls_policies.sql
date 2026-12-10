-- Consolidate permissive RLS policies without changing the role access matrix.

-- Divisions: Admin manages all rows; active staff may insert only rows they own.
drop policy if exists divisions_admin_manage on public.divisions;
drop policy if exists divisions_read_active on public.divisions;
drop policy if exists divisions_staff_insert on public.divisions;
create policy divisions_read_active on public.divisions
for select to authenticated
using ((select private.is_active_user()) and (is_active = true or (select private.is_admin())));
create policy divisions_insert_active_user_or_admin on public.divisions
for insert to authenticated
with check (
  (select private.is_admin())
  or ((select private.is_active_user()) and created_by = (select auth.uid()))
);
create policy divisions_admin_update on public.divisions
for update to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));
create policy divisions_admin_delete on public.divisions
for delete to authenticated
using ((select private.is_admin()));

-- Products: active staff can read active products; only Admin can create, edit or delete.
drop policy if exists products_admin_manage on public.products;
drop policy if exists products_read_active on public.products;
create policy products_read_active on public.products
for select to authenticated
using ((select private.is_active_user()) and (is_active = true or (select private.is_admin())));
create policy products_admin_insert on public.products
for insert to authenticated
with check ((select private.is_admin()));
create policy products_admin_update on public.products
for update to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));
create policy products_admin_delete on public.products
for delete to authenticated
using ((select private.is_admin()));

-- Profiles: users can read their own profile; Admin can read and manage all profiles.
drop policy if exists profiles_admin_manage on public.profiles;
drop policy if exists profiles_read_self_or_admin on public.profiles;
create policy profiles_read_self_or_admin on public.profiles
for select to authenticated
using (id = (select auth.uid()) or (select private.is_admin()));
create policy profiles_admin_insert on public.profiles
for insert to authenticated
with check ((select private.is_admin()));
create policy profiles_admin_update on public.profiles
for update to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));
create policy profiles_admin_delete on public.profiles
for delete to authenticated
using ((select private.is_admin()));
