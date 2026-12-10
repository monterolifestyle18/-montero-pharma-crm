alter table public.quotation_items
  add column if not exists approved_unit_price numeric,
  add column if not exists approved_gst_rate numeric;

do $constraints$
begin
  if not exists (select 1 from pg_constraint where conrelid='public.quotation_items'::regclass and conname='quotation_items_approved_unit_price_check') then
    alter table public.quotation_items add constraint quotation_items_approved_unit_price_check check (approved_unit_price is null or approved_unit_price >= 0);
  end if;
  if not exists (select 1 from pg_constraint where conrelid='public.quotation_items'::regclass and conname='quotation_items_approved_gst_rate_check') then
    alter table public.quotation_items add constraint quotation_items_approved_gst_rate_check check (approved_gst_rate is null or (approved_gst_rate >= 0 and approved_gst_rate <= 100));
  end if;
end
$constraints$;

create or replace function public.guard_quotation_item_approval_fields()
returns trigger
language plpgsql
security invoker
set search_path = public, private
as $function$
begin
  if private.is_admin() then return new; end if;
  if not private.is_active_user() then raise exception 'An active signed-in user is required.'; end if;

  if tg_op = 'INSERT' then
    if new.approved_unit_price is not null or new.approved_gst_rate is not null then
      raise exception 'Only Admin can set approved quotation item rates.';
    end if;
  else
    if new.approved_unit_price is distinct from old.approved_unit_price
       or new.approved_gst_rate is distinct from old.approved_gst_rate then
      raise exception 'Only Admin can set or change approved quotation item rates.';
    end if;
  end if;
  return new;
end;
$function$;

drop trigger if exists guard_quotation_item_approval_fields on public.quotation_items;
create trigger guard_quotation_item_approval_fields
before insert or update on public.quotation_items
for each row execute function public.guard_quotation_item_approval_fields();
