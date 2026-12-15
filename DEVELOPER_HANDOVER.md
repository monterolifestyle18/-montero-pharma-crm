# MONTERO Pharma CRM — Developer Handover

**Prepared:** 15 December 2026  
**Purpose:** Enable a professional developer to continue the existing Montero CRM without repeating discovery or rebuilding from scratch.

> **Security:** This is a sanitized public handover. It contains no Admin/staff passwords, OTPs, recovery tokens, Supabase service-role keys, private API keys, or customer contact details. Never add those to WhatsApp, GitHub, or this document.

## 1. Project and links

- **Product:** MONTERO Pharma CRM — The Pocket Jewel
- **Public repository:** https://github.com/monterolifestyle18/-montero-pharma-crm
- **Default branch:** `main`
- **Larger feature branch:** `feature/quick-add-company-division`
- **PR #1:** https://github.com/monterolifestyle18/-montero-pharma-crm/pull/1 — open Draft; not merged.
- **PR #2:** https://github.com/monterolifestyle18/-montero-pharma-crm/pull/2 — GitHub reports closed/merged; contains password-recovery work. Confirm deployment and real recovery flow.
- **Production app:** https://montero-pharma-crm.pages.dev/ (authenticated)
- **Previously tested feature Preview:** https://9d3caa01.montero-pharma-crm.pages.dev/ (authenticated; verify that the deployment is still current)
- **No-login public demo:** https://public-developer-handover.montero-pharma-crm.pages.dev/demo/ — fictional sample data, read-only, no Supabase connection. All 11 demo navigation views were browser-checked; no errors or writes were observed.

Repository is public, so the developer can read code and public documents without signing into the owner's GitHub account. Production CRM access still requires a separately provisioned account.

## 2. What the product must do

MONTERO Pharma CRM is a mobile-first PWA for Montero's pharma marketing field team and an Admin web panel. Target platforms: Android, iPhone and desktop/web.

### Marketing journey
1. Employee signs in and lands directly on **New Visit**, not Dashboard.
2. Select a Pharma Company from Company Master. The feature branch includes quick-add company controls.
3. Select a PMT/contact belonging to that company. PMT choices must be filtered by company.
4. Contact records capture name, designation, division, specialty, phone, email and notes.
5. Division dropdown links to the PMT/contact; staff can create a new division under the permitted ownership rule.
6. Record visit date/time (default to current local date/time), purpose, discussion, outcome, follow-up, customer email/phone, required model, proposed rate, quantity, delivery date and remarks.
7. Attach up to five visit sample photos (JPG/PNG/WebP, max 5 MB each); images must remain private.
8. Prepare a quotation with one or multiple products, quantity, proposed rate, per-line GST and packing.
9. Submit to Admin for final rate/GST approval. Marketing must not approve or dispatch a quotation.
10. Marketing sees only their own visits/reports/quotations.

### Admin journey
- Admin Dashboard and team-wide reporting.
- Manage Companies, PMT/Contacts, Divisions, Products and Packings.
- Invite, list, activate and deactivate Marketing users.
- Review product submissions and approve/reject them.
- Review quotations, set approved unit price and GST for each line, approve/reject, preview/print PDF, and track manual dispatch.
- Admin sees team-wide visits and reports.

## 3. Functional modules and expected behavior

| Module | Required behavior |
|---|---|
| Dashboard | Admin summary cards and shortcuts. Marketing must land on New Visit. |
| Company Master | Name, type, address, city, state, pincode, phone, email, website, notes; shared dropdown. |
| PMT / Contacts | Company-linked contacts; designation, division, specialty, phone, email, notes; PMT dropdown filtered by company. |
| Division Master | Division dropdown on PMT/contact; Marketing may add within policy; only Admin edits/deletes master. |
| Product Master | Name, SKU, description, unit, base price, GST, active/approval status and image. Marketing requests stay pending/inactive until Admin approval. |
| Packing Master | Shared active packing dropdown; quick-add from quotation line; Admin controls master edits/deletes. |
| New Visit | Local date/time default, company/PMT, notes, outcome, follow-up, model/price/qty, delivery date, remarks, up to 5 private photos. |
| Reports | Date range and company filters, daily/date-wise/company-wise visit summary, company-wise contacts/quotations, CSV export. Marketing sees own data; Admin sees team data. |
| Quotations | Multi-product line items, quantity, proposed rate, per-line GST, packing; calculate subtotal, tax and grand total. |
| Admin Approvals | Approve/reject quote and set final price/GST per line in one transaction. Marketing cannot forge approval/dispatch fields. |
| Quotation PDF | Montero-branded PDF with customer, product lines, packing, GST, totals, terms and signatory; use the final owner-approved letterhead. |
| Dispatch | Current documented flow uses browser Print/Save PDF and the user's mail app; PDF attachment and sending are manual. Automatic email is not implemented. |
| Employee Management | Admin invitation/list/activate/deactivate via protected Edge Function. |

## 4. Existing technical setup

- **Frontend:** Static HTML, CSS and JavaScript; Supabase JS v2 client; PWA manifest and service worker.
- **Backend:** Supabase Auth, PostgreSQL, RLS, triggers, RPC and Edge Functions.
- **Storage:** Private Supabase Storage bucket named `visit-samples` is used for visit samples and product images. Do not make it public.
- **Hosting:** Cloudflare Pages project `montero-pharma-crm`.
- **Supabase:** Project label `Montero`; was Active/Healthy at the last check. Obtain access via an invited developer account; do not share the owner's password or service-role key.
- **Employee Edge Function:** `employee-management` Version 6 was Active with JWT verification at last check.

### Current public tables seen in the schema
- `profiles`: id, full_name, role, is_active (Auth email is in auth.users, not in this table).
- `companies`: shared company details and created_by.
- `contacts`: company_id, name, designation, division_id, specialty, phone, email and notes.
- `divisions`: name, is_active and created_by.
- `products`: SKU/name/description/unit/base_price/gst_rate/is_active/created_by/approval_status/image_path/image_alt.
- `packings`: name, description, is_active and created_by.
- `visits`: staff_id, company_id, contact_id, visit_at, purpose, discussion_notes, outcome, next_follow_up_at, customer/requirement fields and remarks.
- `visit_samples`: visit_id, file_path, caption and uploaded_by.
- `quotations`: header/customer/status/totals/approval and sent-tracking fields.
- `quotation_items`: per-product line, quantity, unit_price, gst_rate, totals, packing reference and approved_unit_price/approved_gst_rate.

### Latest read-only aggregate counts (15 Dec 2026)
| Table | Count |
|---|---:|
| companies | 1 |
| contacts | 2 |
| divisions | 1 |
| packings | 0 |
| products | 1 |
| visits | 1 |
| quotations | 0 |
| quotation_items | 0 |
| profiles | 2 |

These are aggregate counts only. Do not expose or copy actual customer/contact rows into a public demo.

## 5. Security and permissions

- RLS is enabled on inspected public business tables.
- Visits: Marketing reads/updates/deletes only own staff_id rows; Admin has team-wide access.
- Quotations: owner/Admin read access; own draft/pending flow and Admin-only approval transitions are guarded through RLS, triggers and an Admin-only approval RPC.
- Private role-check helper functions are stored in a private schema rather than exposed in the public API.
- Product submissions are intended to stay inactive/pending until Admin approves.
- Visit sample and product images use private Storage paths and signed URLs.
- Edge Function checks the caller's active Admin profile server-side before employee management actions.
- A prior Security Advisor check reported **Leaked Password Protection Disabled** as the remaining warning. Re-check current Auth Security settings; do not assume it has been enabled.
- The owner added the Preview redirect pattern `https://*.montero-pharma-crm.pages.dev/**` to Supabase Auth Redirect URLs during the 10 Dec 2026 session, while keeping the Production Site URL. Verify it is still present.

## 6. What has been checked and what has not

### Checked
- Admin successfully signed in on the owner's mobile browser.
- TinyFish Admin session inspected Dashboard, Reports, Quotations, Approvals, Divisions, Employee Management and other modules without reported page errors.
- Reports showed date/company filters and CSV export; one visit row was present. Purpose/Outcome/Requirement were blank on that row, so determine whether the source record was blank or the UI mapping is wrong.
- Quotations and Approvals loaded but showed empty states because there were no quotation records/pending approvals.
- Division Master showed one active division.
- Read-only schema inspection and RLS policy inspection were completed.
- Rollback-only SQL simulations passed for role safeguards and quotation approval logic. No test rows were retained.

### Not yet fully verified
- Current Cloudflare Production and Preview deployment SHAs/status.
- Full real Admin + Marketing browser end-to-end testing on the current deployed feature build.
- New Nilesh/Marketing password recovery email link → new password → re-login round-trip, especially after the later PR #2 change.
- Complete live workflow: add company/division, PMT company filtering, visit/photo save, CSV report, multi-product quotation, Admin line approval/rejection, PDF, manual sent tracking.
- Android/iPhone responsive layout and PWA install.
- Current Auth Security Advisor state.

## 7. Current branch/release state

1. `main` is the default/production-bound branch.
2. GitHub reports PR #1 (feature/quick-add-company-division) is open and Draft, not merged. It contains most of the extended CRM functionality; review this branch and its migrations before implementing duplicate features.
3. GitHub reports PR #2 (fix/password-recovery-live) is closed/merged. It changes password recovery/first-time password setup code. Confirm main's resulting commit and Cloudflare deployment before relying on the fix.
4. The last recorded Preview URL may be stale. Always check the latest Cloudflare deployment for the intended branch.
5. Do not merge the larger feature PR or publish a production release until the owner approves after acceptance testing.

## 8. Priority backlog

1. Verify current Production and Preview builds and record their branch/commit SHAs.
2. Complete separate Admin and Marketing login tests; confirm Marketing opens New Visit.
3. Complete one password recovery email round-trip; avoid repeated reset requests because Supabase rate limiting was observed.
4. Re-check Preview redirect URLs and Leaked Password Protection.
5. Inspect the Reports row with blank purpose/outcome/requirement values.
6. Confirm the owner’s approved Packing Master list; current table count is zero.
7. Verify product image and visit sample flows with private storage and signed URLs.
8. Verify multi-product quotation totals, item-wise packing/GST, atomic Admin approval/rejection and Marketing restrictions.
9. Confirm final Montero letterhead/quotation format source asset before replacing print layout.
10. Confirm product catalogue assets, Excel import/export templates and any remaining master fields.
11. Improve phone responsiveness: the owner observed a desktop-style layout on a phone.
12. Document automatic email as out of scope until a provider is configured; current documented sending is manual via user's mail app.

## 9. Developer acceptance checklist

- [ ] Public docs and no-login demo open without the owner's account.
- [ ] No-login demo uses fictional data only; no Supabase client, production data or write actions.
- [ ] Production and Preview build SHAs/status recorded.
- [ ] Admin lands on Dashboard; Marketing lands on New Visit.
- [ ] Marketing A cannot read Marketing B's visits/quotations.
- [ ] Company filters PMT list; division associations are correct.
- [ ] Company/division quick-add and duplicate prevention work under server-side permissions.
- [ ] Marketing product request is pending/inactive until Admin approval.
- [ ] Packing dropdown loads options from Packing Master and stores packing per quotation line.
- [ ] Visit date/time defaults locally; required fields and up to five photos work.
- [ ] Reports show correct purpose/outcome/model, date/company filters and CSV export.
- [ ] Quotation line quantities/rates/GST and totals are correct.
- [ ] Admin approve/reject is atomic; Marketing cannot change approved rates/GST/status.
- [ ] Final quotation PDF uses the owner-approved Montero letterhead and correct totals.
- [ ] Manual dispatch tracking is clear; no automatic email claim unless implemented and tested.
- [ ] Password reset works end-to-end and new password can sign in.
- [ ] PWA installation and responsive UI pass Android/iPhone-sized testing.
- [ ] RLS, Storage policies, triggers, RPC, Edge Function and Security Advisor are re-audited.

## 10. Safe handover and access

- Start with the public repository and inspect main, the feature branch, PR #1, PR #2 and migration history. Do not rebuild from scratch.
- The owner should invite the developer to GitHub/Supabase using least privilege. Never request passwords, OTPs, service-role keys or recovery URLs over WhatsApp.
- Use a separate test Marketing user and fictional seed data for acceptance testing.
- The public demo must remain a static, read-only sample: no Supabase connection, no API key, no production data, and no save/edit/delete actions.
- Work on a dedicated branch and Preview deployment; record commit SHA and URL. Get the owner's approval before Production merge/deploy.
- After release, document backup/rollback, migrations, deployment SHA, test evidence and residual risks.

## 11. Public preview links

- **Repository:** https://github.com/monterolifestyle18/-montero-pharma-crm
- **Existing authenticated app:** https://montero-pharma-crm.pages.dev/
- **Known authenticated feature preview:** https://9d3caa01.montero-pharma-crm.pages.dev/
- **No-login public demo:** https://public-developer-handover.montero-pharma-crm.pages.dev/demo/ — fictional data, read-only, no Supabase connection.

**Never use the authenticated app URL as the public no-login demo. Never give the developer the owner's Admin login.**
