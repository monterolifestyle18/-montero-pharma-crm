alter table public.products
  add column if not exists created_by uuid references public.profiles(id) default auth.uid(),
  add column if not exists approval_status text not null default 'approved',
  add column if not exists image_path text,
  add column if not exists image_alt text;

do $constraints$
begin
  if not exists (select 1 from pg_constraint where conrelid='public.products'::regclass and conname='products_approval_status_check') then
    alter table public.products add constraint products_approval_status_check check (approval_status = any(array['pending','approved','rejected']));
  end if;
end
$constraints$;

update public.products set approval_status='approved' where is_active=true and approval_status='pending';

drop policy if exists products_read_active on public.products;
drop policy if exists products_admin_insert on public.products;
drop policy if exists products_admin_update on public.products;
drop policy if exists products_admin_delete on public.products;

create policy products_read_active on public.products for select to authenticated
using ((select private.is_active_user()) and (is_active=true or (select private.is_admin()) or created_by=(select auth.uid())));

create policy products_insert_staff_submission on public.products for insert to authenticated
with check (
  (select private.is_admin())
  or ((select private.is_active_user()) and created_by=(select auth.uid()) and is_active=false and approval_status='pending' and image_path is null)
);

create policy products_admin_update on public.products for update to authenticated
using ((select private.is_admin())) with check ((select private.is_admin()));

create policy products_admin_delete on public.products for delete to authenticated
using ((select private.is_admin()));

create or replace function public.guard_product_submission()
returns trigger
language plpgsql
security invoker
set search_path = public, private
as $function$
begin
  if private.is_admin() then return new; end if;
  if not private.is_active_user() then raise exception 'An active signed-in user is required.'; end if;
  if tg_op='INSERT' then
    if new.created_by is distinct from (select auth.uid())
       or new.is_active is distinct from false
       or new.approval_status is distinct from 'pending'
       or new.image_path is not null then
      raise exception 'Marketing product submissions must be pending Admin approval and cannot publish images or activate a product.';
    end if;
  else
    raise exception 'Only Admin can edit or activate submitted products.';
  end if;
  return new;
end;
$function$;

drop trigger if exists guard_product_submission on public.products;
create trigger guard_product_submission before insert or update on public.products
for each row execute function public.guard_product_submission();

create index if not exists products_created_by_idx on public.products(created_by);
notify pgrst, 'reload schema';