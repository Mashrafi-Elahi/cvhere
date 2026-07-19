const defaultOrigins = [
  "https://cvhere.me",
  "https://www.cvhere.me",
  "http://localhost:3000",
  "http://localhost:5000",
  "http://localhost:8080",
];

function configuredOrigins(): Set<string> {
  const configured = Deno.env.get("ALLOWED_ORIGINS");
  const values = configured
    ? configured.split(",").map((value) => value.trim()).filter(Boolean)
    : defaultOrigins;
  return new Set(values);
}

function isCvHereUsernameOrigin(origin: string): boolean {
  try {
    const url = new URL(origin);
    if (url.protocol !== "https:" || url.port) return false;
    const suffix = ".cvhere.me";
    if (!url.hostname.endsWith(suffix)) return false;
    const label = url.hostname.slice(0, -suffix.length);
    return /^[a-z0-9](?:[a-z0-9-]{1,28}[a-z0-9])$/.test(label);
  } catch {
    return false;
  }
}

export function isOriginAllowed(request: Request): boolean {
  const origin = request.headers.get("origin");
  return origin === null
    || configuredOrigins().has(origin)
    || isCvHereUsernameOrigin(origin);
}

export function corsHeaders(request: Request): HeadersInit {
  const origin = request.headers.get("origin");
  const allowedOrigins = configuredOrigins();
  const allowedOrigin = origin &&
      (allowedOrigins.has(origin) || isCvHereUsernameOrigin(origin))
    ? origin
    : [...allowedOrigins][0] ?? "https://cvhere.me";

  return {
    "Access-Control-Allow-Origin": allowedOrigin,
    "Access-Control-Allow-Headers":
      "authorization, apikey, content-type, x-client-info, x-supabase-api-version",
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Max-Age": "86400",
    "Vary": "Origin",
  };
}

export function optionsResponse(request: Request): Response {
  return new Response(null, {
    status: 204,
    headers: corsHeaders(request),
  });
}

export function jsonResponse(
  request: Request,
  body: unknown,
  status = 200,
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders(request),
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
      "X-Content-Type-Options": "nosniff",
    },
  });
}

export async function readSmallJson(
  request: Request,
  maximumBytes = 16_384,
): Promise<Record<string, unknown>> {
  const declaredLength = Number(request.headers.get("content-length") ?? "0");
  if (declaredLength > maximumBytes) {
    throw new Error("request_too_large");
  }

  const text = await request.text();
  if (new TextEncoder().encode(text).byteLength > maximumBytes) {
    throw new Error("request_too_large");
  }

  const decoded: unknown = JSON.parse(text);
  if (decoded === null || Array.isArray(decoded) || typeof decoded !== "object") {
    throw new Error("invalid_json_object");
  }
  return decoded as Record<string, unknown>;
}

export function publicError(
  request: Request,
  code: string,
  status: number,
): Response {
  return jsonResponse(request, { error: code }, status);
}
