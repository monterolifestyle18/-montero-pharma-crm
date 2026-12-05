# MONTERO Pharma CRM

Initial Supabase-connected PWA build.

Includes email/password login, profile role/active check, dashboard counts, and basic company/contact/product/visit entry and listing views. Responsive layout, PWA manifest and service worker included.

Important: this is an initial integration build, not production-certified. It assumes tables and columns named in the frontend. Confirm the live schema and Row Level Security before staff rollout. Quotation PDF generation, product-wise GST calculation, approval actions, sample-photo uploads, reports/exports and end-to-end testing are still outstanding. Never put a Supabase secret/service-role key in this repository. The publishable key is intended for browser use only when correct RLS policies are enabled.