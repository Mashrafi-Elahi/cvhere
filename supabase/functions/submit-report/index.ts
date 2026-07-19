import {
  isOriginAllowed,
  optionsResponse,
  publicError,
  jsonResponse,
  readSmallJson,
} from "../_shared/http.ts";
import {
  hashSalt,
  networkHint,
  safeDocumentKind,
  safeUsername,
  sha256Hex,
} from "../_shared/request_signals.ts";
import { serviceClient } from "../_shared/supabase.ts";

const reportReasons = new Set([
  "not_a_cv",
  "adult_or_explicit",
  "malware_or_suspicious",
  "impersonation",
  "harassment_or_hateful",
  "copyright_or_privacy",
  "other",
]);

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
    const reason = typeof body.reason === "string" ? body.reason : "";
    const details = typeof body.details === "string" ? body.details.trim() : "";
    if (
      !username ||
      !documentKind ||
      !reportReasons.has(reason) ||
      details.length > 2000
    ) {
      return publicError(request, "invalid_report", 400);
    }

    const salt = hashSalt();
    const userAgent = request.headers.get("user-agent") ?? "unknown-agent";
    const fingerprint = await sha256Hex(
      `${salt}|report|${networkHint(request)}|${userAgent}`,
    );

    const client = serviceClient();
    const { data: allowed, error: rateError } = await client.rpc(
      "consume_public_rate_limit_internal",
      {
        p_action: "submit_report",
        p_fingerprint_hash: fingerprint,
        p_window_seconds: 3600,
        p_max_hits: 3,
      },
    );
    if (rateError) {
      return publicError(request, "report_service_unavailable", 503);
    }
    if (!allowed) return publicError(request, "too_many_reports", 429);

    const { data: reportId, error } = await client.rpc(
      "submit_public_report_internal",
      {
        p_username: username,
        p_document_kind: documentKind,
        p_reason: reason,
        p_details: details,
        p_reporter_fingerprint_hash: fingerprint,
      },
    );

    if (error) {
      if (error.message.includes("duplicate_report")) {
        return publicError(request, "duplicate_report", 409);
      }
      if (error.message.includes("published_cv_not_found")) {
        return publicError(request, "published_cv_not_found", 404);
      }
      return publicError(request, "report_submission_failed", 503);
    }

    return jsonResponse(request, { submitted: true, reportId }, 201);
  } catch (error) {
    const code = error instanceof Error ? error.message : "";
    if (code === "request_too_large") {
      return publicError(request, code, 413);
    }
    if (code === "invalid_json_object" || error instanceof SyntaxError) {
      return publicError(request, "invalid_json", 400);
    }
    return publicError(request, "report_service_unavailable", 503);
  }
});
