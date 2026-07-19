import { PDFDocument } from "npm:pdf-lib@1.17.1";

import {
  isOriginAllowed,
  jsonResponse,
  optionsResponse,
  publicError,
} from "../_shared/http.ts";
import {
  immutablePdfPath,
  isOwnedPdfPath,
  maximumBytesFor,
  PdfUploadError,
  readPdfBody,
  requirePdfContentType,
  requirePdfFilename,
  scanStatusForUpload,
  validateAndInspectPdf,
} from "../_shared/pdf_upload.ts";
import {
  safeDocumentKind,
  safeUsername,
} from "../_shared/request_signals.ts";
import {
  authenticatedUserId,
  serviceClient,
} from "../_shared/supabase.ts";

const bucket = "cv-pdfs";

type JsonRecord = Record<string, unknown>;

function asRecord(value: unknown): JsonRecord | null {
  if (value === null || Array.isArray(value) || typeof value !== "object") {
    return null;
  }
  return value as JsonRecord;
}

function committedRecord(value: unknown): JsonRecord {
  const root = asRecord(Array.isArray(value) ? value[0] : value) ?? {};
  return asRecord(root.cv)
    ?? asRecord(root.record)
    ?? asRecord(root.published_cv)
    ?? root;
}

function previousStoragePath(value: unknown): string | null {
  const root = asRecord(Array.isArray(value) ? value[0] : value);
  const path = root?.previous_storage_path ?? root?.previousStoragePath;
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

  const requestUrl = new URL(request.url);
  const username = safeUsername(requestUrl.searchParams.get("username"));
  if (!username) return publicError(request, "invalid_username", 400);
  const documentKind = safeDocumentKind(
    requestUrl.searchParams.get("kind"),
  );
  if (!documentKind) {
    return publicError(request, "invalid_document_kind", 400);
  }

  let filename: string;
  try {
    requirePdfContentType(request.headers.get("content-type"));
    filename = requirePdfFilename(requestUrl.searchParams.get("filename"));
  } catch (error) {
    if (error instanceof PdfUploadError) {
      return publicError(request, error.code, error.status);
    }
    return publicError(request, "invalid_upload_request", 400);
  }

  try {
    const client = serviceClient();
    const userId = await authenticatedUserId(request, client);
    if (!userId) return publicError(request, "authentication_required", 401);

    const bytes = await readPdfBody(
      request.body,
      request.headers.get("content-length"),
      maximumBytesFor(documentKind),
    );
    const inspection = await validateAndInspectPdf(bytes, async (pdfBytes) => {
      const document = await PDFDocument.load(pdfBytes, {
        ignoreEncryption: false,
        throwOnInvalidObject: true,
        updateMetadata: false,
      });
      const pageCount = document.getPageCount();
      const firstPage = pageCount > 0 ? document.getPage(0) : null;
      const size = firstPage?.getSize();
      return {
        pageCount,
        firstPageWidth: size?.width ?? 0,
        firstPageHeight: size?.height ?? 0,
      };
    });

    const storagePath = immutablePdfPath(
      userId,
      crypto.randomUUID(),
      documentKind,
    );
    let uploadError: unknown;
    try {
      const result = await client.storage.from(bucket).upload(
        storagePath,
        bytes,
        {
          cacheControl: "private, max-age=0, no-store",
          contentType: "application/pdf",
          upsert: false,
        },
      );
      uploadError = result.error;
    } catch {
      // The request outcome may be ambiguous, so remove the immutable path.
      await client.storage.from(bucket).remove([storagePath]);
      return publicError(request, "pdf_storage_failed", 503);
    }
    if (uploadError) {
      await client.storage.from(bucket).remove([storagePath]);
      return publicError(request, "pdf_storage_failed", 503);
    }

    const manualReview = requestUrl.searchParams.get("manualReview") === "1";
    const scanStatus = scanStatusForUpload(manualReview);
    let committed: unknown;
    let commitError: unknown;
    try {
      const result = await client.rpc(
        "commit_document_upload_internal",
        {
          p_user_id: userId,
          p_document_kind: documentKind,
          p_storage_path: storagePath,
          p_original_filename: filename,
          p_file_size: bytes.byteLength,
          p_page_count: inspection.pageCount,
          p_scan_status: scanStatus,
        },
      );
      committed = result.data;
      commitError = result.error;
    } catch {
      await client.storage.from(bucket).remove([storagePath]);
      return publicError(request, "pdf_commit_failed", 503);
    }

    if (commitError || !committed) {
      await client.storage.from(bucket).remove([storagePath]);
      return publicError(request, "pdf_commit_failed", 503);
    }

    let cleanupPending = false;
    const previousPath = previousStoragePath(committed);
    if (previousPath && previousPath !== storagePath) {
      if (!isOwnedPdfPath(previousPath, userId, documentKind)) {
        cleanupPending = true;
      } else {
        const { error: cleanupError } = await client.storage.from(bucket).remove(
          [previousPath],
        );
        cleanupPending = cleanupError !== null;
      }
    }

    const record = committedRecord(committed);
    return jsonResponse(request, {
      uploaded: true,
      publishedCvId: record.published_cv_id ?? record.id,
      username: record.username ?? username,
      documentKind,
      originalFilename: record.original_filename ?? filename,
      fileSize: record.file_size ?? bytes.byteLength,
      pageCount: record.page_count ?? inspection.pageCount,
      scanStatus: record.scan_status ?? scanStatus,
      isPublished: record.is_published ?? false,
      updatedAt: record.updated_at,
      cleanupPending,
    }, 201);
  } catch (error) {
    if (error instanceof PdfUploadError) {
      return publicError(request, error.code, error.status);
    }
    return publicError(request, "pdf_upload_unavailable", 503);
  }
});
