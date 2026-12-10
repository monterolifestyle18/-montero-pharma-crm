# MONTERO CRM — Live Project Status

Last updated: 2026-12-06

## Supabase audit completed (2026-12-06)
- Owner ran a read-only schema/RLS audit query successfully.
- Eight expected public tables exist: companies, contacts, products, profiles, quotation_items, quotations, visit_samples, visits.
- RLS is enabled on all eight tables; `relforcerowsecurity` is false on all eight.
- `profiles` columns: id, full_name, role, is_active, created_at, updated_at. No email column; authentication email is separate.
- Visible Admin profile: role=admin, is_active=true, full_name is empty. Do not update without owner confirmation.
- Visits policies scope reads/updates/deletes to staff_id=auth.uid() or admin; inserts require active user and own staff_id.
- Quotations reads are scoped to creator or admin. Insert policy allows draft/pending_approval and checks creator/active user; further audit needed to ensure employees cannot set approval/sent fields on insert or bypass approval workflow.
- Companies/contacts are readable by active users; create own rows; update own or admin; delete admin-only. This supports shared read access to masters.
- Product management is admin-only; active users can read active products.
- Profiles policies: admin manage all; users read own or admin.
- RLS conditions were inspected from pg_policies; helper function definitions, triggers, constraints, and auth-user/profile mapping still need review.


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
| Root form/schema field alignment | First correction committed | Contacts, Products, Visits fields and creator/staff IDs aligned to audited schema; needs live smoke test |
| Supabase live schema audit | Done (read-only schema, RLS, functions, triggers, constraints) | Owner supplied SQL audit outputs on 2026-12-06 |
| RLS / role isolation audit | Partial | Policies reviewed; quotation approval field tampering and helper-function execution privileges still need targeted verification |
| Admin + 2 employee accounts | Not verified | Confirm profiles and auth users after schema audit |
| Cloud-backed New Visit | Not implemented | Replace localStorage trial flow with Supabase writes |
| Company / PMT / Product / Packing masters | Partial demo only | Connect to verified schema |
| Admin rate / packing approval | Demo only | Implement server-backed approval state |
| Quotation PDF + send lock | Demo only | Implement only after schema and approval security |
| Reports / exports / follow-ups | Demo only | Connect to shared database |
| Mobile / PWA end-to-end test | Not complete | Test on owner's Android and staff devices |

## Latest code work (2026-12-06)\n- Commit `1fb1788a2d417a51517ff625aeb022d5c8350b48`: aligned root CRM contact/product/visit form field names with live schema; fixed creator/staff ownership fields and empty optional values.\n- This is a first schema-alignment patch, not full CRM completion. It requires Cloudflare deployment and authenticated live testing.
- Commit `2ce2c3cc6d24dd3138deb3ab1648b263d0034526`: product form now supplies valid defaults (`Piece`, base price `0`, GST `0`) for NOT NULL database columns, preventing blank-to-NULL insert failures.\n\n## Safety / rollout rules
- Do not enter real customer data or issue quotations until database schema, Row Level Security, and role permissions have been verified.
- Never commit Supabase service-role keys, passwords, or OTPs. The browser publishable key is safe only with correct RLS.
- Do not treat the localStorage marketing trial as a shared multi-user CRM.

## Next working session — Step 1
1. Owner opens Supabase project `nmgtndssfopzekgthslm`.
2. Open **Table Editor** and share a screenshot showing the existing table names (no secrets).
3. Inspect relevant tables and RLS policies before making database changes.


## Product master correction support (2026-12-06)
- Live screenshot confirmed first product insert succeeded, but values saved differed from intended test values: SKU 9010 (expected 9045), unit 20 (expected Piece), product name `Maxx BallPen -Red` (expected `Maxx Ballpen Red`); price ₹25 and GST 18% matched.
- Commit `c5906fc3d5f01f6859ff812322e109e7c1788852`: added Admin-only Edit action to product list so the saved row can be corrected in-app; prompts validate name, SKU, unit, base price and GST. Await Cloudflare deployment and live correction test.


## Company and PMT master workflow (2026-12-06)
- Commit `dc6ad367dcf867a76c03ec2640f84f5cffdc836d`: Company form expanded with type, address, pincode, phone, email and website. Contacts now select a company from the shared companies table instead of manually entering UUID. Visit form now selects company and contact from existing masters. Needs live Cloudflare deployment and test with a test company/contact.


## Edit actions across CRM lists (2026-12-06)
- User requested Edit on all modules to correct spelling/data-entry mistakes. Commit `f21c3a9dd1c8d59ad984055b6397c04558306161` adds row-level Edit actions and field editing for companies, contacts, products, visits and quotations. Supabase RLS remains the enforcement boundary; marketing users can only update records permitted by existing policies (e.g. own visits/own draft quotations; companies/contacts where owner/admin policy allows). Admin can edit all configured fields. Live deployment and per-role tests still required. Approval workflow and quotation send controls remain incomplete.


## Division master for PMTs (2026-12-06)
- Added additive SQL migration `supabase/migrations/202612060001_division_master.sql` to create a secured Division Master and nullable `contacts.division_id` foreign key; existing contacts are preserved.
- Added Admin-only Divisions module, Division dropdown on Doctors / Contacts, and PMT selector labels showing contact name, designation and division.
- Commits: migration `55d3c26da3c7f8917a0de5afde60ebac56e9d465`; UI `0dcf38db09182d9ad2172f14f30c18ec24455d33`; PMT selector display `98e7cb7d250ee8fd428154138285e155f42ff62d`.
- Required before UI works: Admin must run the additive migration once in Supabase SQL Editor; then Cloudflare Pages auto-deploys from main. This has not yet been run or live-verified.


## Login landing-page correction (2026-12-06, latest)
- Commit `b4fcaf79b64cbc3706f825443c2c9818d083ecad` updates root `index.html`.
- After successful Supabase profile lookup, users with role `marketing` are routed directly to the existing Daily Visits form; users with role `admin` are routed to Dashboard.
- This corrects the previous behavior where every role was sent to Dashboard.
- Cloudflare Pages deployment and live test are still pending confirmation. This change does not yet add the richer multi-product visit-entry workflow.

## Next session checklist
1. Confirm Cloudflare Pages has deployed commit `b4fcaf7`.
2. Sign in with a marketing account and confirm it opens Daily Visits directly; Admin should still open Dashboard.
3. Continue replacing the browser-only marketing preview with Supabase-backed production modules. Do not represent the preview as production data.
4. Implement and test visit line items (multiple products, quantity, proposed rate, packing, item-wise GST and sample images), then admin quotation approval and printable quotation.


## Session checkpoint — 2026-12-06 (work paused for tomorrow)
- Owner navigated Cloudflare Workers & Pages to the project's **Deployments** tab.
- Cloudflare screenshot showed the Production deployment list with latest commit `f425fcf` at the top, description beginning “Record latest login routing ch…”, and older Production deployment `b4fcaf7` (“Open New Visit first for marke…”) below it.
- A separate GitHub commit page for `f425fcf` showed **4/4 checks passed** and parent commit `b4fcaf7`.
- Important: Cloudflare's actual deployment detail/status (Success/Failed) was **not yet opened or confirmed**. Do not claim deployment succeeded based only on GitHub checks or the Production list.
- Next session starts here: open Cloudflare → Workers & Pages → `montero-pharma-crm` → Deployments; open the latest `f425fcf` Production deployment and verify its status. Then test marketing login opens Daily Visits first (Admin should open Dashboard).
- User asked to save progress through today and continue tomorrow; no additional SQL or settings changes were made during the final navigation session.

## Company-wise PMT filtering update (2026-12-06)
- Commit `65872b5057de5c09bb02278a37ebfbf132f085e8` updates the root CRM `index.html`.
- In the Daily Visits / New Visit form, the PMT/Contact dropdown now waits for a Company selection and queries `contacts` filtered by the selected `company_id`.
- Changing the Company clears the previous PMT selection and reloads contacts for the newly selected company. Empty result and query-error states are shown.
- Existing Company and Contact records are not modified; this is a frontend-only change.
- Status: committed to GitHub main; Cloudflare deployment and live browser verification are NOT yet confirmed. Next: verify the new commit is deployed, then test at least two companies and confirm each shows only its own PMTs.
- Division migration remains a separate pending item; do not assume it has been applied to Supabase.


## Admin Employee Management — initial implementation (2026-12-06)
- Commit `c1c21bcf141b0b6030a5fc98ffe4b45c42a10c68`: added Supabase Edge Function source at `supabase/functions/employee-management/index.ts`. It verifies the caller's active Admin profile server-side, supports listing Auth users joined to profiles, invitation-based Marketing user creation with matching profile upsert, and activate/deactivate. Service-role key is read only from Edge Function secrets; it is not included in frontend code.
- Commit `218b5955301408df80ce84318e34e56ac0b59a53`: added Admin-only Employee Management navigation/page to `index.html`, with invitation form, employee list, and activation controls.
- Cloudflare Preview deployment for frontend commit `218b595` succeeded: `https://4d4bba21.montero-pharma-crm.pages.dev`. Runtime browser test is not yet confirmed. The Supabase Edge Function is NOT deployed yet.
- Required Supabase setup before use: deploy function `employee-management`; configure Edge Function secrets `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, and `SITE_URL=https://montero-pharma-crm.pages.dev`. Never expose service-role key in browser/GitHub.
- After deployment, test with Admin: list existing users, invite one test Marketing email, verify matching `profiles` row (`role=marketing`, `is_active=true`), accept invitation/set password, and confirm login opens Daily Visits. Test deactivate/reactivate. Do not use real employee accounts until these checks pass.
- Known scope: password reset UI and employee visit-count reporting are not included in this initial implementation; add after core invite/login path is verified.


## Company and Division quick-add controls (2026-12-09)
- Branch: `feature/quick-add-company-division`; Draft PR #1 targets `main`.
- Root authenticated CRM frontend adds **+ Add New Company** beside Company dropdowns in Doctors / Contacts and Daily Visits, and **+ Add New Division** beside the Division dropdown in Doctors / Contacts. New records are selected immediately after successful insert; duplicate names are checked before insert.
- Company creation relies on the existing companies INSERT policy documented in the 2026-12-06 RLS audit (active users can create their own rows). Division staff INSERT policy was added in the live project during the 2026-12-09 session and is now also recorded in the migration with an ownership check (`created_by = auth.uid()`).
- GitHub reports the PR commit's Netlify deploy-preview status as successful. This is a preview only; it is not Production. The established Production URL is Cloudflare Pages: https://montero-pharma-crm.pages.dev. Do not confuse the Netlify onboarding page with the CRM app or create a new Netlify site.
- **Not merged / not production-deployed.** Admin and Marketing authenticated runtime tests, company/division insert tests, and mobile layout checks remain outstanding. Do not enter real customer data or issue quotations until these tests pass.


## Marketing workspace guardrails (2026-12-09)
- Commit `10c830e14287413da79222640a03a47c3eb72b8b` on `feature/quick-add-company-division` limits Marketing navigation to **New Visit**, **Doctors / Contacts**, and **Products**; Admin-only pages are also blocked by the page router if opened directly.
- Marketing visit list explicitly filters by the signed-in profile's `staff_id`; the Supabase RLS policy remains the actual security boundary.
- New Visit date/time now defaults to the user's current local date and time, while remaining editable.
- This is still a branch/PR change, not a Production deployment. It has not yet been runtime-tested with a Marketing login. The employee-management Edge Function is still not deployed and needs the project owner's Supabase secret configuration; no secrets were requested or committed.


## Release verification checkpoint — 2026-12-10
This section supersedes earlier status notes above where they describe the Employee Management function as not deployed.

### Verified live backend changes
- Supabase project `Montero` (`nmgtndssfopzekgthslm`) is active and healthy.
- Auth Site URL is set to `https://montero-pharma-crm.pages.dev`; the owner added the Production redirect URL.
- Live migration `secure_division_staff_insert_policy` enforces active-user status and `created_by = auth.uid()` for Marketing Division inserts.
- Live migration `crm_security_hardening` adds a database trigger preventing non-admin users from setting quotation approval/dispatch metadata; it also removes anonymous access to privileged helper routines and adds missing foreign-key indexes.
- Live migration `move_rls_helpers_to_private_schema` moves SECURITY DEFINER RLS helpers from the exposed `public` schema to `private`; RLS policy references continue to use them.
- Supabase Edge Function `employee-management` is Active at Version 6 with JWT verification enabled. Invitation redirects prefer a validated HTTPS origin belonging to this exact Cloudflare Pages project, then fall back to SITE_URL / Production.
- SQL simulation tests passed inside rolled-back transactions: Marketing can create/update its own draft but cannot forge approval metadata; Admin can perform approval and sent-state transitions. No test rows were retained.
- Supabase Security Advisor no longer reports anonymous-accessible SECURITY DEFINER functions or authenticated access to those functions in the exposed public schema. Remaining warnings include leaked-password protection being disabled and multiple permissive RLS policies flagged for performance.

### Current frontend / deployment state
- Latest feature branch: `feature/quick-add-company-division`; Draft PR #1 remains unmerged.
- Cloudflare Pages Production remains on `main`; no production deployment was triggered by this checkpoint.
- The last verified Preview deployment before the newest backend commits was a successful Cloudflare build with the Forgot Password / Set Password UI. A new branch build must be checked after the latest commit before relying on its URL.
- The owner must add a Supabase Auth Redirect URL wildcard for Cloudflare Pages previews (recommended: `https://*.montero-pharma-crm.pages.dev/**`) before password reset/invitation links from preview hosts can be reliably tested. Keep Site URL on the exact Production URL.

### Still not production-ready — do not issue quotations or enter live customer data yet
- Admin and Marketing browser login tests and the real Nilesh password-recovery email round-trip are not yet complete.
- Quotation and Admin Approval screens are still placeholders; PDF generation, product-wise quotation items/GST flow, approval UI and email dispatch are not implemented. Database safeguards are in place, but the quotation workflow is not complete.
- Product image upload/storage and a Packing master/dropdown are not implemented. Product writes are currently Admin-only at the database layer, although Marketing can view Products.
- Visit sample/file upload and full daily/company-wise reporting/export flows still need implementation and testing.
- No "zero errors" or production certification claim should be made until role-based browser smoke tests and the remaining feature scope are completed.


### Additional policy and UI checks — 2026-12-10
- Live migration `consolidate_permissive_rls_policies` replaced overlapping Admin `FOR ALL` policies with explicit role policies while preserving the intended access matrix. Supabase Advisor now reports no multiple-permissive-policy warnings.
- Rolled-back SQL test confirms Marketing can insert/read its own Division, but cannot update or delete it.
- Supabase Advisor's only remaining Warning is Leaked Password Protection Disabled; it requires the Auth security setting to be enabled in the Supabase Dashboard.
- The Marketing Products view is now read-only with a clear notice because the current products RLS policy intentionally allows writes only to Admin. This prevents a misleading form/save error until the Marketing product-request + image workflow is implemented.
- Cloudflare preview smoke test for commit `4745f16` passed the login-page rendering and empty-email reset validation checks with no browser console/page errors. This was a UI smoke test only, not a real password-reset or signed-in workflow test.


### UI permission polish — 2026-12-10
- Marketing Edit actions are now shown only for records owned by the signed-in Marketing profile (visits match `staff_id`; companies/contacts match `created_by`; quotations match own draft records). This mirrors the live RLS ownership rules and avoids presenting unavailable edit actions.
- PWA service-worker cache advanced to `montero-crm-v4` so devices refresh the newest branch UI.
- Latest branch inline JavaScript and service-worker JavaScript passed syntax parsing. This is a syntax check, not a substitute for signed-in browser tests.


### Multi-product quotations — implementation added 2026-12-10
- The authenticated CRM quotation module now supports creating a quotation with multiple product lines, quantity, proposed unit rate and product-wise GST; it saves draft header + line items, then submits the quote to Admin approval.
- Admin Approvals now lists pending quotations, lets Admin set approved rate and GST per item line, and rejects or approves the entire quotation.
- Product-line approved rates are stored separately in `quotation_items.approved_unit_price` and `approved_gst_rate`; Marketing cannot set or alter them.
- New `public.approve_quotation(...)` RPC is SECURITY INVOKER, Admin-only via the private RLS helper, validates every line, updates item rates and parent totals in one transaction, and rolls back the whole approval if any item fails.
- Approved quotations can be previewed in a Montero-branded print layout and saved as PDF using the browser's Print dialog. An Admin can prepare a `mailto:` message and separately mark the quote sent after manually sending it and attaching the PDF. This does not send email automatically.
- Rolled-back SQL tests passed for Admin approval of two item lines (different rates/GST) and for Marketing being blocked from setting approved line rates or calling the Admin approval RPC.
- JavaScript syntax parsing passed after the UI changes. Real browser testing with signed-in Admin and Marketing accounts remains outstanding.

### Remaining limitations
- Supabase Auth preview redirect wildcard and leaked-password protection dashboard setting are still outstanding; Site URL and exact Production redirect are already set.
- Real Nilesh password-recovery email round-trip and signed-in Admin/Marketing end-to-end tests are not yet complete.
- Product image upload/storage, Packing master/dropdown, visit sample image uploads, full daily/company-wise report exports, and automatic email delivery are still not implemented. Email preparation uses the user's mail client; the PDF must be attached manually.
- Do not mark the application production-certified until the outstanding setup and signed-in role tests pass. Do not enter live customer data or dispatch quotations until that validation is complete.


## Release checkpoint — 2026-12-10 (latest implementation)
This section supersedes older notes above wherever a feature was later implemented.

### New implementation now in the feature branch
- Multi-product quotation creation with per-line quantity, proposed price, and GST; draft header and quotation items save to Supabase before submission for Admin approval.
- Admin Approvals screen lets Admin approve/reject a quote and set approved price/GST for every line. Approval is processed through the SECURITY INVOKER `approve_quotation` RPC, which locks the pending quote, checks every line and duplicate IDs, updates item prices and header totals in one database transaction.
- Approved quotation preview uses Montero branding, product lines, packing, GST totals, terms and authorised signatory. Browser Print / Save PDF is available. Email is prepared through the user's mail client; the user must attach the PDF and send it. Admin can then mark the quotation Sent. No automatic email delivery is claimed.
- Added Packing master with active dropdown and quick-add from each quotation line; Marketing can add new packing names, while only Admin can edit/delete the master.
- Marketing can submit products with proposed base price/GST, description and one image; product remains inactive and pending until Admin approves. Admin can create and edit official products and approve/reject Marketing submissions.
- Product images use the existing private `visit-samples` Storage bucket in separate object paths. Only the owner/Admin can view pending images; after product approval, active staff can view the product image. No public bucket was created.
- New Visit supports up to five JPG/PNG/WebP sample photos (5 MB each) in private Storage, linked to the visit by `visit_samples` rows. Photos are opened with short-lived signed URLs.
- Added cloud-backed Reports with date/company filters, company-wise visit/contacts/quotation summary and Visit CSV export. Marketing reads only its own visits/quotations according to RLS; Admin reads team-wide data.
- Marketing Edit controls are limited to records the signed-in user owns. PWA service-worker cache is now `montero-crm-v5`.

### Live database / security checks
- Supabase project `Montero` remains ACTIVE_HEALTHY. Employee Management Edge Function Version 6 is Active with JWT verification enabled.
- Security migrations cover quotation approval metadata, private RLS helpers, consolidated role policies, Packing, Marketing product submission, private product image policy and quotation line approval metadata.
- `quotations.sent_via` column is now present for the Admin Mark Sent action.
- Rolled-back SQL tests passed for Marketing Division ownership; Marketing quotation draft editing but not approval metadata; Admin product-wise quotation approval with two different rates/GST; correct totals (₹484.80 in the test case); Mark Sent with `sent_via`; duplicate item IDs rejected; Marketing product image pointer attach allowed only once on own pending product; Marketing cannot activate/approve products. All test data was rolled back.
- JavaScript syntax parsing passes for the latest inline application script and service worker.
- Supabase Advisor currently reports one remaining Warning: Leaked Password Protection Disabled. Other exposed SECURITY DEFINER, overlapping permissive policy and missing FK-index warnings are clear.

### Latest repository / rollout
- Feature branch head: `195c9b0d006d0757bcfbf1768c8f2cd90f219eef`. Branch is 45 commits ahead of `main`, 0 behind. Draft PR #1 is mergeable but unmerged.
- Production remains on `main`; no Cloudflare Production deploy has been triggered by this work.
- Latest Preview for the prior head was successful; Cloudflare must finish the auto-preview build for the current branch head before using its URL.

### Still required before declaring production-ready
- Add Supabase Auth Redirect URL pattern `https://*.montero-pharma-crm.pages.dev/**` (the exact Production URL is already allowed), and enable leaked-password protection in Supabase Auth settings. These are dashboard Auth settings not exposed by the connected Supabase database/function actions.
- Test an actual Nilesh password recovery email round-trip and separately sign in as Admin and Marketing in the current Preview. These identity/browser tests have not yet been completed.
- Confirm UI end-to-end for Company/Division add, PMT filtering, visit form/photo upload, report CSV, multi-product quote creation, Admin approval/rejection, preview/print and Mark Sent.
- Email sending is manual via the user's mail app; PDF attachment is manual. No integrated mail provider is configured.
- Product images are stored in the private existing `visit-samples` bucket, not a dedicated product-images bucket; object access is role/owner scoped.
- No zero-error or production certification claim is warranted until the signed-in browser tests and remaining dashboard Auth settings are completed. Keep Production untouched until then.


### Final UI wiring check — 2026-12-10
- Visit sample photo buttons are wired to the private signed-URL gallery.
- Product image view buttons are wired for Marketing owners/Admin; product images remain private.
- Marketing boot path explicitly opens `visits` (labelled **New Visit**) after login.
- Latest branch inline app script and service worker both pass JavaScript syntax parsing.
- Latest code head after these wiring fixes: `925d62c5ed5a129e69dffcdc47ffccb099bd490d`. Cloudflare auto-preview for this exact head must be confirmed before using its deployment URL.
