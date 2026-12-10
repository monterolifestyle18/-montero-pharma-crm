-- MONTERO CRM security hardening (additive; does not alter existing customer rows)
-- Prevent non-admin users from forging quotation approval or dispatch metadata.
create or replace function public.guard_quotation_approval_fields()
returns trigger
language plpgsql
security invoker
set search_path = public
as $function$
begin
  if public.is_admin() then return new; end if;
  if not public.is_active_user() then raise exception 'An active signed-in user is required.'; end if;

  if tg_op = 'INSERT' then
    if new.status not in ('draft', 'pending_approval') then
      raise exception 'Only Admin can create a quotation in this status.';
    end if;
    if new.approved_rate is not null or new.approved_by is not null or new.approved_at is not null
       or new.sent_at is not null or new.sent_via is not null or new.admin_remarks is not null then
      raise exception 'Only Admin can set quotation approval or dispatch fields.';
    end if;
    return new;
  end if;

  if old.created_by is distinct from (select auth.uid()) then
    raise exception 'You can only edit your own draft quotation.';
  end if;
  if old.status <> 'draft' then raise exception 'Only draft quotations can be edited by Marketing.'; end if;
  if new.status not in ('draft', 'pending_approval') then
    raise exception 'Only Admin can change a quotation to this status.';
  end if;
  if new.approved_rate is distinct from old.approved_rate
     or new.approved_by is distinct from old.approved_by
     or new.approved_at is distinct from old.approved_at
     or new.sent_at is distinct from old.sent_at
     or new.sent_via is distinct from old.sent_via
     or new.admin_remarks is distinct from old.admin_remarks then
    raise exception 'Only Admin can change quotation approval or dispatch fields.';
  end if;
  return new;
end;
$function$;

drop trigger if exists guard_quotation_approval_fields on public.quotations;
create trigger guard_quotation_approval_fields
before insert or update on public.quotations
for each row execute function public.guard_quotation_approval_fields();

-- Keep RLS helpers executable only where needed.
revoke execute on function public.handle_new_auth_user() from public, anon, authenticated;
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
revoke execute on function public.is_active_user() from public, anon;
revoke execute on function public.is_admin() from public, anon;
grant execute on function public.is_active_user() to authenticated;
grant execute on function public.is_admin() to authenticated;

-- Owner-scoped staff inserts and statement-level auth helper evaluation.
drop policy if exists divisions_staff_insert on public.divisions;
create policy divisions_staff_insert on public.divisions
for insert to authenticated
with check ((select public.is_active_user()) and created_by = (select auth.uid()));

-- Missing foreign-key indexes identified by Supabase advisor.
create index if not exists companies_created_by_idx on public.companies(created_by);
create index if not exists contacts_created_by_idx on public.contacts(created_by);
create index if not exists divisions_created_by_idx on public.divisions(created_by);
create index if not exists quotation_items_product_id_idx on public.quotation_items(product_id);
create index if not exists quotations_approved_by_idx on public.quotations(approved_by);
create index if not exists quotations_company_id_idx on public.quotations(company_id);
create index if not exists quotations_contact_id_idx on public.quotations(contact_id);
create index if not exists visit_samples_uploaded_by_idx on public.visit_samples(uploaded_by);
create index if not exists visits_contact_id_idx on public.visits(contact_id);
