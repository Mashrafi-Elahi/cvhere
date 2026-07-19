import {
  isOriginAllowed,
  optionsResponse,
  publicError,
  jsonResponse,
  readSmallJson,
} from "../_shared/http.ts";
import {
  classifySource,
  deviceCategory,
  hashSalt,
  isKnownBot,
  networkHint,
  safeDocumentKind,
  safeTrackingCode,
  safeUsername,
  sha256Hex,
  trustedCountryCode,
} from "../_shared/request_signals.ts";
import {
  authenticatedUserId,
  serviceClient,
} from "../_shared/supabase.ts";

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return optionsResponse(request);
  if (request.method !== "POST") {
    return publicError(request, "method_not_allowed", 405);
  }
  if (!isOriginAllowed(request)) {
    return publicError(request, "origin_not_allowed", 403);
  }

  try {
    const body = await readSmallJson(request);
    const username = safeUsername(body.username);
    const documentKind = safeDocumentKind(body.kind);
    const anonymousId = typeof body.anonymousVisitorId === "string"
      ? body.anonymousVisitorId.trim()
      : "";
    if (
      !username
      || !documentKind
      || !/^[A-Za-z0-9_-]{16,128}$/.test(anonymousId)
    ) {
      return publicError(request, "invalid_view_event", 400);
    }

    const salt = hashSalt();
    const visitorHash = await sha256Hex(`${salt}|visitor|${anonymousId}`);
    const rateHash = await sha256Hex(
      `${salt}|view-rate|${networkHint(request)}|${documentKind}|${username}`,
    );
    const client = serviceClient();

    const { data: allowed, error: rateError } = await client.rpc(
      "consume_public_rate_limit_internal",
      {
        p_action: "record_view",
        p_fingerprint_hash: rateHash,
        p_window_seconds: 60,
        p_max_hits: 30,
      },
    );
    if (rateError || !allowed) {
      return jsonResponse(request, {
        accepted: true,
        recorded: false,
        reason: rateError ? "unavailable" : "rate_limited",
      }, 202);
    }

    const viewerUserId = await authenticatedUserId(request, client);
    const trackingCode = safeTrackingCode(body.trackingCode);
    const referrer = typeof body.referrer === "string"
      ? body.referrer
      : request.headers.get("referer");
    const source = classifySource(body.source, referrer);
    const isBot = isKnownBot(request);

    const { data, error } = await client.rpc(
      "record_public_cv_view_internal",
      {
        p_username: username,
        p_document_kind: documentKind,
        p_country_code: trustedCountryCode(request),
        p_source: source,
        p_device_category: deviceCategory(request),
        p_anonymous_visitor_hash: visitorHash,
        p_tracking_code: trackingCode,
        p_is_bot: isBot,
        p_viewer_user_id: viewerUserId,
      },
    );

    if (error) {
      return jsonResponse(request, {
        accepted: true,
        recorded: false,
        reason: "unavailable",
      }, 202);
    }

    return jsonResponse(request, { accepted: true, ...data }, 202);
  } catch {
    // Analytics is best-effort and must never stop the public PDF.
    return jsonResponse(request, {
      accepted: true,
      recorded: false,
      reason: "unavailable",
    }, 202);
  }
});
