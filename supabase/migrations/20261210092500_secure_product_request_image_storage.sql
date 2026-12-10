drop policy if exists products_admin_update on public.products;
drop policy if exists products_update_admin_or_submission_image on public.products;
create policy products_update_admin_or_submission_image on public.products
for update to authenticated
using (
  (select private.is_admin())
  or ((select private.is_active_user()) and created_by=(select auth.uid()) and approval_status='pending' and is_active=false)
)
with check (
  (select private.is_admin())
  or ((select private.is_active_user()) and created_by=(select auth.uid()) and approval_status='pending' and is_active=false)
);

create or replace function public.guard_product_submission()
returns trigger language plpgsql security invoker
set search_path = public, private
as $function$
begin
  if private.is_admin() then return new; end if;
  if not private.is_active_user() then raise exception 'An active signed-in user is required.'; end if;
  if tg_op='INSERT' then
    if new.created_by is distinct from (select auth.uid()) or new.is_active is distinct from false
       or new.approval_status is distinct from 'pending' or new.image_path is not null then
      raise exception 'Marketing product submissions must be pending Admin approval and cannot be activated.';
    end if;
    return new;
  end if;
  if old.created_by is distinct from (select auth.uid())
     or old.approval_status is distinct from 'pending'
     or old.is_active is distinct from false
     or old.image_path is not null
     or new.image_path is null
     or new.image_path not like (select auth.uid())::text || '/product-requests/%'
     or new.name is distinct from old.name
     or new.sku is distinct from old.sku
     or new.description is distinct from old.description
     or new.unit is distinct from old.unit
     or new.base_price is distinct from old.base_price
     or new.gst_rate is distinct from old.gst_rate
     or new.created_by is distinct from old.created_by
     or new.approval_status is distinct from old.approval_status
     or new.is_active is distinct from old.is_active then
    raise exception 'Marketing may attach one image only to its own pending product request. Other product fields are Admin-controlled.';
  end if;
  return new;
end;
$function$;

drop policy if exists "Staff view own visit photos" on storage.objects;
create policy "Staff view own visit photos" on storage.objects
for select to authenticated
using (
  bucket_id='visit-samples'
  and (
    (storage.foldername(name))[1]=(select auth.uid())::text
    or (select private.is_admin())
    or exists (
      select 1 from public.products p
      where p.image_path=objects.name
        and p.is_active=true and p.approval_status='approved'
        and (select private.is_active_user())
    )
  )
);