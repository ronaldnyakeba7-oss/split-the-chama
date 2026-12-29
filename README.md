# Split the Chama

A cloud-backed early MVP for savings groups (chamas). It helps a treasurer manage members, record M-Pesa receipt codes, review contributions, and see the payout order.

## Run it

Open `index.html` in a modern browser, or deploy this repository as a static site. The page uses Supabase Auth and the Supabase Data API.

## Current MVP features

- Email/password sign-up, sign-in, and password-reset request.
- Create a chama with manual, Paybill, or Till payment instructions.
- Add member records and set their payout order.
- Submit contribution amount, round, and M-Pesa receipt code.
- Keep submissions pending until an admin/treasurer checks the official M-Pesa record.
- View confirmed totals, contribution history, and pending reviews.
- Database-backed records with row-level security and an audit trail.

## Supabase configuration

The current development Supabase project URL and publishable key are configured in `index.html`. A publishable key is intended for browser use; never put a Supabase secret/service-role key in frontend code or GitHub.

The database migrations are in `supabase/migrations/`. The migration versions match the development project's migration history.

## Important limitations

This is an early MVP, not a production financial platform. The current workflow is treasurer-led: adding a member creates a chama member record, but member self-service invitations/account linking and role management are not yet implemented. Payout order is recorded, but payout completion tracking is not yet implemented. There are no automated reminders, no Daraja/STK Push integration, no automatic M-Pesa callback verification, and no production support/monitoring workflow.

A submitted receipt code is not proof of payment. Check it against the chama's official M-Pesa records before confirming. The app does not receive, hold, send, or move money. Never collect an M-Pesa PIN.

## Before real-world launch

- Configure the final website URL and redirect allowlist in Supabase Auth.
- Configure a reliable SMTP provider for account confirmation and password recovery.
- Implement member invitations/account linking and test cross-chama access with separate accounts.
- Add payout completion history, backups, monitoring, rate limits, and operational support.
- Obtain the appropriate Safaricom/Daraja merchant authorization before building server-side STK Push and callback verification.
- Complete security, privacy, legal, and financial compliance reviews.
- Deploy from the reviewed branch and test the live site before inviting real groups.
