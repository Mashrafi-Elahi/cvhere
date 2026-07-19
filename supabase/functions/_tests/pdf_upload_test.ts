import assert from "node:assert/strict";
import test from "node:test";

import {
  containsEncryptDictionary,
  hasExactPdfSignature,
  immutablePdfPath,
  isOwnedPdfPath,
  isOwnedVersionPath,
  maximumBytesFor,
  PdfUploadError,
  readPdfBody,
  requirePdfContentType,
  requirePdfFilename,
  scanStatusForUpload,
  validateAndInspectPdf,
} from "../_shared/pdf_upload.ts";

const encoder = new TextEncoder();
const userId = "550e8400-e29b-41d4-a716-446655440000";
const versionId = "018f2c7d-6b9a-7f10-8abc-1234567890ab";

function errorCode(expected: string) {
  return (error: unknown): boolean =>
    error instanceof PdfUploadError && error.code === expected;
}

test("requires the exact PDF media type and a safe .pdf filename", () => {
  assert.doesNotThrow(() => requirePdfContentType("application/pdf"));
  assert.throws(
    () => requirePdfContentType("application/pdf; charset=utf-8"),
    errorCode("invalid_content_type"),
  );
  assert.throws(
    () => requirePdfContentType("Application/PDF"),
    errorCode("invalid_content_type"),
  );
  assert.equal(requirePdfFilename("Ayesha résumé.PDF"), "Ayesha résumé.PDF");
  assert.throws(
    () => requirePdfFilename("../resume.pdf"),
    errorCode("invalid_pdf_filename"),
  );
  assert.throws(
    () => requirePdfFilename("resume.docx"),
    errorCode("invalid_pdf_filename"),
  );
});

test("reads a streamed body and enforces both declared and actual limits", async () => {
  const accepted = new ReadableStream<Uint8Array>({
    start(controller) {
      controller.enqueue(encoder.encode("%PDF-"));
      controller.enqueue(encoder.encode("body"));
      controller.close();
    },
  });
  assert.deepEqual(
    await readPdfBody(accepted, "9", 9),
    encoder.encode("%PDF-body"),
  );

  await assert.rejects(
    () => readPdfBody(new ReadableStream(), "10", 9),
    errorCode("pdf_too_large"),
  );

  const oversized = new ReadableStream<Uint8Array>({
    start(controller) {
      controller.enqueue(encoder.encode("12345"));
      controller.enqueue(encoder.encode("67890"));
      controller.close();
    },
  });
  await assert.rejects(
    () => readPdfBody(oversized, null, 9),
    errorCode("pdf_too_large"),
  );
});

test("checks the exact leading signature and rejects encryption dictionaries", () => {
  assert.equal(hasExactPdfSignature(encoder.encode("%PDF-1.7")), true);
  assert.equal(hasExactPdfSignature(encoder.encode(" %PDF-1.7")), false);
  assert.equal(
    containsEncryptDictionary(encoder.encode("%PDF-1.7\n/Encrypt 4 0 R")),
    true,
  );
  assert.equal(
    containsEncryptDictionary(encoder.encode("%PDF-1.7\n/Encryption false")),
    false,
  );
});

test("derives page facts through the server parser and applies page limits", async () => {
  const bytes = encoder.encode("%PDF-1.7\nminimal");
  assert.deepEqual(
    await validateAndInspectPdf(bytes, async () => ({
      pageCount: 2,
      firstPageWidth: 612,
      firstPageHeight: 792,
    })),
    { pageCount: 2, firstPageWidth: 612, firstPageHeight: 792 },
  );

  await assert.rejects(
    () =>
      validateAndInspectPdf(bytes, async () => ({
        pageCount: 0,
        firstPageWidth: 0,
        firstPageHeight: 0,
      })),
    errorCode("pdf_has_no_pages"),
  );
  await assert.rejects(
    () =>
      validateAndInspectPdf(bytes, async () => ({
        pageCount: 11,
        firstPageWidth: 612,
        firstPageHeight: 792,
      })),
    errorCode("pdf_too_many_pages"),
  );
  await assert.rejects(
    () =>
      validateAndInspectPdf(bytes, async () => ({
        pageCount: 1,
        firstPageWidth: 0,
        firstPageHeight: 792,
      })),
    errorCode("pdf_first_page_not_renderable"),
  );
});

test("rejects encrypted or malformed bytes before invoking the parser", async () => {
  let parserCalled = false;
  await assert.rejects(
    () =>
      validateAndInspectPdf(
        encoder.encode("%PDF-1.7\n/Encrypt 4 0 R"),
        async () => {
          parserCalled = true;
          return {
            pageCount: 1,
            firstPageWidth: 612,
            firstPageHeight: 792,
          };
        },
      ),
    errorCode("encrypted_pdf"),
  );
  assert.equal(parserCalled, false);

  await assert.rejects(
    () =>
      validateAndInspectPdf(encoder.encode("not a pdf"), async () => ({
        pageCount: 1,
        firstPageWidth: 612,
        firstPageHeight: 792,
      })),
    errorCode("malformed_pdf"),
  );
});

test("creates only immutable owner-scoped version paths", () => {
  const path = immutablePdfPath(userId, versionId);
  assert.equal(path, `${userId}/cv/versions/${versionId}.pdf`);
  assert.equal(isOwnedVersionPath(path, userId), true);
  const resumePath = immutablePdfPath(userId, versionId, "resume");
  assert.equal(resumePath, `${userId}/resume/versions/${versionId}.pdf`);
  assert.equal(isOwnedVersionPath(resumePath, userId, "resume"), true);
  assert.equal(isOwnedVersionPath(resumePath, userId, "cv"), false);
  assert.equal(
    isOwnedVersionPath(
      "650e8400-e29b-41d4-a716-446655440000/versions/"
        + `${versionId}.pdf`,
      userId,
    ),
    false,
  );
  assert.equal(isOwnedVersionPath(`${userId}/current.pdf`, userId), false);
  assert.equal(isOwnedPdfPath(`${userId}/current.pdf`, userId), true);
  assert.equal(isOwnedPdfPath(path, userId), true);
});

test("enforces the separate CV and resume byte limits", () => {
  assert.equal(maximumBytesFor("cv"), 10 * 1024 * 1024);
  assert.equal(maximumBytesFor("resume"), 5 * 1024 * 1024);
});

test("does not trust client-side scan classifications", () => {
  assert.equal(scanStatusForUpload(false), "uncertain");
  assert.equal(scanStatusForUpload(true), "manual_review_requested");
});
