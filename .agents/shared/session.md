# CVHere session handoff

Date: 2026-07-19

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
- The shared dark footer now centers a Mashrafi Elahi credit and links “Talk to
  the developer” to the developer GitHub profile.
- Static release SEO now includes honest metadata and JSON-LD, a no-JavaScript
  product summary, route-aware indexing defaults, `robots.txt`, `sitemap.xml`
  and `llms.txt`. Real public CV profiles stay out of the sitemap by default.

## Verified locally

- `dart format lib test`: pass.
- `flutter analyze`: pass after the landing/footer/SEO changes.
- `flutter test`: 112 pass.
- Edge helper tests: 16 pass.
- Six landing visual baselines were inspected at 360/1440 for hero, insights
  and footer layouts.
- `flutter build web --release`: pass; `build/web` contains the crawler files
  and approved branding assets.

## External verification still required

- Apply migrations and deploy/test Edge Functions in the intended Supabase
  project; the local machine has no Supabase CLI, PostgreSQL client, or Deno.
- Configure and test Supabase email/OAuth, Cloudflare Pages, trusted country
  forwarding, and optional wildcard subdomains.
- Rotate any database password exposed outside the deployment environment
  before linking the Supabase CLI. The Flutter client still requires only the
  project URL and publishable key through build-time configuration.
- Run the interactive Chrome acceptance pass when browser automation is
  available. Current coverage is Flutter widget/golden testing plus release
  asset/HTTP smoke checks.
