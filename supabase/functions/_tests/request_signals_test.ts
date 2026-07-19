import assert from "node:assert/strict";
import test from "node:test";

import {
  classifySource,
  deviceCategory,
  isKnownBot,
  safeDocumentKind,
  safeTrackingCode,
  safeUsername,
  sha256Hex,
} from "../_shared/request_signals.ts";

test("normalizes valid usernames and rejects malformed values", () => {
  assert.equal(safeUsername(" Ayesha-Rahman "), "ayesha-rahman");
  assert.equal(safeUsername("-ayesha"), null);
  assert.equal(safeUsername("ab"), null);
  assert.equal(safeUsername("ayesha_rahman"), null);
});

test("accepts only the two public document kinds", () => {
  assert.equal(safeDocumentKind(undefined), "cv");
  assert.equal(safeDocumentKind("cv"), "cv");
  assert.equal(safeDocumentKind("resume"), "resume");
  assert.equal(safeDocumentKind("portfolio"), null);
});

test("classifies explicit and referrer sources without inventing one", () => {
  assert.equal(classifySource("linkedin", null), "linkedin");
  assert.equal(
    classifySource(null, "https://web.whatsapp.com/send"),
    "whatsapp",
  );
  assert.equal(
    classifySource(null, "https://jobs.example.org/application"),
    "other_referral",
  );
  assert.equal(classifySource(null, null), "direct");
  assert.equal(classifySource(null, "not a URL"), "direct");
});

test("recognizes preview crawlers and leaves ordinary browsers countable", () => {
  assert.equal(
    isKnownBot(
      new Request("https://cvhere.me/u/demo", {
        headers: { "user-agent": "LinkedInBot/1.0" },
      }),
    ),
    true,
  );
  assert.equal(
    isKnownBot(
      new Request("https://cvhere.me/u/demo", {
        headers: {
          "user-agent": "Mozilla/5.0",
          "sec-purpose": "prefetch",
        },
      }),
    ),
    true,
  );
  assert.equal(
    isKnownBot(
      new Request("https://cvhere.me/u/demo", {
        headers: { "user-agent": "Mozilla/5.0 Chrome/140.0" },
      }),
    ),
    false,
  );
});

test("classifies device categories", () => {
  assert.equal(
    deviceCategory(
      new Request("https://cvhere.me", {
        headers: { "user-agent": "Mozilla/5.0 (iPhone; Mobile)" },
      }),
    ),
    "mobile",
  );
  assert.equal(
    deviceCategory(
      new Request("https://cvhere.me", {
        headers: { "user-agent": "Mozilla/5.0 (iPad; Tablet)" },
      }),
    ),
    "tablet",
  );
  assert.equal(
    deviceCategory(
      new Request("https://cvhere.me", {
        headers: { "user-agent": "Mozilla/5.0 (Windows NT 10.0)" },
      }),
    ),
    "desktop",
  );
});

test("accepts only full random tracking-code shape", () => {
  assert.equal(
    safeTrackingCode("0123456789abcdef01234567"),
    "0123456789abcdef01234567",
  );
  assert.equal(safeTrackingCode("k7p2x"), null);
  assert.equal(safeTrackingCode("0123456789ABCDEF0123456Z"), null);
});

test("hash output is stable and does not expose its input", async () => {
  const first = await sha256Hex("anonymous-browser-id");
  const second = await sha256Hex("anonymous-browser-id");
  assert.equal(first, second);
  assert.match(first, /^[a-f0-9]{64}$/);
  assert.equal(first.includes("anonymous-browser-id"), false);
});
