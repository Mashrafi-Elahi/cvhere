import assert from "node:assert/strict";
import test from "node:test";

(globalThis as typeof globalThis & {
  Deno: { env: { get(name: string): string | undefined } };
}).Deno = {
  env: {
    get: () => undefined,
  },
};

const { corsHeaders, isOriginAllowed } = await import("../_shared/http.ts");

test("allows the production site and valid username subdomains", () => {
  assert.equal(
    isOriginAllowed(
      new Request("https://project.supabase.co/functions/v1/public-cv", {
        headers: { origin: "https://cvhere.me" },
      }),
    ),
    true,
  );
  assert.equal(
    isOriginAllowed(
      new Request("https://project.supabase.co/functions/v1/public-cv", {
        headers: { origin: "https://ayesha-rahman.cvhere.me" },
      }),
    ),
    true,
  );
});

test("rejects malformed, nested, and insecure wildcard origins", () => {
  for (const origin of [
    "http://ayesha-rahman.cvhere.me",
    "https://nested.ayesha-rahman.cvhere.me",
    "https://-invalid.cvhere.me",
    "https://cvhere.me.attacker.example",
  ]) {
    assert.equal(
      isOriginAllowed(
        new Request("https://project.supabase.co/functions/v1/public-cv", {
          headers: { origin },
        }),
      ),
      false,
      origin,
    );
  }
});

test("echoes only an accepted username subdomain in CORS headers", () => {
  const request = new Request(
    "https://project.supabase.co/functions/v1/public-cv",
    {
      headers: { origin: "https://ayesha-rahman.cvhere.me" },
    },
  );
  const headers = new Headers(corsHeaders(request));
  assert.equal(
    headers.get("access-control-allow-origin"),
    "https://ayesha-rahman.cvhere.me",
  );
  assert.equal(headers.get("vary"), "Origin");
});
