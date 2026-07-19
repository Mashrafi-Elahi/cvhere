const encoder = new TextEncoder();

const botPatterns = [
  /linkedinbot/i,
  /whatsapp/i,
  /facebookexternalhit/i,
  /facebot/i,
  /meta-externalagent/i,
  /twitterbot/i,
  /googlebot/i,
  /bingbot/i,
  /duckduckbot/i,
  /baiduspider/i,
  /yandexbot/i,
  /slurp/i,
  /discordbot/i,
  /telegrambot/i,
  /uptimerobot/i,
  /health.?check/i,
  /monitoring/i,
  /crawler/i,
  /spider/i,
];

const validSources = new Map<string, string>([
  ["linkedin", "linkedin"],
  ["whatsapp", "whatsapp"],
  ["email", "email"],
  ["facebook", "facebook"],
  ["messenger", "messenger"],
  ["x", "x_twitter"],
  ["twitter", "x_twitter"],
  ["x_twitter", "x_twitter"],
  ["cvhere", "cvhere"],
]);

export async function sha256Hex(value: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", encoder.encode(value));
  return [...new Uint8Array(digest)]
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

export function hashSalt(): string {
  const salt = Deno.env.get("CVHERE_HASH_SALT");
  if (!salt || salt.length < 32) {
    throw new Error("hash_salt_not_configured");
  }
  return salt;
}

export function networkHint(request: Request): string {
  const forwarded = request.headers.get("x-forwarded-for")
    ?.split(",")[0]
    ?.trim();
  return request.headers.get("cf-connecting-ip")
    ?? request.headers.get("x-real-ip")
    ?? forwarded
    ?? "unknown-network";
}

export function isKnownBot(request: Request): boolean {
  const userAgent = request.headers.get("user-agent") ?? "";
  const purpose = [
    request.headers.get("purpose"),
    request.headers.get("sec-purpose"),
    request.headers.get("x-purpose"),
  ].filter(Boolean).join(" ");

  return botPatterns.some((pattern) => pattern.test(userAgent))
    || /prefetch|preview|health/i.test(purpose);
}

export function deviceCategory(request: Request): string {
  const userAgent = request.headers.get("user-agent") ?? "";
  if (/ipad|tablet|kindle|silk/i.test(userAgent)) return "tablet";
  if (/mobile|iphone|ipod|android/i.test(userAgent)) return "mobile";
  if (userAgent.trim()) return "desktop";
  return "unknown";
}

export function classifySource(
  explicitSource: unknown,
  referrerValue: unknown,
): string {
  const explicit = typeof explicitSource === "string"
    ? explicitSource.trim().toLowerCase()
    : "";
  const mapped = validSources.get(explicit);
  if (mapped) return mapped;

  const referrer = typeof referrerValue === "string"
    ? referrerValue.trim()
    : "";
  if (!referrer) return "direct";

  try {
    const host = new URL(referrer).hostname.toLowerCase();
    if (host.includes("linkedin.")) return "linkedin";
    if (host.includes("whatsapp.")) return "whatsapp";
    if (host.includes("facebook.")) return "facebook";
    if (host.includes("messenger.")) return "messenger";
    if (host === "t.co" || host.includes("twitter.") || host.includes("x.com")) {
      return "x_twitter";
    }
    if (host === "cvhere.me" || host.endsWith(".cvhere.me")) return "cvhere";
    return "other_referral";
  } catch {
    return "direct";
  }
}

export function trustedCountryCode(request: Request): string | null {
  const headerName = Deno.env.get("CVHERE_TRUST_COUNTRY_HEADER");
  const expectedProxySecret = Deno.env.get("CVHERE_EDGE_PROXY_SECRET");
  if (!headerName || !expectedProxySecret) return null;

  const suppliedProxySecret = request.headers.get("x-cvhere-edge-secret");
  if (suppliedProxySecret !== expectedProxySecret) return null;

  const country = request.headers.get(headerName)?.trim().toUpperCase();
  return country && /^[A-Z]{2}$/.test(country) ? country : null;
}

export function safeUsername(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const normalized = value.trim().toLowerCase();
  return /^[a-z0-9](?:[a-z0-9-]{1,28}[a-z0-9])$/.test(normalized)
    ? normalized
    : null;
}

export function safeTrackingCode(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const normalized = value.trim().toLowerCase();
  return /^[a-f0-9]{24}$/.test(normalized) ? normalized : null;
}
export type PublicDocumentKind = "cv" | "resume";

export function safeDocumentKind(
  value: unknown,
  fallback: PublicDocumentKind = "cv",
): PublicDocumentKind | null {
  if (value === null || value === undefined || value === "") return fallback;
  return value === "cv" || value === "resume" ? value : null;
}
