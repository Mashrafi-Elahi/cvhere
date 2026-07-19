import {
  isOriginAllowed,
  jsonResponse,
  optionsResponse,
  publicError,
} from "../_shared/http.ts";
import { isOwnedPdfPath } from "../_shared/pdf_upload.ts";
import { safeDocumentKind } from "../_shared/request_signals.ts";
import {
  authenticatedUserId,
  serviceClient,
} from "../_shared/supabase.ts";

const bucket = "cv-pdfs";

function storagePathFrom(value: unknown): string | null {
  const decoded = Array.isArray(value) ? value[0] : value;
  if (typeof decoded === "string" && decoded.trim()) return decoded;
  if (decoded === null || Array.isArray(decoded) || typeof decoded !== "object") {
    return null;
  }
  const record = decoded as Record<string, unknown>;
  const path = record.storage_path ?? record.storagePath;
  return typeof path === "string" && path.trim() ? path : null;
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return optionsResponse(request);
  if (request.method !== "POST") {
    return publicError(request, "method_not_allowed", 405);
  }
  if (!isOriginAllowed(request)) {
    return publicError(request, "origin_not_allowed", 403);
  }

  try {
    const requestUrl = new URL(request.url);
    const documentKind = safeDocumentKind(
      requestUrl.searchParams.get("kind"),
    );
    if (!documentKind) {
      return publicError(request, "invalid_document_kind", 400);
    }
    const client = serviceClient();
    const userId = await authenticatedUserId(request, client);
    if (!userId) return publicError(request, "authentication_required", 401);

    const { data: begun, error: beginError } = await client.rpc(
      "begin_document_delete_internal",
      {
        p_user_id: userId,
        p_document_kind: documentKind,
      },
    );
    if (beginError) {
      return publicError(request, "pdf_delete_unavailable", 503);
    }

    const storagePath = storagePathFrom(begun);
    if (!storagePath) return publicError(request, "pdf_not_found", 404);
    if (!isOwnedPdfPath(storagePath, userId, documentKind)) {
      return publicError(request, "invalid_pdf_storage_path", 409);
    }

    const { error: storageError } = await client.storage.from(bucket).remove([
      storagePath,
    ]);
    if (storageError) {
      return publicError(request, "pdf_storage_delete_failed", 503);
    }

    const { data: finished, error: finishError } = await client.rpc(
      "finish_document_delete_internal",
      {
        p_user_id: userId,
        p_document_kind: documentKind,
        p_storage_path: storagePath,
      },
    );
    if (finishError) {
      return publicError(request, "pdf_metadata_delete_failed", 503);
    }
    if (finished !== true) {
      return publicError(request, "pdf_changed_during_delete", 409);
    }

    return jsonResponse(request, { deleted: true });
  } catch {
    return publicError(request, "pdf_delete_unavailable", 503);
  }
});
