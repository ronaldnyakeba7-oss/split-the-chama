drop policy if exists "authenticated users can create a chama" on public.chamas;
create policy "authenticated users can create a chama"
on public.chamas for insert to authenticated
with check (created_by = (select auth.uid()));

drop policy if exists "authorized users can submit pending contribution receipts" on public.contributions;
create policy "authorized users can submit pending contribution receipts"
on public.contributions for insert to authenticated
with check (
  submitted_by = (select auth.uid())
  and status = 'pending'
  and verified_by is null
  and verified_at is null
  and (
    exists (
      select 1 from public.chama_members m
      where m.id = chama_member_id
        and m.chama_id = public.contributions.chama_id
        and m.user_id = (select auth.uid())
    )
    or private.has_chama_role(chama_id, array['admin','treasurer'])
  )
);

drop policy if exists "treasurers can verify contributions" on public.contributions;
create policy "treasurers can verify contributions"
on public.contributions for update to authenticated
using (status = 'pending' and private.has_chama_role(chama_id, array['admin','treasurer']))
with check (
  status in ('confirmed','rejected')
  and verified_by = (select auth.uid())
  and verified_at is not null
  and private.has_chama_role(chama_id, array['admin','treasurer'])
);
