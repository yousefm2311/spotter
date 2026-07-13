export type ProviderAvailability = "configured" | "unavailable" | "test_only";

export type NormalizedProviderOutcome =
  | "passed"
  | "failed"
  | "inconclusive"
  | "manual_review"
  | "provider_error";

export interface IdentityProviderAdapter {
  availability(): ProviderAvailability;
  startCase(): Promise<{ ok: boolean; providerCaseReference?: string }>;
  requestOcr(): Promise<NormalizedProviderOutcome>;
  startLiveness(): Promise<NormalizedProviderOutcome>;
  requestFaceMatch(): Promise<NormalizedProviderOutcome>;
  verifyWebhookSignature(input: WebhookSignatureInput): Promise<boolean>;
}

export interface WebhookSignatureInput {
  body: string;
  signature: string | null;
  timestamp: string | null;
  secret: string | undefined;
  nowMs?: number;
}

export class UnavailableIdentityProviderAdapter
  implements IdentityProviderAdapter {
  availability(): ProviderAvailability {
    return "unavailable";
  }

  startCase(): Promise<{ ok: boolean }> {
    return Promise.resolve({ ok: false });
  }

  requestOcr(): Promise<NormalizedProviderOutcome> {
    return Promise.resolve("provider_error");
  }

  startLiveness(): Promise<NormalizedProviderOutcome> {
    return Promise.resolve("provider_error");
  }

  requestFaceMatch(): Promise<NormalizedProviderOutcome> {
    return Promise.resolve("provider_error");
  }

  verifyWebhookSignature(
    input: WebhookSignatureInput,
  ): Promise<boolean> {
    return verifyWebhookHmac(input);
  }
}

export function createIdentityProviderAdapter(): IdentityProviderAdapter {
  const providerKey = Deno.env.get("IDENTITY_PROVIDER_KEY")?.trim();
  if (!providerKey) {
    return new UnavailableIdentityProviderAdapter();
  }
  return new UnavailableIdentityProviderAdapter();
}

export async function verifyWebhookHmac(
  input: WebhookSignatureInput,
): Promise<boolean> {
  if (!input.secret || !input.signature || !input.timestamp) {
    return false;
  }
  const timestampMs = Number(input.timestamp);
  if (!Number.isFinite(timestampMs)) {
    return false;
  }
  const now = input.nowMs ?? Date.now();
  if (Math.abs(now - timestampMs) > 5 * 60 * 1000) {
    return false;
  }
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(input.secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    encoder.encode(`${input.timestamp}.${input.body}`),
  );
  return timingSafeEqual(hex(new Uint8Array(signature)), input.signature);
}

export function timingSafeEqual(left: string, right: string): boolean {
  const leftBytes = new TextEncoder().encode(left);
  const rightBytes = new TextEncoder().encode(right);
  if (leftBytes.length !== rightBytes.length) {
    return false;
  }
  let diff = 0;
  for (let index = 0; index < leftBytes.length; index++) {
    diff |= leftBytes[index] ^ rightBytes[index];
  }
  return diff === 0;
}

function hex(bytes: Uint8Array): string {
  return [...bytes].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}
