# MONTERO CRM — Live Project Status

Last updated: 2026-12-06

## Current verified state
- Production frontend is hosted at Cloudflare Pages: https://montero-pharma-crm.pages.dev
- Marketing trial route: https://montero-pharma-crm.pages.dev/marketing/
- GitHub default branch: main
- Root app uses Supabase email/password authentication and reads `profiles` for the signed-in user's role and active status.
- Root app currently expects tables named `companies`, `contacts`, `products`, `visits`, and `quotations`; it has basic entry/list views only.
- Marketing route is a browser-localStorage trial. It is not connected to Supabase, and its role selector is not secure authentication.
- The current README explicitly says the build is not production-certified and that live schema/RLS must be verified.

## Delivery checklist
| Area | Status | Evidence / next action |
|---|---|---|
| GitHub + Cloudflare Pages | Existing | Confirm a fresh deployment after code changes |
| Existing frontend review | Done (initial review) | Root app and marketing trial inspected |
| Supabase live schema audit | Blocked on owner screenshot | Owner to open Supabase Table Editor and share table list |
| RLS / role isolation audit | Not verified | Inspect policies before staff data entry |
| Admin + 2 employee accounts | Not verified | Confirm profiles and auth users after schema audit |
| Cloud-backed New Visit | Not implemented | Replace localStorage trial flow with Supabase writes |
| Company / PMT / Product / Packing masters | Partial demo only | Connect to verified schema |
| Admin rate / packing approval | Demo only | Implement server-backed approval state |
| Quotation PDF + send lock | Demo only | Implement only after schema and approval security |
| Reports / exports / follow-ups | Demo only | Connect to shared database |
| Mobile / PWA end-to-end test | Not complete | Test on owner's Android and staff devices |

## Safety / rollout rules
- Do not enter real customer data or issue quotations until database schema, Row Level Security, and role permissions have been verified.
- Never commit Supabase service-role keys, passwords, or OTPs. The browser publishable key is safe only with correct RLS.
- Do not treat the localStorage marketing trial as a shared multi-user CRM.

## Next working session — Step 1
1. Owner opens Supabase project `nmgtndssfopzekgthslm`.
2. Open **Table Editor** and share a screenshot showing the existing table names (no secrets).
3. Inspect relevant tables and RLS policies before making database changes.
