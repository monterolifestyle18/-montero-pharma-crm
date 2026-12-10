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


create or replace function public.approve_quotation(
  p_quote_id uuid,
  p_items jsonb,
  p_remarks text default null
)
returns jsonb
language plpgsql
security invoker
set search_path = public, private
as $function$
declare
  v_entry jsonb;
  v_item_id uuid;
  v_rate numeric;
  v_gst numeric;
  v_qty numeric;
  v_subtotal numeric := 0;
  v_tax numeric := 0;
  v_total_qty numeric := 0;
  v_expected integer;
  v_seen integer := 0;
begin
  if not private.is_admin() then raise exception 'Only an active Admin can approve quotations.'; end if;
  if jsonb_typeof(p_items) <> 'array' then raise exception 'Approved quotation lines must be supplied as an array.'; end if;

  perform 1 from public.quotations where id=p_quote_id and status='pending_approval' for update;
  if not found then raise exception 'Quotation was not found or is no longer pending approval.'; end if;

  select count(*) into v_expected from public.quotation_items where quotation_id=p_quote_id;
  if v_expected=0 or jsonb_array_length(p_items)<>v_expected then
    raise exception 'All quotation product lines must be approved together.';
  end if;

  for v_entry in select value from jsonb_array_elements(p_items)
  loop
    v_item_id := (v_entry->>'id')::uuid;
    v_rate := (v_entry->>'approved_unit_price')::numeric;
    v_gst := (v_entry->>'approved_gst_rate')::numeric;
    if v_rate is null or v_rate<0 or v_gst is null or v_gst<0 or v_gst>100 then
      raise exception 'Approved rate or GST is invalid.';
    end if;

    update public.quotation_items
       set approved_unit_price=v_rate, approved_gst_rate=v_gst
     where id=v_item_id and quotation_id=p_quote_id
     returning quantity into v_qty;
    if not found then raise exception 'A quotation line does not belong to this quotation.'; end if;

    v_subtotal := v_subtotal + (v_qty*v_rate);
    v_tax := v_tax + (v_qty*v_rate*v_gst/100);
    v_total_qty := v_total_qty + v_qty;
    v_seen := v_seen + 1;
  end loop;

  if v_seen<>v_expected then raise exception 'Not all quotation lines were approved.'; end if;

  update public.quotations
     set status='approved',
         approved_rate=case when v_total_qty>0 then v_subtotal/v_total_qty else 0 end,
         approved_by=(select auth.uid()), approved_at=now(),
         gst_rate=case when v_subtotal>0 then v_tax/v_subtotal*100 else 0 end,
         subtotal=v_subtotal, tax_total=v_tax, grand_total=v_subtotal+v_tax,
         admin_remarks=nullif(trim(coalesce(p_remarks,'')),'')
   where id=p_quote_id;

  return jsonb_build_object('quote_id',p_quote_id,'subtotal',v_subtotal,'tax_total',v_tax,'grand_total',v_subtotal+v_tax,'status','approved');
end;
$function$;

revoke execute on function public.approve_quotation(uuid,jsonb,text) from public, anon;
grant execute on function public.approve_quotation(uuid,jsonb,text) to authenticated;
