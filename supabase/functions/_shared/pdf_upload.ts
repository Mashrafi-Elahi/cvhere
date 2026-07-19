export const maximumResumePdfBytes = 5 * 1024 * 1024;
export const maximumCvPdfBytes = 10 * 1024 * 1024;
export const maximumPdfBytes = maximumResumePdfBytes;
export const maximumPdfPages = 10;

export type HostedDocumentKind = "cv" | "resume";

export function maximumBytesFor(kind: HostedDocumentKind): number {
  return kind === "cv" ? maximumCvPdfBytes : maximumResumePdfBytes;
}

const pdfSignature = new Uint8Array([0x25, 0x50, 0x44, 0x46, 0x2d]);
const encryptToken = new TextEncoder().encode("/Encrypt");

export class PdfUploadError extends Error {
  readonly code: string;
  readonly status: number;

  constructor(
    code: string,
    status: number,
  ) {
    super(code);
    this.name = "PdfUploadError";
    this.code = code;
    this.status = status;
  }
}

export interface PdfInspection {
  pageCount: number;
  firstPageWidth: number;
  firstPageHeight: number;
}

export type PdfInspector = (bytes: Uint8Array) => Promise<PdfInspection>;

export function requirePdfContentType(value: string | null): void {
  if (value !== "application/pdf") {
    throw new PdfUploadError("invalid_content_type", 415);
  }
}

export function requirePdfFilename(value: string | null): string {
  const filename = value?.trim() ?? "";
  if (
    filename.length <= 4
    || filename.length > 255
    || !filename.toLowerCase().endsWith(".pdf")
    || /[/\\\u0000-\u001f\u007f]/.test(filename)
  ) {
    throw new PdfUploadError("invalid_pdf_filename", 400);
  }
  return filename;
}

export async function readPdfBody(
  body: ReadableStream<Uint8Array> | null,
  contentLength: string | null,
  maximumBytes = maximumPdfBytes,
): Promise<Uint8Array> {
  if (!Number.isSafeInteger(maximumBytes) || maximumBytes < 1) {
    throw new Error("invalid_maximum_bytes");
  }

  if (contentLength !== null) {
    const declaredBytes = Number(contentLength);
    if (
      !Number.isSafeInteger(declaredBytes)
      || declaredBytes < 0
    ) {
      throw new PdfUploadError("invalid_content_length", 400);
    }
    if (declaredBytes > maximumBytes) {
      throw new PdfUploadError("pdf_too_large", 413);
    }
  }

  if (body === null) {
    throw new PdfUploadError("malformed_pdf", 400);
  }

  const reader = body.getReader();
  const chunks: Uint8Array[] = [];
  let byteLength = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      if (!(value instanceof Uint8Array)) {
        throw new PdfUploadError("malformed_pdf", 400);
      }
      byteLength += value.byteLength;
      if (byteLength > maximumBytes) {
        await reader.cancel("pdf_too_large");
        throw new PdfUploadError("pdf_too_large", 413);
      }
      chunks.push(value);
    }
  } finally {
    reader.releaseLock();
  }

  const bytes = new Uint8Array(byteLength);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return bytes;
}

export function hasExactPdfSignature(bytes: Uint8Array): boolean {
  if (bytes.byteLength < pdfSignature.byteLength) return false;
  return pdfSignature.every((byte, index) => bytes[index] === byte);
}

export function containsEncryptDictionary(bytes: Uint8Array): boolean {
  if (bytes.byteLength < encryptToken.byteLength) return false;
  const lastStart = bytes.byteLength - encryptToken.byteLength;
  for (let start = 0; start <= lastStart; start += 1) {
    let matched = true;
    for (let offset = 0; offset < encryptToken.byteLength; offset += 1) {
      if (bytes[start + offset] !== encryptToken[offset]) {
        matched = false;
        break;
      }
    }
    if (matched) {
      const next = bytes[start + encryptToken.byteLength];
      if (
        next === undefined
        || next === 0x00
        || next === 0x09
        || next === 0x0a
        || next === 0x0c
        || next === 0x0d
        || next === 0x20
        || next === 0x25
        || next === 0x28
        || next === 0x29
        || next === 0x2f
        || next === 0x3c
        || next === 0x3e
        || next === 0x5b
        || next === 0x5d
        || next === 0x7b
        || next === 0x7d
      ) {
        return true;
      }
    }
  }
  return false;
}

export async function validateAndInspectPdf(
  bytes: Uint8Array,
  inspect: PdfInspector,
): Promise<PdfInspection> {
  if (!hasExactPdfSignature(bytes)) {
    throw new PdfUploadError("malformed_pdf", 400);
  }
  if (containsEncryptDictionary(bytes)) {
    throw new PdfUploadError("encrypted_pdf", 400);
  }

  let inspection: PdfInspection;
  try {
    inspection = await inspect(bytes);
  } catch {
    throw new PdfUploadError("malformed_pdf", 400);
  }

  if (
    !Number.isInteger(inspection.pageCount)
    || inspection.pageCount < 1
  ) {
    throw new PdfUploadError("pdf_has_no_pages", 400);
  }
  if (inspection.pageCount > maximumPdfPages) {
    throw new PdfUploadError("pdf_too_many_pages", 400);
  }
  if (
    !Number.isFinite(inspection.firstPageWidth)
    || !Number.isFinite(inspection.firstPageHeight)
    || inspection.firstPageWidth <= 0
    || inspection.firstPageHeight <= 0
  ) {
    throw new PdfUploadError("pdf_first_page_not_renderable", 400);
  }
  return inspection;
}

export function immutablePdfPath(
  userId: string,
  versionId = crypto.randomUUID(),
  documentKind: HostedDocumentKind = "cv",
): string {
  if (
    !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i
      .test(userId)
  ) {
    throw new Error("invalid_user_id");
  }
  if (
    !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i
      .test(versionId)
  ) {
    throw new Error("invalid_version_id");
  }
  return `${userId}/${documentKind}/versions/${versionId.toLowerCase()}.pdf`;
}

export function isOwnedVersionPath(
  path: string,
  userId: string,
  documentKind?: HostedDocumentKind,
): boolean {
  const escapedUserId = userId.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const kindPattern = documentKind ?? "(?:cv|resume)";
  const currentPattern = new RegExp(
    `^${escapedUserId}/${kindPattern}/versions/[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\\.pdf$`,
    "i",
  );
  if (currentPattern.test(path)) return true;
  return documentKind !== "resume" &&
    new RegExp(
      `^${escapedUserId}/versions/[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\\.pdf$`,
      "i",
    ).test(path);
}

export function isOwnedPdfPath(
  path: string,
  userId: string,
  documentKind?: HostedDocumentKind,
): boolean {
  return (documentKind !== "resume" && path === `${userId}/current.pdf`) ||
    isOwnedVersionPath(path, userId, documentKind);
}

export function scanStatusForUpload(manualReview: boolean): string {
  return manualReview ? "manual_review_requested" : "uncertain";
}
