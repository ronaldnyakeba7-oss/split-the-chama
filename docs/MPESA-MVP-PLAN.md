# M-Pesa MVP plan

## Decision

For the first release, each chama uses its own M-Pesa Paybill or Till. Split the Chama does not collect, pool, or hold members' money.

## Stage 1: payment recording and treasurer verification

- A chama admin records the group's Paybill or Till number and the payment instructions members should use.
- A member submits the M-Pesa transaction receipt code, amount, and contribution round in the app.
- The payment is marked **Pending verification**, not paid.
- An authorized treasurer checks the transaction in the group's own M-Pesa statement or approved merchant portal and confirms or rejects it.
- The app records who verified it and when, and prevents the same receipt code from being used twice.
- The app clearly labels unverified submissions so they cannot change paid totals or payout eligibility.

## Stage 2: automatic payment integration

Add Daraja STK Push only after the group has an eligible merchant account and the required Safaricom authorization/credentials. Keep credentials on the server, never in browser code. Verify the callback server-side, match the checkout identifiers, amount, phone and group, and process callbacks idempotently. Never treat an STK initiation response, screenshot, or client-side message as proof of payment.

## Required foundation before real-money use

- Server-side application functions and secure secret storage.
- A shared database with access controls separating each chama.
- Authentication and treasurer/admin roles.
- An immutable audit trail for payment submissions, approvals, reversals and payout changes.
- Backups, monitoring, privacy and security review, and a documented reconciliation process.
- Daraja sandbox testing, followed by Safaricom production approval before live automatic payments.

## Current prototype limitation

The existing app is a browser-only demo using localStorage. It cannot securely support multiple users, independently verify payments, or safely store financial records. Do not use it as the source of truth for real contributions until the server and database foundation is implemented and tested.
