
alter table public.chama_members
  add column if not exists payout_position integer not null default 1
  check (payout_position > 0);

create unique index if not exists chama_members_payout_position_unique
  on public.chama_members(chama_id, payout_position);
