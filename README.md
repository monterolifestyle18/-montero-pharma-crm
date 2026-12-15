# MONTERO Pharma CRM — Developer Handover

This branch contains a **public, sanitized developer handover** and an **isolated no-login read-only demo**. The demo uses fictional sample data only and does not connect to Supabase or production records.

## Open the handover

- [Developer Handover & Product Requirements](./DEVELOPER_HANDOVER.md)

## Open the sample demo

After Cloudflare Pages finishes deploying this branch, open:

- https://public-developer-handover.montero-pharma-crm.pages.dev/demo/

If that preview alias is not yet active, open the branch's latest Cloudflare Pages deployment and append `/demo/` to its deployment URL.

## Important security notes

- Do not share owner/staff passwords, OTPs, recovery links, Supabase service-role keys or private API keys.
- The no-login demo is fictional and read-only. It is a product walkthrough, not an operational CRM and not a substitute for authenticated acceptance tests.
- The authenticated app and production database must not be exposed through public demo routes.
