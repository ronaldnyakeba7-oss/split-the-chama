
-- Keep privileged membership helpers outside the exposed public API schema.
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create or replace function private.is_chama_member(target_chama uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.chama_members m
    where m.chama_id = target_chama and m.user_id = auth.uid());
$$;

create or replace function private.has_chama_role(target_chama uuid, allowed_roles text[])
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.chama_members m
    where m.chama_id = target_chama and m.user_id = auth.uid()
      and m.role = any(allowed_roles));
$$;

revoke all on function private.is_chama_member(uuid) from public, anon, authenticated;
grant execute on function private.is_chama_member(uuid) to authenticated;
revoke all on function private.has_chama_role(uuid, text[]) from public, anon, authenticated;
grant execute on function private.has_chama_role(uuid, text[]) to authenticated;

drop policy if exists "members can view their chamas" on public.chamas;
create policy "members can view their chamas" on public.chamas for select to authenticated
using (private.is_chama_member(id));

drop policy if exists "admins can update chama details" on public.chamas;
create policy "admins can update chama details" on public.chamas for update to authenticated
using (private.has_chama_role(id, array['admin']))
with check (private.has_chama_role(id, array['admin']));

drop policy if exists "members can view chama membership" on public.chama_members;
create policy "members can view chama membership" on public.chama_members for select to authenticated
using (private.is_chama_member(chama_id));

drop policy if exists "admins can add ordinary chama members" on public.chama_members;
create policy "admins can add ordinary chama members" on public.chama_members for insert to authenticated
with check (role = 'member' and private.has_chama_role(chama_id, array['admin','treasurer']));

drop policy if exists "members can view contributions" on public.contributions;
create policy "members can view contributions" on public.contributions for select to authenticated
using (private.is_chama_member(chama_id));

drop policy if exists "members can submit own contribution" on public.contributions;
drop policy if exists "authorized users can submit pending contribution receipts" on public.contributions;
create policy "authorized users can submit pending contribution receipts"
on public.contributions for insert to authenticated
with check (
  submitted_by = auth.uid() and status = 'pending'
  and verified_by is null and verified_at is null
  and (
    exists (select 1 from public.chama_members m
      where m.id = chama_member_id and m.chama_id = public.contributions.chama_id
        and m.user_id = auth.uid())
    or private.has_chama_role(chama_id, array['admin','treasurer'])
  )
);

drop policy if exists "members can view contribution audit" on public.contribution_audit;
create policy "members can view contribution audit" on public.contribution_audit for select to authenticated
using (private.is_chama_member(chama_id));

drop function if exists public.verify_contribution(uuid, boolean, text);
drop policy if exists "treasurers can verify contributions" on public.contributions;
create policy "treasurers can verify contributions" on public.contributions for update to authenticated
using (status = 'pending' and private.has_chama_role(chama_id, array['admin','treasurer']))
with check (
  status in ('confirmed','rejected') and verified_by = auth.uid()
  and verified_at is not null
  and private.has_chama_role(chama_id, array['admin','treasurer'])
);
grant update (status, verified_by, verified_at, treasurer_note)
on public.contributions to authenticated;

drop function if exists public.is_chama_member(uuid);
drop function if exists public.has_chama_role(uuid, text[]);
