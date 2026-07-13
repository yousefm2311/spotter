import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.4";
import { json } from "../_shared/identity_http.ts";
import { createIdentityProviderAdapter } from "../_shared/identity_provider.ts";

type UploadBody = {
  verificationId?: string;
  side?: string;
  mimeType?: string;
  byteSize?: number;
  sha256Hash?: string;
  idempotencyKey?: string;
  contentBase64?: string;
};

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }
  const authorization = request.headers.get("authorization");
  if (!authorization) {
    return json({ error: "unauthorized" }, 401);
  }
  if (createIdentityProviderAdapter().availability() !== "configured") {
    return json({ error: "provider_unavailable" }, 503);
  }
  const body = await safeBody(request);
  if (!body) {
    return json({ error: "invalid_json" }, 400);
  }
  const validationError = validate(body);
  if (validationError) {
    return json({ error: validationError }, 400);
  }
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  if (!supabaseUrl || !anonKey) {
    return json({ error: "server_misconfigured" }, 500);
  }
  const client = createClient(supabaseUrl, anonKey, {
    global: { headers: { authorization } },
    auth: { persistSession: false },
  });
  const { data: userResult, error: userError } = await client.auth.getUser();
  if (userError || !userResult.user) {
    return json({ error: "unauthorized" }, 401);
  }
  const storagePath =
    `${userResult.user.id}/${body.verificationId}/${body.side}-${
      body.sha256Hash!.toLowerCase()
    }.jpg`;
  const upload = await client.storage
    .from("identity-documents")
    .upload(storagePath, decodeBase64(body.contentBase64!), {
      contentType: body.mimeType,
      upsert: false,
    });
  if (upload.error && upload.error.statusCode !== "409") {
    return json({ error: "upload_failed" }, 502);
  }
  const { data, error } = await client.rpc("identity_confirm_document", {
    verification_id: body.verificationId,
    side: body.side,
    mime_type: body.mimeType,
    byte_size: body.byteSize,
    sha256_hash: body.sha256Hash,
    idempotency_key: body.idempotencyKey,
  });
  if (error) {
    return json({ error: stableError(error.code) }, statusFor(error.code));
  }
  return json({ document: data });
});

async function safeBody(request: Request): Promise<UploadBody | null> {
  try {
    const value = await request.json();
    return value && typeof value === "object" && !Array.isArray(value)
      ? value as UploadBody
      : null;
  } catch {
    return null;
  }
}

function validate(body: UploadBody): string | null {
  if (!body.verificationId || !body.idempotencyKey) {
    return "missing_verification";
  }
  if (body.side !== "front" && body.side !== "back") {
    return "invalid_side";
  }
  if (
    !["image/jpeg", "image/png", "image/webp"].includes(body.mimeType ?? "")
  ) {
    return "invalid_mime_type";
  }
  if (typeof body.byteSize !== "number" || body.byteSize <= 0) {
    return "invalid_size";
  }
  if (!/^[a-fA-F0-9]{64}$/.test(body.sha256Hash ?? "")) {
    return "invalid_hash";
  }
  if (!body.contentBase64) {
    return "missing_content";
  }
  return null;
}

function decodeBase64(value: string): Uint8Array {
  return Uint8Array.from(atob(value), (character) => character.charCodeAt(0));
}

function stableError(code: string | undefined): string {
  switch (code) {
    case "28000":
      return "unauthorized";
    case "42501":
      return "forbidden";
    case "P0002":
      return "not_found";
    case "P0001":
      return "invalid_transition";
    case "22023":
      return "invalid_input";
    default:
      return "server_failure";
  }
}

function statusFor(code: string | undefined): number {
  switch (code) {
    case "28000":
      return 401;
    case "42501":
      return 403;
    case "P0002":
      return 404;
    case "P0001":
      return 409;
    case "22023":
      return 400;
    default:
      return 500;
  }
}
