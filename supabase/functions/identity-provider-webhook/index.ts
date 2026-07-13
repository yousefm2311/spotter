import { json } from "../_shared/identity_http.ts";
import { createIdentityProviderAdapter } from "../_shared/identity_provider.ts";

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }
  const body = await request.text();
  const provider = createIdentityProviderAdapter();
  const valid = await provider.verifyWebhookSignature({
    body,
    signature: request.headers.get("x-spotter-signature"),
    timestamp: request.headers.get("x-spotter-timestamp"),
    secret: Deno.env.get("IDENTITY_WEBHOOK_SECRET"),
  });
  if (!valid) {
    return json({ error: "invalid_signature" }, 401);
  }
  return json({ accepted: true });
});
