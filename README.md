# CVHere 1.1 — PDF link host

CVHere gives an existing résumé PDF a clean, recruiter-friendly public link.
An owner signs in, claims a unique username, validates and previews the actual
PDF, then publishes it at:

```text
https://cvhere.me/u/username
```

Recruiters can view, open, download, print, copy, share, use WhatsApp, or report
the published document. Owners can replace, unpublish, or delete their PDF and
see private CV View Insights.

Repository: [github.com/Mashrafi-Elahi/cvhere](https://github.com/Mashrafi-Elahi/cvhere)

## Product journey

1. Open `/` and choose **Host my CV**.
2. Sign up or log in with email/password, Google, or LinkedIn.
3. Claim a case-insensitive unique username.
4. Select a PDF and complete the real seven-stage blue validation scan.
5. Preview the selected file, then publish it.
6. Share `/u/username`; the signed-out page is read-only.
7. Manage publication, replacement, sharing, analytics, and tracking links from
   `/profile`.

Implemented routes are `/`, `/blog`, `/host`, `/login`, `/signup`, `/profile`,
`/u/:username`, `/report/:username`, and `/settings`. Unknown paths show a 404,
and `web/_redirects` enables direct route loads and browser refreshes. `/blog`
contains the founder article explaining what CVHere view signals can and cannot
prove.

`/u/demo` uses the bundled synthetic sample résumé and works without Supabase.
It is a product demo only and is never substituted for a user's selected PDF.

## Run locally

Install the stable Flutter SDK, then:

```bash
flutter pub get
flutter run -d chrome
```

Without build-time Supabase values, the landing page and `/u/demo` remain
available. Account pages explain that online services are not configured and
do not crash.

For a local, in-memory acceptance flow with fake account and storage services:

```bash
flutter run -d chrome --web-port 7357 \
  --dart-define=CVHERE_DEMO_MODE=true \
  --dart-define=CVHERE_SITE_ORIGIN=http://localhost:7357
```

`CVHERE_DEMO_MODE` uses browser/device-local fake state and attempts to retain it
in local preferences for refresh testing. Browser quota can prevent a large PDF
from surviving refresh, but the current session remains usable. Demo mode must
never be enabled for production.

## Supabase production setup

CVHere uses `supabase_flutter` with a publishable client key. Never place a
service-role key in Flutter, a `--dart-define`, source control, or browser
configuration. The Flutter app does not use a PostgreSQL connection string or
database password; keep those outside the repository and rotate any credential
that has been pasted into chat, logs, or issue trackers.

1. Create a Supabase project.
2. In Authentication, enable email/password and email confirmation for
   production. Set the Site URL to the deployed origin. Add
   `https://cvhere.me/profile**` and `http://localhost:7357/profile**` to the
   allowed redirect URLs; add the same `/profile**` pattern for each exact Pages
   preview origin you use. The wildcard covers referral query strings carried
   through email confirmation and OAuth.
3. Configure Google and LinkedIn (OIDC) providers in Supabase if those buttons
   should be active. Add the provider callback URLs shown by Supabase to each
   provider console.
4. Install and authenticate the Supabase CLI, link the intended project, review
   the SQL, and apply the migrations:

   ```bash
   npm install --save-dev supabase
   npx supabase login
   npx supabase link --project-ref YOUR_PROJECT_REF
   npx supabase db push --dry-run
   npx supabase db push
   ```

   Deploy the migrations before the updated Flutter client. Referral
   registration depends on the database RPCs created by the final migration.

5. Set the CVHere-specific Edge Function secrets:

   ```dotenv
   # .env.supabase (already ignored by .gitignore)
   CVHERE_HASH_SALT=RANDOM_VALUE_AT_LEAST_32_CHARACTERS
   ALLOWED_ORIGINS=https://cvhere.me,https://www.cvhere.me,http://localhost:7357
   ```

   ```bash
   npx supabase secrets set --env-file .env.supabase
   ```

   Hosted Supabase Edge Functions receive `SUPABASE_URL` and
   `SUPABASE_SERVICE_ROLE_KEY` from Supabase automatically. Do not copy the
   service-role key into a local command, Flutter build, or committed file.
   `CVHERE_HASH_SALT` must be random and at least 32 characters.
   `ALLOWED_ORIGINS` is comma-separated, for example
   `https://cvhere.me,https://www.cvhere.me,http://localhost:7357`.

6. Deploy the public endpoints and the authenticated owner upload/delete
   boundary:

   ```bash
   npx supabase functions deploy upload-cv --no-verify-jwt
   npx supabase functions deploy delete-cv --no-verify-jwt
   npx supabase functions deploy public-cv --no-verify-jwt
   npx supabase functions deploy submit-report --no-verify-jwt
   npx supabase functions deploy record-view --no-verify-jwt
   ```

7. Run or build with only the public client values:

   ```bash
   flutter run -d chrome --web-port 7357 \
     --dart-define=SUPABASE_URL=https://PROJECT.supabase.co \
     --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY \
     --dart-define=CVHERE_SITE_ORIGIN=http://localhost:7357

   flutter build web --release \
     --dart-define=SUPABASE_URL=https://PROJECT.supabase.co \
     --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY \
     --dart-define=CVHERE_SITE_ORIGIN=https://cvhere.me
   ```

The migrations create `profiles`, `published_cvs`, `reports`,
`tracking_links`, `cv_view_events`, and retained daily aggregates. They also
create the private `cv-pdfs` bucket with a 5 MB limit. Keep it private.
Accepted files use immutable private
`{auth.uid()}/versions/{random-uuid}.pdf` objects. The database points to
exactly one current version, and owners can read only that selected object.
`upload-cv` validates the bytes server-side before atomically changing that
pointer, then removes the previous version. A failed replacement therefore
cannot overwrite the live PDF. Public resolution and PDF delivery go through
`public-cv`, which re-checks that the account and CV are active and published
on every file request. It never exposes private bucket credentials. Row Level
Security keeps profiles, PDFs, tracking links, reports, and raw analytics
tenant-scoped. See
[`supabase/README.md`](supabase/README.md) for endpoint contracts, trusted edge
country metadata, retention, and operational details.

## Username and account rules

Usernames are normalized to lowercase, must be 3–30 characters, use only
letters, numbers, and hyphens, and cannot begin or end with a hyphen. Product
and system names such as `admin`, `api`, `cvhere`, `host`, `login`, `profile`,
`report`, `settings`, `signup`, `support`, `templates`, `demo`, and `www` are
reserved. The database constraint and `claim_username` RPC enforce the claim
atomically; a client-side availability check is only advisory.

Version 1.1 email/password registration accepts an explicit allowlist of
established consumer providers, including Gmail, Outlook/Hotmail, Proton Mail,
Yahoo, iCloud, Fastmail, GMX, Tuta, and Zoho. The complete list lives in
`lib/src/services/email_domain_policy.dart`. Custom organization domains are a
current limitation. Supabase provides persistent sessions, email verification,
password-reset delivery, OAuth, and logout. The account-deletion action
durably records the request, deactivates and unpublishes the account
immediately, and cannot be reversed by claiming another username. Final
Auth-user deletion still requires the operator's configured deletion process.

## PDF validation and scanner

Version 1.1 hosts one active raw PDF per account. A file must:

- have a `.pdf` extension and a compatible MIME type when one is supplied;
- begin with the `%PDF-` signature;
- parse successfully;
- be 5 MB or smaller and contain 1–10 pages;
- not be encrypted or password-protected; and
- contain at least one renderable page.

The local Dart scanner reports real progress through reading, PDF verification,
page checks, text extraction, a basic safety inspection, preview preparation,
and ready-to-publish. Its English/Bangla résumé-likeness heuristic returns
`likelyResume`, `uncertain`, or `unlikelyResume` with readable reasons.
Uncertain files require owner confirmation. Unlikely files are not
automatically published and may be submitted for manual review. Failed or
cancelled files are not uploaded, and extracted résumé text is not stored.

Production uploads then pass through the authenticated `upload-cv` Edge
Function. It independently enforces MIME type, extension, body size, signature,
encryption rejection, parser success, server-derived page count, and a usable
first page. Client-supplied size, page count, and “likely résumé” status are not
trusted. Until a server text-classification service exists, accepted normal
uploads are conservatively stored as `uncertain`; publication still requires a
completed local scan and any confirmation that scan requested. Versioned
storage and an atomic metadata switch make replacement crash-safe.

This is deterministic validation and heuristic classification, not AI, malware
scanning, OCR, or a guarantee that a file is safe. An optional Python/FastAPI
scanner is not implemented in this release; the working Dart scanner remains
the production path.

## Reports, sharing, and CV View Insights

The public page has a small Report control. Allowed reasons include non-CV
content, adult/explicit content, suspicious files, impersonation,
harassment/hateful content, copyright/privacy issues, and other. Submission is
rate-limited and deduplicated server-side, stores no public reporter identity,
and never removes a CV automatically from one report.

CV View Insights records a human view only after the PDF viewer loads. Owners
can see totals, approximate uniques, today/7-day activity, last-viewed time,
countries, sources, devices, recent activity, and 7/30/90-day filters. Known
crawlers, signed-in owner views, and rapid refreshes are excluded. Raw IP
addresses and extracted PDF text are not stored. The browser identifier is
hashed at the Edge; clearing browser storage may count the same person as new.
Analytics failure never blocks the recruiter from viewing the PDF.

Share links can attribute non-sensitive `source` values. Owners can also create
opaque `?t=` links for individual job applications, while private labels,
company names, and job titles stay owner-only.

Referral links use `/signup?ref=username` and carry only the inviter's public
username. An authenticated database function records at most one inviter for an
account during signup; callers who already claimed a profile cannot be
attributed later by visiting a crafted referral URL. The dashboard counts a
referral only after the invited account claims an active CVHere username.
Verified counts unlock free recognition labels at 1, 3, and 5 referrals. There
is no cash, subscription credit, or paid entitlement.

For trusted approximate country data behind Cloudflare, proxy `record-view`
through a Worker and set the matching `CVHERE_TRUST_COUNTRY_HEADER` and
`CVHERE_EDGE_PROXY_SECRET` Edge secrets as described in
[`supabase/README.md`](supabase/README.md). Otherwise country is correctly shown
as Unknown.

## Cloudflare Pages

Build with the production defines above and deploy `build/web` as the Pages
output directory. The repository includes:

- `web/_redirects` for Flutter SPA routing;
- `web/_headers` for CSP, `nosniff`, referrer and permissions policies, frame
  restrictions, and app-shell cache control;
- `web/robots.txt`, `web/sitemap.xml`, `web/llms.txt`, structured metadata, and
  route-aware indexing defaults. Only the product home and synthetic demo are
  submitted for indexing; private/account routes and real CV profiles are not.

Add `cvhere.me` as the Pages custom domain, keep HTTPS enforced, and verify
direct refreshes such as `/u/demo` and `/u/username`.

The simplest free deployment is a local release build followed by Cloudflare
Pages Direct Upload:

```bash
npx wrangler@latest login
npx wrangler@latest pages deploy build/web --project-name=cvhere --branch=main
```

Direct Upload projects cannot later be converted to Cloudflare's Git-integrated
project type. If automatic repository deployments are the priority, create the
Pages project with Git integration from the start instead.

After the domain is live, verify `/robots.txt`, `/sitemap.xml`, and `/llms.txt`
return `200`, submit the sitemap in Google Search Console, and confirm
Cloudflare bot rules do not challenge legitimate search crawlers. Search
placement is earned and cannot be guaranteed by metadata alone.

The guaranteed version 1.1 URL is `/u/username`. The Flutter router can also
interpret a single-label `username.cvhere.me` host, but wildcard delivery is an
external opt-in: create proxied wildcard DNS for `*.cvhere.me`, route it through
a Cloudflare Worker or hosting configuration that forwards to the same Pages
build while preserving the hostname, and test certificates, unknown usernames,
PDF delivery, and refreshes. Do not advertise subdomains until that wildcard
DNS and routing are live and verified.

## Verification

```bash
dart format lib test
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release
node --experimental-strip-types --test supabase/functions/_tests/request_signals_test.ts
node --experimental-strip-types --test supabase/functions/_tests/pdf_upload_test.ts
git diff --check
git status --short
```

Check the landing, upload scan, owner dashboard, signed-out public page,
download/print/share actions, report form, missing/unpublished states, and
responsive layouts at 360, 768, 1024, and 1440 CSS pixels. Release output is
written to `build/web`.

## Current limitations

- Production signup, storage, publication, reports, and analytics require the
  Supabase migrations, secrets, functions, Auth providers, and Flutter build
  defines above.
- OAuth consent screens, mail delivery, Cloudflare custom domains, wildcard
  routing, and trusted country metadata require external provider setup.
- An unlikely résumé can be stored privately with
  `manual_review_requested`, but an operator review queue and decision process
  still require external moderation operations.
- Password-protected files, PDFs over 5 MB or 10 pages, and unknown email
  providers are unsupported in version 1.1.
- The browser and operating system determine whether native Share, print, and
  file-save surfaces are available.
- Résumé detection is deliberately conservative and local. There is no OCR,
  AI/ML model, antivirus engine, Python scanner, exact visitor identity,
  marketplace, payment system, LaTeX workflow, or résumé builder promise in
  this release.
