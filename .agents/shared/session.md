# CVHere session handoff

Date: 2026-07-20

## Implemented

- CVHere 1.1 PDF-link hosting journey across landing, auth, username claim,
  seven-stage local PDF scan, owner dashboard, publication, signed-out public
  viewer, sharing, reporting, settings, and useful 404 routes.
- Supabase schema, RLS, private Storage, public PDF proxy, reports, CV View
  Insights, tracking links, durable deletion requests, and daily analytics
  retention.
- Authenticated Edge upload/delete boundary. The server revalidates raw PDF
  bytes, stores immutable owner-scoped versions, atomically switches metadata,
  and removes the prior version only after commit.
- Approved CVHere logo/icon assets are reused in Flutter and release-web
  favicon/manifest contexts without modifying the artwork.
- Bundled synthetic `/u/demo`, responsive route coverage, and Flutter-rendered
  360/1440 visual QA artifacts.
- Competitor-informed landing refinement: CV View Insights now has a restrained
  product-proof section before privacy controls, the final CTA mentions
  owner-only analytics without claiming visitor identity, and authenticated
  upload limits no longer appear to guests.
- The desktop header keeps How it works, Blog, View demo, Login, and Host my CV
  visible at normal desktop widths. Intermediate and signed-in widths use one
  accessible menu instead of dropping controls; 360/768/1024/1440 layouts are
  covered by widget tests.
- Early feedback is now an auto-advancing, draggable carousel with previous,
  next, position, and dot controls. Autoplay pauses during hover/drag and honors
  reduced-motion preferences.
- The shared dark footer now uses restrained Product, Resources, and Contribute
  groups. Open source was removed from the header; the footer provides
  Contribute on GitHub, issue reporting, privacy/settings, founder blog, and a
  professional developer-profile link without duplicate repository links.
- The landing page includes the preserved founder blog, product walkthrough,
  view-insights proof, and free supporter-referral UI. Referral attribution is
  private, first-inviter-only, and rejected server-side after an account has
  already claimed a profile, preventing crafted late-attribution links.
- Static release SEO now includes honest metadata and JSON-LD, a no-JavaScript
  product summary, route-aware indexing defaults, `robots.txt`, `sitemap.xml`
  and `llms.txt`. Real public CV profiles stay out of the sitemap by default.

## Verified locally

- `dart format lib test`: pass.
- `flutter analyze`: pass after the landing/header/footer/referral changes.
- `flutter test`: 120 pass.
- Edge helper tests: 16 pass.
- Ten landing visual baselines were inspected at 360/1440 for hero, insights,
  referrals, moving feedback, and footer layouts.
- `flutter build web --release`: pass; a temporary local server returned HTTP
  200 and `build/web` contains Cloudflare routing/security files, crawler files,
  and approved branding assets.

## External verification still required

- Link the intended Supabase project, review/apply all migrations before the
  client, configure `/profile**` redirect allow-list entries, and deploy/test
  the five existing Edge Functions.
- Configure and test Supabase email/OAuth, Cloudflare Pages, trusted country
  forwarding, and optional wildcard subdomains.
- Rotate any database password exposed outside the deployment environment
  before linking the Supabase CLI. The Flutter client still requires only the
  project URL and publishable key through build-time configuration.
- Run the interactive Chrome acceptance pass when browser automation is
  available. Current coverage is Flutter widget/golden testing plus release
  asset/HTTP smoke checks.
