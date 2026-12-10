-- Keep SECURITY DEFINER RLS helpers out of the exposed public API schema.
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated, service_role;

alter function public.is_active_user() set schema private;
alter function public.is_admin() set schema private;

revoke execute on function private.is_active_user() from public, anon;
revoke execute on function private.is_admin() from public, anon;
grant execute on function private.is_active_user() to authenticated, service_role;
grant execute on function private.is_admin() to authenticated, service_role;

create or replace function public.guard_quotation_approval_fields()
returns trigger
language plpgsql
security invoker
set search_path = public
as $function$
begin
  if private.is_admin() then return new; end if;
  if not private.is_active_user() then raise exception 'An active signed-in user is required.'; end if;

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
