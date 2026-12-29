revoke update on table public.payouts from authenticated;
grant update (status, payment_reference, payout_note, paid_by, paid_at)
  on table public.payouts to authenticated;
