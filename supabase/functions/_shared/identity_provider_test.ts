import {
  createIdentityProviderAdapter,
  verifyWebhookHmac,
} from "./identity_provider.ts";
import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";

Deno.test("production provider is unavailable without approved configuration", () => {
  Deno.env.delete("IDENTITY_PROVIDER_KEY");
  const provider = createIdentityProviderAdapter();
  assertEquals(provider.availability(), "unavailable");
});

Deno.test("webhook signature validates timestamped HMAC", async () => {
  const body = JSON.stringify({ event: "case.updated" });
  const timestamp = "1760000000000";
  const secret = "local-test-secret";
  const signature = await sign(`${timestamp}.${body}`, secret);
  const valid = await verifyWebhookHmac({
    body,
    timestamp,
    secret,
    signature,
    nowMs: Number(timestamp),
  });
  assert(valid);
});

Deno.test("webhook signature rejects stale replay", async () => {
  const body = "{}";
  const timestamp = "1760000000000";
  const secret = "local-test-secret";
  const signature = await sign(`${timestamp}.${body}`, secret);
  const valid = await verifyWebhookHmac({
    body,
    timestamp,
    secret,
    signature,
    nowMs: Number(timestamp) + 10 * 60 * 1000,
  });
  assertEquals(valid, false);
});

async function sign(value: string, secret: string): Promise<string> {
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    encoder.encode(value),
  );
  return [...new Uint8Array(signature)]
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}
