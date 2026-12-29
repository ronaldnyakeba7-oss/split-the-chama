# Supabase setup and current development status

This branch is connected to the development Supabase project:

- Project name: `split-the-chama`
- Region: Frankfurt (`eu-central-1`)
- Project reference: `ubmaidggzsmzoeuwezgt`
- API URL: `https://ubmaidggzsmzoeuwezgt.supabase.co`

The browser app uses the project's publishable key in `index.html`. Publishable keys are designed for public clients. Never put a Supabase secret/service-role key in browser code, Netlify client variables, or GitHub.

## Database migrations

The development project has these migrations applied:

1. `20261229153725_initial_schema.sql`
2. `20261229153806_move_security_helpers_private.sql`
3. `20261229154001_add_payout_order.sql`\n4. `20261229154219_optimize_rls_auth_calls.sql`

They create the chama, member, contribution, and audit tables; enable RLS; restrict table grants; keep privileged RLS helpers in a non-exposed `private` schema; limit contribution verification to approved columns; and store member payout order.

## Authentication configuration still required

In Supabase Dashboard > Authentication:

1. Confirm Email/Password sign-in is enabled.
2. Set the production Site URL after the final Netlify domain is known.
3. Add the production domain and local development URLs to the redirect URL allowlist.
4. Configure custom SMTP before public launch so confirmation and password-reset emails are reliable.
5. Test signup, email confirmation, sign-in, and password recovery.

## What the current app does

- Signs users up and in with email/password.
- Allows a signed-in user to create a chama and become its admin.
- Allows admins/treasurers to add ordinary member records.
- Stores receipt-code submissions as pending.
- Allows admins/treasurers to confirm or reject pending submissions after checking official payment records.
- Displays confirmed totals, member list, receipt history, and payout order.

The current app is treasurer-led. Member invitations, linking member records to member login accounts, self-service member access, treasurer assignment, payout completion history, and automated reminders are not yet implemented.

## M-Pesa

No Daraja credentials, STK Push requests, callback endpoint, or merchant authorization are configured. Each chama uses its own Paybill or Till instructions. The app records and manually reviews receipt codes only. A submitted code or screenshot is not verified proof until it matches the official M-Pesa record.

Before automatic payments, obtain the right merchant authorization for each chama or an approved provider arrangement. Implement STK Push and callback verification server-side, with duplicate callback protection and amount/receipt matching. Never request or store an M-Pesa PIN.

## Production checklist

- Complete member invitation and account-linking workflows.
- Test RLS with multiple accounts and chamas, including denied cross-chama reads/writes.
- Add payout completion history, backups, rate limiting, monitoring, and support.
- Configure custom SMTP and the final redirect allowlist.
- Complete privacy, security, legal, and financial compliance review.
- Obtain Safaricom/Daraja approvals before live payment features.
- Deploy from the reviewed branch and test the live site before real users or money are involved.
