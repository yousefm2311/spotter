import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.4";
import { json } from "../_shared/identity_http.ts";
import { createIdentityProviderAdapter } from "../_shared/identity_provider.ts";

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }
  const body = await request.text();
  const provider = createIdentityProviderAdapter();
  if (provider.availability() !== "configured") {
    return json({ error: "provider_unavailable" }, 503);
  }
  const timestamp = request.headers.get("x-spotter-timestamp");
  if (!timestamp || Math.abs(Date.now() - Number(timestamp)) > 5 * 60 * 1000) {
    return json({ error: "stale_timestamp" }, 401);
  }
  const valid = await provider.verifyWebhookSignature({
    body,
    signature: request.headers.get("x-spotter-signature"),
    timestamp,
    secret: Deno.env.get("IDENTITY_WEBHOOK_SECRET"),
  });
  if (!valid) {
    return json({ error: "invalid_signature" }, 401);
  }
  const event = parseEvent(body);
  if (!event) {
    return json({ error: "invalid_event" }, 400);
  }
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    return json({ error: "server_misconfigured" }, 500);
  }
  const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false },
  });
  const eventHash = await hash(body);
  const insert = await serviceClient.from("identity_provider_events").insert({
    provider_key: event.providerKey,
    provider_event_id: event.eventId,
    verification_id: event.verificationId,
    event_hash: eventHash,
    event_timestamp: new Date(Number(timestamp)).toISOString(),
    event_type: event.type,
    redacted_metadata: { type: event.type },
    status: "received",
  });
  if (insert.error) {
    const existing = await serviceClient
      .from("identity_provider_events")
      .select("event_hash")
      .eq("provider_key", event.providerKey)
      .eq("provider_event_id", event.eventId)
      .maybeSingle();
    if (existing.data?.event_hash === eventHash) {
      return json({ accepted: true, duplicate: true });
    }
    return json({ error: "conflicting_duplicate_event" }, 409);
  }
  return json({ accepted: true });
});

function parseEvent(body: string): {
  providerKey: string;
  eventId: string;
  verificationId: string;
  type: string;
} | null {
  try {
    const value = JSON.parse(body);
    if (!value || typeof value !== "object") return null;
    const record = value as Record<string, unknown>;
    if (
      typeof record.eventId !== "string" ||
      typeof record.verificationId !== "string" ||
      typeof record.type !== "string"
    ) {
      return null;
    }
    return {
      providerKey: typeof record.providerKey === "string"
        ? record.providerKey
        : "production",
      eventId: record.eventId,
      verificationId: record.verificationId,
      type: record.type,
    };
  } catch {
    return null;
  }
}

async function hash(value: string): Promise<string> {
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(value),
  );
  return [...new Uint8Array(digest)]
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}
