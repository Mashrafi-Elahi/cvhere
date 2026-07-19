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
  360/1440 visual QA artifacts. The live demo uses the actual bundled PDF first
  and a preview rendered from that same PDF after a bounded viewer failure or
  stall, so it remains useful without Supabase or a working embedded renderer.
- Public PDF viewing now uses a shared multi-page surface: `pdfrx` on native
  Flutter targets and a browser-native PDF iframe on web. Inline and fullscreen
  views share the same source, expose a bounded retry/open fallback, and label
  the fullscreen title as CV or Résumé instead of generic “PDF.”
- Each account now has two independent document slots under one username: one
  CV (10 MB, `/u/username`, no automatic expiry) and one temporary résumé
  (5 MB, `/r/username`, 30-day publication). Legacy stored rows migrate to the
  CV slot without rewriting their metadata. Unsupported document-kind values
  fail explicitly.
- The host/profile/public/report flows, local backend, Supabase adapter, Edge
  endpoints, security helpers, analytics attribution, and new
  `202607200002_cvhere_document_slots.sql` migration all carry the selected
  document kind. Optional wildcard routing maps `username.cvhere.me` to the CV
  and `resume-username.cvhere.me` to the temporary résumé.
- Query-only navigation between `/host` and `/host?type=resume` now recreates
  the slot page and applies the requested kind without notifying listeners
  during widget construction; a regression test covers the prior
  `markNeedsBuild during build` failure.
- Competitor-informed landing refinement: CV View Insights now has a restrained
  product-proof section before privacy controls, the final CTA mentions
  owner-only analytics without claiming visitor identity, and authenticated
  upload limits no longer appear to guests.
- The desktop header keeps How it works, Blog, Live demo, Login, and Host my CV
  visible at normal desktop widths. Intermediate and signed-in widths use one
  accessible menu instead of dropping controls; 360/768/1024/1440 layouts are
  covered by widget tests.
- Early feedback is now an auto-advancing, draggable carousel with previous,
  next, position, and dot controls. Autoplay pauses during hover/drag and honors
  reduced-motion preferences.
- The shared dark footer now uses only restrained Product and Resources groups.
  Public GitHub/developer links and the “Built by” credit were removed. The
  blog byline is “Mashrafi Elahi · CSE student & developer.”
- The landing page includes the developer note, product walkthrough,
  view-insights proof, and a free-access referral ladder. Every new account
  includes 1 month; 5 verified referrals earn 6 months, 8 earn 1 year, and 10
  earn 3 years of CV View Insights. A clearly labelled 100-user
  temporary-promotion goal is shown.
  Entitlement activation remains pending backend enforcement; verified
  referrals are already counted. Attribution is private, first-inviter-only,
  and rejected server-side after an account has already claimed a profile.
- Static release SEO now includes honest metadata and JSON-LD, a no-JavaScript
  product summary, route-aware indexing defaults, `robots.txt`, `sitemap.xml`
  and `llms.txt`. Real public CV profiles stay out of the sitemap by default.

## Verified locally

- `dart format lib test`: pass.
- `dart format --output=none --set-exit-if-changed lib test`: pass.
- `flutter analyze --no-pub`: pass with no issues after the document-slot and
  browser-viewer changes.
- `flutter test --no-pub`: all 131 tests pass, including a real generated
  two-page PDF parsed and rendered through the production `pdfrx` parser.
- Edge helper tests: all 15 pass.
- Twelve visual baselines were inspected at 360/1440 for hero, insights,
  referrals, moving feedback, footer, and the live recruiter demo.
- `flutter build web --release --no-pub`: pass in 102.4 seconds; `build/web`
  contains
  Cloudflare routing/security files, crawler files, and the approved header,
  footer, favicon, 48/192/512 icon assets, demo PDF, and demo preview.
- Local release HTTP smoke checks returned 200 for the app shell, manifest, and
  bundled demo PDF (`application/pdf`). Browser-native iframe compilation
  passed; interactive Chrome automation could not run because the browser
  execution tool was unavailable in this task.
- `git diff --check` passes, `docs/EXECUTION_PLAN.md` remains ignored, tracked
  private/secret filename checks are empty, and no files are staged.
- While the final checks were running, checkpoint `c4d2ab1` appeared on
  `codex/cvhere-ui-refinement`; it was not created or pushed by this Codex
  session. The current anonymity, referral reward, live-demo, visual baseline,
  and handoff changes remain uncommitted.

## External verification still required

- Link the intended Supabase project, review/apply all migrations before the
  client, configure `/profile**` redirect allow-list entries, and deploy/test
  the five existing Edge Functions. The new document-slot SQL has been reviewed
  and its credential-free helpers are tested, but it has not been applied to a
  local or remote PostgreSQL instance in this session.
- Configure and test Supabase email/OAuth, Cloudflare Pages, trusted country
  forwarding, and optional wildcard subdomains.
- Rotate any database password exposed outside the deployment environment
  before linking the Supabase CLI. The Flutter client still requires only the
  project URL and publishable key through build-time configuration.
- Run the interactive Chrome acceptance pass when browser automation is
  available, specifically exercising a real multi-page upload, fullscreen
  scrolling, download/print/share, direct `/u` and `/r` refreshes, and 360 px
  browser rendering. Current coverage is Flutter widget/golden testing,
  production-parser multi-page testing, and release asset/HTTP smoke checks.
