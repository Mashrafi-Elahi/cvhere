import {
  corsHeaders,
  isOriginAllowed,
  optionsResponse,
  publicError,
  jsonResponse,
} from "../_shared/http.ts";
import {
  safeDocumentKind,
  safeUsername,
} from "../_shared/request_signals.ts";
import { serviceClient } from "../_shared/supabase.ts";

function safePdfFilename(value: unknown): string {
  const raw = typeof value === "string" ? value : "resume.pdf";
  const sanitized = raw
    .replace(/[\r\n"\\/]/g, "_")
    .replace(/[^\p{L}\p{N}._ -]/gu, "_")
    .trim()
    .slice(0, 120);
  return sanitized.toLowerCase().endsWith(".pdf")
    ? sanitized
    : `${sanitized || "resume"}.pdf`;
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return optionsResponse(request);
  if (request.method !== "GET") {
    return publicError(request, "method_not_allowed", 405);
  }
  if (!isOriginAllowed(request)) {
    return publicError(request, "origin_not_allowed", 403);
  }

  const requestUrl = new URL(request.url);
  const username = safeUsername(requestUrl.searchParams.get("username"));
  if (!username) return publicError(request, "invalid_username", 400);
  const documentKind = safeDocumentKind(
    requestUrl.searchParams.get("kind"),
  );
  if (!documentKind) {
    return publicError(request, "invalid_document_kind", 400);
  }

  try {
    const client = serviceClient();
    const { data, error } = await client.rpc(
      "resolve_published_document_internal",
      {
        p_username: username,
        p_document_kind: documentKind,
      },
    );
    const resolved = Array.isArray(data) ? data[0] : null;

    if (error || !resolved) {
      return publicError(request, "published_cv_not_found", 404);
    }

    const filename = safePdfFilename(resolved.original_filename);
    const wantsDownload = requestUrl.searchParams.get("download") === "1";
    if (requestUrl.searchParams.get("file") === "1") {
      const { data: pdf, error: pdfError } = await client.storage
        .from("cv-pdfs")
        .download(resolved.storage_path);
      if (pdfError || !pdf) {
        return publicError(request, "pdf_temporarily_unavailable", 503);
      }
      const disposition = wantsDownload ? "attachment" : "inline";
      return new Response(pdf, {
        status: 200,
        headers: {
          ...corsHeaders(request),
          "Content-Type": "application/pdf",
          "Content-Length": String(pdf.size),
          "Content-Disposition":
            `${disposition}; filename="resume.pdf"; filename*=UTF-8''${
              encodeURIComponent(filename)
            }`,
          "Cache-Control": "private, no-store, max-age=0",
          "X-Content-Type-Options": "nosniff",
          "Content-Security-Policy": "sandbox",
          "Access-Control-Expose-Headers":
            "Content-Length, Content-Disposition, Content-Type",
        },
      });
    }

    const pdfUrl = new URL(request.url);
    pdfUrl.search = "";
    pdfUrl.searchParams.set("username", username);
    pdfUrl.searchParams.set("kind", documentKind);
    pdfUrl.searchParams.set("file", "1");
    if (wantsDownload) pdfUrl.searchParams.set("download", "1");

    return jsonResponse(request, {
      username: resolved.resolved_username,
      documentKind: resolved.document_kind,
      displayName: resolved.display_name,
      professionalTitle: resolved.professional_title,
      originalFilename: filename,
      fileSize: resolved.file_size,
      pageCount: resolved.page_count,
      scanStatus: resolved.scan_status,
      updatedAt: resolved.updated_at,
      expiresAt: resolved.expires_at,
      pdfUrl: pdfUrl.toString(),
    });
  } catch {
    return publicError(request, "public_cv_service_unavailable", 503);
  }
});
