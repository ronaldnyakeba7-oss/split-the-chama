create table public.payouts (
  id uuid primary key default gen_random_uuid(),
  chama_id uuid not null references public.chamas(id) on delete cascade,
  chama_member_id uuid not null,
  amount_kes numeric(12,2) not null check (amount_kes > 0),
  payout_round text not null check (char_length(trim(payout_round)) between 1 and 80),
  status text not null default 'pending' check (status in ('pending','paid','cancelled')),
  payment_reference text,
  payout_note text,
  created_by uuid not null references auth.users(id) on delete restrict,
  paid_by uuid references auth.users(id) on delete restrict,
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  constraint payout_member_same_chama foreign key (chama_member_id, chama_id)
    references public.chama_members(id, chama_id) on delete restrict,
  constraint payout_completion_fields check (
    (status = 'paid' and paid_by is not null and paid_at is not null)
    or (status in ('pending','cancelled') and paid_by is null and paid_at is null)
  )
);
create index payouts_chama_created_idx on public.payouts(chama_id, created_at desc);
create index payouts_member_idx on public.payouts(chama_member_id);
alter table public.payouts enable row level security;
revoke all on table public.payouts from anon, authenticated;
grant select, insert, update on table public.payouts to authenticated;
grant update (status, payment_reference, payout_note, paid_by, paid_at)
  on public.payouts to authenticated;
create policy "chama members can view payouts"
on public.payouts for select to authenticated
using (private.is_chama_member(chama_id));
create policy "treasurers can create pending payouts"
on public.payouts for insert to authenticated
with check (
  status = 'pending' and paid_by is null and paid_at is null
  and created_by = (select auth.uid())
  and private.has_chama_role(chama_id, array['admin','treasurer'])
);
create policy "treasurers can complete pending payouts"
on public.payouts for update to authenticated
using (
  status = 'pending'
  and private.has_chama_role(chama_id, array['admin','treasurer'])
)
with check (
  status in ('paid','cancelled')
  and private.has_chama_role(chama_id, array['admin','treasurer'])
  and (
    (status = 'paid' and paid_by = (select auth.uid()) and paid_at is not null)
    or (status = 'cancelled' and paid_by is null and paid_at is null)
  )
);
