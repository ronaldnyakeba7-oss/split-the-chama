-- Split the Chama: initial shared-data foundation for Supabase.
-- Apply in a fresh Supabase project using the SQL editor or Supabase migrations.
-- This schema does NOT connect to M-Pesa and does NOT move money.

create extension if not exists pgcrypto;

create table public.chamas (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 2 and 80),
  payment_method text not null default 'manual' check (payment_method in ('manual','paybill','till')),
  payment_number text,
  payment_account_reference text,
  created_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint payment_details_required check (
    (payment_method = 'manual') or
    (payment_method in ('paybill','till') and payment_number is not null and char_length(trim(payment_number)) between 4 and 20)
  )
);

create table public.chama_members (
  id uuid primary key default gen_random_uuid(),
  chama_id uuid not null references public.chamas(id) on delete cascade,
  user_id uuid references auth.users(id) on delete set null,
  display_name text not null check (char_length(trim(display_name)) between 1 and 100),
  phone text,
  role text not null default 'member' check (role in ('admin','treasurer','member')),
  joined_at timestamptz not null default now(),
  unique (chama_id, user_id),
  unique (id, chama_id)
);

create index chama_members_user_id_idx on public.chama_members(user_id);
create index chama_members_chama_id_idx on public.chama_members(chama_id);

create table public.contributions (
  id uuid primary key default gen_random_uuid(),
  chama_id uuid not null references public.chamas(id) on delete cascade,
  chama_member_id uuid not null references public.chama_members(id) on delete restrict,
  amount_kes numeric(12,2) not null check (amount_kes > 0),
  contribution_round text not null check (char_length(trim(contribution_round)) between 1 and 80),
  receipt_code text not null check (char_length(trim(receipt_code)) between 6 and 40),
  status text not null default 'pending' check (status in ('pending','confirmed','rejected')),
  submitted_by uuid not null references auth.users(id) on delete restrict,
  verified_by uuid references auth.users(id) on delete restrict,
  verified_at timestamptz,
  treasurer_note text,
  created_at timestamptz not null default now(),
  constraint contribution_member_same_chama foreign key (chama_member_id, chama_id)
    references public.chama_members(id, chama_id) deferrable initially immediate,
  constraint contribution_verification_fields check (
    (status = 'pending' and verified_by is null and verified_at is null) or
    (status in ('confirmed','rejected') and verified_by is not null and verified_at is not null)
  )
);

create unique index contributions_receipt_code_unique
  on public.contributions (upper(trim(receipt_code)));
create index contributions_chama_created_idx on public.contributions(chama_id, created_at desc);

create table public.contribution_audit (
  id bigint generated always as identity primary key,
  contribution_id uuid not null references public.contributions(id) on delete restrict,
  chama_id uuid not null references public.chamas(id) on delete restrict,
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  old_status text,
  new_status text,
  created_at timestamptz not null default now()
);

-- Membership checks run with a fixed, non-user-controlled search path to avoid RLS recursion.
create or replace function public.is_chama_member(target_chama uuid)
returns boolean
language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.chama_members m
    where m.chama_id = target_chama and m.user_id = auth.uid()
  );
$$;

create or replace function public.has_chama_role(target_chama uuid, allowed_roles text[])
returns boolean
language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.chama_members m
    where m.chama_id = target_chama
      and m.user_id = auth.uid()
      and m.role = any(allowed_roles)
  );
$$;

-- Automatically make the creator an admin of a newly created chama.
create or replace function public.add_chama_creator_as_admin()
returns trigger
language plpgsql security definer
set search_path = public
as $$
begin
  insert into public.chama_members (chama_id, user_id, display_name, role)
  values (new.id, new.created_by, 'Group admin', 'admin');
  return new;
end;
$$;

create trigger chamas_add_creator
after insert on public.chamas
for each row execute function public.add_chama_creator_as_admin();

-- Log payment submissions and every status transition. Audit rows are append-only to clients.
create or replace function public.audit_contribution_change()
returns trigger
language plpgsql security definer
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.contribution_audit(contribution_id, chama_id, actor_id, action, new_status)
    values (new.id, new.chama_id, new.submitted_by, 'submitted', new.status);
    return new;
  end if;

  if old.status is distinct from new.status then
    insert into public.contribution_audit(contribution_id, chama_id, actor_id, action, old_status, new_status)
    values (new.id, new.chama_id, new.verified_by, 'status_changed', old.status, new.status);
  end if;
  return new;
end;
$$;

create trigger contributions_audit
after insert or update of status on public.contributions
for each row execute function public.audit_contribution_change();

alter table public.chamas enable row level security;
alter table public.chama_members enable row level security;
alter table public.contributions enable row level security;
alter table public.contribution_audit enable row level security;

create policy "members can view their chamas"
on public.chamas for select to authenticated
using (public.is_chama_member(id));

create policy "authenticated users can create a chama"
on public.chamas for insert to authenticated
with check (created_by = auth.uid());

create policy "admins can update chama details"
on public.chamas for update to authenticated
using (public.has_chama_role(id, array['admin']))
with check (public.has_chama_role(id, array['admin']));

create policy "members can view chama membership"
on public.chama_members for select to authenticated
using (public.is_chama_member(chama_id));

create policy "admins can add chama members"
on public.chama_members for insert to authenticated
with check (public.has_chama_role(chama_id, array['admin','treasurer']));

create policy "admins can update chama members"
on public.chama_members for update to authenticated
using (public.has_chama_role(chama_id, array['admin','treasurer']))
with check (public.has_chama_role(chama_id, array['admin','treasurer']));

create policy "members can view contributions"
on public.contributions for select to authenticated
using (public.is_chama_member(chama_id));

create policy "members can submit own contribution"
on public.contributions for insert to authenticated
with check (
  submitted_by = auth.uid()
  and status = 'pending'
  and verified_by is null
  and verified_at is null
  and exists (
    select 1 from public.chama_members m
    where m.id = chama_member_id
      and m.chama_id = public.contributions.chama_id
      and m.user_id = auth.uid()
  )
);

-- Verification is performed through a narrow RPC so treasurers cannot edit amounts,
-- receipt codes, submitters, or group ownership through a broad UPDATE policy.
create or replace function public.verify_contribution(
  target_contribution uuid,
  approve boolean,
  note text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  target_chama uuid;
begin
  select chama_id into target_chama
  from public.contributions
  where id = target_contribution and status = 'pending'
  for update;

  if target_chama is null then
    raise exception 'Contribution not found or already reviewed';
  end if;

  if not public.has_chama_role(target_chama, array['admin','treasurer']) then
    raise exception 'Not authorized to verify this contribution';
  end if;

  update public.contributions
  set status = case when approve then 'confirmed' else 'rejected' end,
      verified_by = auth.uid(),
      verified_at = now(),
      treasurer_note = nullif(trim(note), '')
  where id = target_contribution and status = 'pending';
end;
$$;

revoke all on function public.verify_contribution(uuid, boolean, text) from public;
grant execute on function public.verify_contribution(uuid, boolean, text) to authenticated;

create policy "members can view contribution audit"
on public.contribution_audit for select to authenticated
using (public.is_chama_member(chama_id));

-- No client-side insert/update/delete policies exist for audit rows.
-- Do not expose a Supabase service-role key in the browser.


-- Harden grants and member-role assignment before exposing the client.
drop policy if exists "admins can update chama members" on public.chama_members;
drop policy if exists "admins can add chama members" on public.chama_members;
create policy "admins can add ordinary chama members"
on public.chama_members for insert to authenticated
with check (role = 'member' and public.has_chama_role(chama_id, array['admin','treasurer']));

revoke all on table public.chamas, public.chama_members, public.contributions, public.contribution_audit
from anon, authenticated;
grant select, insert, update on table public.chamas to authenticated;
grant select, insert on table public.chama_members to authenticated;
grant select, insert on table public.contributions to authenticated;
grant select on table public.contribution_audit to authenticated;

revoke all on function public.is_chama_member(uuid) from public, anon, authenticated;
grant execute on function public.is_chama_member(uuid) to authenticated;
revoke all on function public.has_chama_role(uuid, text[]) from public, anon, authenticated;
grant execute on function public.has_chama_role(uuid, text[]) to authenticated;
revoke all on function public.add_chama_creator_as_admin() from public, anon, authenticated;
revoke all on function public.audit_contribution_change() from public, anon, authenticated;
revoke all on function public.verify_contribution(uuid, boolean, text) from public, anon, authenticated;
grant execute on function public.verify_contribution(uuid, boolean, text) to authenticated;
