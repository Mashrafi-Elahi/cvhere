# CVHere 1.1 Supabase backend

This directory contains the private-PDF, username, report, and CV View Insights
backend. It contains no credentials and is not a substitute for the root
product README.

## Apply

Install the free Supabase CLI, link the intended project, and review the SQL
before running:

```sh
supabase db push
```

Apply migrations before deploying a frontend that exposes referral links. In
Supabase Auth, allow the final and local `/profile**` redirect patterns so
email-confirmation and OAuth redirects can retain the `?ref=` query string.

The migrations create:

- `profiles`, `published_cvs`, `reports`, `tracking_links`,
  `cv_view_events`, and `cv_view_daily_aggregates`;
- private one-inviter-per-account referral records plus an owner-only verified
  referral-count function;
- the private `cv-pdfs` bucket with a 10 MB hard limit and stricter Edge limits
  of 10 MB for CVs and 5 MB for résumés;
- one CV slot plus one temporary 30-day résumé slot per account;
- immutable
  `{auth.uid()}/{cv|resume}/versions/{random-uuid}.pdf` objects with owner read
  access limited to the versions selected by current metadata;
- case-insensitive, normalized username uniqueness and reserved-name checks;
- RLS and service-only upload/finalization RPCs;
- durable account-deletion requests; and
- report throttling, view deduplication, and a daily 90-day raw-event purge.

The migration is the source of truth for policies. Do not make `cv-pdfs`
public in the dashboard.

## Edge secrets

Set these project-specific Supabase Edge Function secrets, never as Flutter
defines:

```text
CVHERE_HASH_SALT
ALLOWED_ORIGINS
```

Hosted functions receive `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` from
Supabase automatically. Local function serving can supply those platform values
through an ignored environment file, but they must never enter Flutter or
source control.
`CVHERE_HASH_SALT` must be a random value of at least 32 characters.
`ALLOWED_ORIGINS` is a comma-separated list such as
`https://cvhere.me,https://www.cvhere.me`.

The Flutter build uses only `SUPABASE_URL` and a publishable key. A service-role
key bypasses RLS and must remain inside Edge Function secrets.

Deploy the public and authenticated owner endpoints after migrations:

```sh
supabase functions deploy upload-cv --no-verify-jwt
supabase functions deploy delete-cv --no-verify-jwt
supabase functions deploy public-cv --no-verify-jwt
supabase functions deploy submit-report --no-verify-jwt
supabase functions deploy record-view --no-verify-jwt
```

The request-classification unit tests run without credentials:

```sh
node --experimental-strip-types --test \
  supabase/functions/_tests/request_signals_test.ts
node --experimental-strip-types --test \
  supabase/functions/_tests/pdf_upload_test.ts
```

After starting the disposable local Supabase stack, run the rollback-only
database contract test with:

```sh
supabase test db
```

The functions have `verify_jwt = false` so public recruiter endpoints work and
each endpoint can apply its own explicit authorization contract. Authorization
is still controlled: only the server-held service role can call internal RPCs.
`upload-cv` and `delete-cv` require and independently validate an authenticated
bearer session; the public endpoints do not.

## Contracts

`GET /functions/v1/public-cv?username=ayesha-rahman&kind=cv` resolves an active,
published document and returns public metadata plus a controlled PDF-delivery
URL.
Use `kind=resume` for the temporary résumé. That URL re-checks document kind,
publication, and résumé expiry on every request before proxying bytes from the
private bucket. Append `download=1` for a safe download filename. It never
returns the database owner ID, storage path, bucket credential, or service
credential.

`POST /functions/v1/upload-cv?filename=document.pdf&kind=cv` accepts an
authenticated raw `application/pdf` body. Use `kind=resume` for the résumé
slot. It enforces the selected slot's limit while reading, checks the extension
and `%PDF-` signature, rejects encrypted/malformed files, parses a
server-derived 1–10 page count, and verifies a positive first-page size. It
stores an immutable private version and calls a service-only transaction to
switch only that slot's database pointer and force it unpublished. Only after
that commit does it remove the previous version for the same slot. A failed
pre-commit upload leaves both live documents untouched. Because version 1.1 has
no server-side text classifier, a normal accepted upload is stored
conservatively as `uncertain`; manual-review submissions use
`manual_review_requested`.

`POST /functions/v1/delete-cv?kind=cv` also requires an authenticated session;
use `kind=resume` for the temporary slot. It unpublishes first, removes the
selected private object, then deletes metadata only if it still points to that
same object. Retrying is safe, and a concurrent replacement cannot make the
delete remove the newer pointer accidentally.

`POST /functions/v1/submit-report` accepts:

```json
{
  "username": "ayesha-rahman",
  "kind": "cv",
  "reason": "not_a_cv",
  "details": "Optional detail",
  "anonymousVisitorId": "browser-generated-url-safe-id"
}
```

The allowed reasons are `not_a_cv`, `adult_or_explicit`,
`malware_or_suspicious`, `impersonation`, `harassment_or_hateful`,
`copyright_or_privacy`, and `other`. The endpoint hashes transient request
signals and never stores a raw IP address.

`POST /functions/v1/record-view` accepts:

```json
{
  "username": "ayesha-rahman",
  "kind": "cv",
  "anonymousVisitorId": "at-least-16-url-safe-characters",
  "source": "linkedin",
  "referrer": "https://www.linkedin.com/",
  "trackingCode": "24-lowercase-hex-characters"
}
```

Call it only after the PDF viewer has successfully loaded. Do not await it
before showing the PDF. Failures deliberately return an accepted/no-count
response so analytics cannot break recruiter access. The endpoint excludes a
validated signed-in owner, classifies known preview/search crawlers as bots,
and deduplicates the same browser/CV/tracking-link combination for ten minutes.
The anonymous identifier is stored only as a salted hash; clearing browser
storage can make a returning person appear unique again.

Share links may use `source=linkedin`, `source=whatsapp`, `source=email`, or
`source=facebook`. Job tracking links use the opaque `t` query parameter and
send its value as `trackingCode`; private labels never enter a public URL or
public response.

Owners call `get_cv_view_insights(p_published_cv_id, p_days)` with 7, 30, or 90.
Raw visitor hashes are not queryable from Flutter. Migration
`202607190004_cvhere_upload_hardening.sql` schedules
`rollup_and_purge_cv_view_events_internal(90)` daily with `pg_cron`. Confirm the
`cvhere-retention-daily` job after migration deployment and monitor failures.
Daily unique counts older than retention are approximate when summed across
days.

Use `set_document_publication(p_published_cv_id, p_is_published)` for atomic
publish/unpublish transitions. The selected row carries its document kind. The
function maintains `published_at`, assigns a bounded 30-day expiry to a
published résumé, and refuses to publish inactive accounts or blocked scan
decisions.

Authenticated clients check a candidate with
`is_username_available(p_username)`. It returns `false` for malformed or
reserved names, `false` when another account owns the case-insensitive name,
and `true` for an unclaimed name or the caller's existing name. This RPC is only
advisory; `claim_username(...)` and the unique database constraint remain the
atomic authority.

Referral attribution uses `register_referral(p_referrer_username)` while the
authenticated caller has not yet claimed any profile. The function rejects
self-referral, ignores missing/inactive referrers, preserves the first inviter,
and refuses late attribution once the caller has a profile.
`get_referral_count()` returns only the signed-in referrer's invited accounts
that currently have an active profile. Both functions are authenticated-only;
the underlying `private.referrals` table is not client-readable.

## Trusted country metadata

Country defaults to Unknown. Never send a browser-derived country.

To use Cloudflare location metadata, proxy the `record-view` request through a
Cloudflare Worker that:

1. discards any incoming `x-cvhere-country` and
   `x-cvhere-edge-secret` headers;
2. sets `x-cvhere-country` from trusted `request.cf.country`;
3. sets `x-cvhere-edge-secret` from a Worker secret;
4. forwards to the Supabase Edge endpoint.

Then configure matching Edge secrets:

```text
CVHERE_TRUST_COUNTRY_HEADER=x-cvhere-country
CVHERE_EDGE_PROXY_SECRET=<same Worker secret>
```

Without both values, the Edge Function intentionally records no country.

## Cloudflare Pages

`web/_redirects` provides Flutter SPA fallback for direct route refreshes.
`web/_headers` supplies CSP, MIME sniffing protection, referrer policy,
permissions policy, frame restrictions, and no-cache rules for the app shell.
Cloudflare Pages copies both files into the Flutter release output. Recheck the
CSP whenever adding a new external origin.
