# M-Pesa integration plan for Split the Chama

## Decision
Each chama receives contributions into its own Safaricom PayBill or Buy Goods Till. Split the Chama records and reconciles payments; it does not pool or hold group funds.

## Important Safaricom constraint
A platform cannot assume it can send an STK Push to any arbitrary chama shortcode using one generic Daraja app and credentials. Production access is tied to approved shortcodes and Daraja products. For a multi-chama platform, confirm the supported commercial/technical model with Safaricom M-PESA Business before implementation:
- Each chama/merchant onboards its own shortcode and authorizes the integration with its own approved Daraja credentials; or
- Split the Chama obtains an approved aggregator/partner arrangement for a multi-merchant integration.

Do not collect or store a chama's Daraja secrets in browser code. If merchant-specific credentials are required, encrypt them at rest in a server-side secrets store and restrict access.

## Payment flow
1. A treasurer/admin verifies the chama's PayBill/Till ownership and completes merchant onboarding.
2. A member selects their chama, contribution round and amount.
3. The backend creates a unique pending payment record with a random reference and idempotency key.
4. The backend initiates the approved Daraja payment flow for that merchant. The browser never calls Daraja directly.
5. The member approves the prompt on their own phone and enters their M-Pesa PIN privately.
6. Safaricom sends the asynchronous confirmation/callback to a public HTTPS backend endpoint.
7. The backend validates the callback shape, matches the merchant shortcode, amount, reference and transaction ID, and processes the event idempotently.
8. Only a verified successful callback marks the contribution as paid. Pending, failed, cancelled or timed-out requests must not increase totals.
9. Store an auditable transaction record and provide reconciliation/export tools to the treasurer.

## C2B vs STK Push
- C2B is suitable when members initiate payment themselves through PayBill/Till and Safaricom posts confirmation notifications to registered URLs.
- M-Pesa Express (STK Push) can prompt a member to pay, but merchant shortcode, account type and approved production configuration must match Safaricom's requirements.
- Safaricom documents C2B confirmation/validation callbacks and M-Pesa Express sandbox simulation. Confirm the exact production flow for each merchant before going live.

## Backend and data requirements
- HTTPS server endpoints for payment initiation and callbacks.
- Shared database with tables/collections for chamas, members, merchant connections, payment attempts and confirmed transactions.
- Never expose consumer secrets, passkeys, access tokens or passwords to the browser, GitHub, logs or support chats.
- Verify callback authenticity as supported by Safaricom, validate all fields, use idempotency/unique transaction IDs, and retain raw callback evidence securely.
- Enforce role-based access: member, treasurer and chama administrator.
- Do not accept a client-side "payment successful" flag as proof of payment.
- Use sandbox credentials and test transactions only until Safaricom approves production access.
- Do not store M-Pesa PINs or ask members to share them.

## Onboarding checklist per chama
- Verify the chama's legal/merchant ownership and authority to connect the shortcode.
- Record whether it is PayBill or Till, the relevant shortcode/store details and the account-reference rules.
- Obtain the merchant's explicit authorization and complete Safaricom's required Daraja Go Live process.
- Confirm whether merchant-specific credentials or an approved aggregator arrangement will be used.
- Register and test callback URLs; test success, failure, cancellation, duplicate callback, wrong amount, wrong reference and delayed callback cases.
- Reconcile test records against the merchant's M-Pesa statements before production.

## Current project status
The current repository is a static browser-only demo using localStorage. It has no backend, authentication, shared database or payment callback endpoint. The existing manual "Record a contribution" form is not an M-Pesa integration and must not be represented as one. Build the backend and secure data model before enabling real payments.

## Official Safaricom references
- Daraja developer portal: https://developer.safaricom.co.ke/
- Safaricom Daraja FAQ: https://developer.safaricom.co.ke/faqs
- Customer to Business (C2B) API: https://developer.safaricom.co.ke/apis/CustomerToBusiness
- M-Pesa Express simulation: https://developer.safaricom.co.ke/apis/MpesaExpressSimulate
- Safaricom M-PESA Business contact: M-PESABusiness@Safaricom.co.ke
