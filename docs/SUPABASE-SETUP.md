# Supabase setup (development only)

This project includes an initial database migration for shared chama records and treasurer-reviewed contribution submissions.

## What this migration provides

- Separate chama records and membership roles: admin, treasurer, member.
- Row Level Security (RLS) so authenticated members can only read records belonging to their chama.
- Contribution submissions start as pending; they do not count as confirmed payments.
- Receipt codes are unique to prevent accidental duplicate submissions.
- Only admins/treasurers can verify a pending contribution, using the restricted verify_contribution database function.
- An append-only audit table records contribution submissions and status changes.

## Apply it to a Supabase project

1. Create a Supabase project in an account controlled by the business owner.
2. Open SQL Editor in the Supabase dashboard.
3. Copy and run supabase/migrations/202612290001_initial_schema.sql.
4. In Authentication > Providers, enable an appropriate sign-in method (email/password is suitable for initial testing).
5. Keep the project URL and public anon/publishable key for the frontend integration. Never put the service-role key in browser code or commit it to GitHub.
6. Test with two separate test users in two separate chamas and confirm that neither can read the other's records.

## Important gaps before production

This is a database foundation, not a finished app integration. The current index.html still uses browser localStorage; it does not call Supabase yet. Do not use the current website to record real contributions.

Before launch, implement and test:
- Sign-up/sign-in, password reset, and account recovery.
- A secure group-creation and invitation flow; invitations must not allow users to choose their own roles.
- A secure member onboarding flow that binds a verified account to a chama membership.
- Frontend integration that removes browser-local financial records as the source of truth.
- Tests for RLS, cross-chama isolation, duplicate receipt codes, and treasurer verification.
- Server-side payment provider integration only after merchant authorization and production approval.

## M-Pesa status

No Daraja credentials, STK Push requests, or callbacks are configured. This migration only records receipt-code submissions and their manual review status. A submitted receipt code is not proof of payment until a treasurer checks it against the chama's official M-Pesa records.

Never ask members to enter an M-Pesa PIN. Never collect or store M-Pesa PINs.
