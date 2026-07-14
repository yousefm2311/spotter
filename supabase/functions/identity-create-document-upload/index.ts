import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.4";
import { json, sha256Hex } from "../_shared/identity_http.ts";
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
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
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
  const bytes = decodeBase64(body.contentBase64!);
  if (bytes.byteLength !== body.byteSize) {
    return json({ error: "byte_size_mismatch" }, 400);
  }
  const actualHash = await sha256Hex(bytes);
  if (actualHash !== body.sha256Hash!.toLowerCase()) {
    return json({ error: "hash_mismatch" }, 400);
  }
  if (!signatureMatches(bytes, body.mimeType!)) {
    return json({ error: "invalid_mime_type" }, 400);
  }
  const storagePath =
    `${userResult.user.id}/${body.verificationId}/${body.side}-${
      body.sha256Hash!.toLowerCase()
    }.${extensionForMime(body.mimeType!)}`;
  const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false },
  });
  const upload = await serviceClient.storage
    .from("identity-documents")
    .upload(storagePath, bytes, {
      contentType: body.mimeType,
      upsert: false,
    });
  if (upload.error && upload.error.statusCode !== "409") {
    return json({ error: "upload_failed" }, 502);
  }
  const payloadHash = await sha256Hex(JSON.stringify({
    verificationId: body.verificationId,
    side: body.side,
    storagePath,
    mimeType: body.mimeType,
    byteSize: body.byteSize,
    sha256Hash: actualHash,
  }));
  const { data, error } = await client.rpc("identity_server_confirm_document", {
    verification_id: body.verificationId,
    side: body.side,
    storage_path: storagePath,
    mime_type: body.mimeType,
    byte_size: body.byteSize,
    sha256_hash: actualHash,
    idempotency_key: body.idempotencyKey,
    payload_hash: payloadHash,
  });
  if (error) {
    await serviceClient.storage.from("identity-documents").remove([
      storagePath,
    ]);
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
  if (body.contentBase64.length > 9 * 1024 * 1024) {
    return "body_too_large";
  }
  return null;
}

function decodeBase64(value: string): Uint8Array {
  return Uint8Array.from(atob(value), (character) => character.charCodeAt(0));
}

function signatureMatches(bytes: Uint8Array, mimeType: string): boolean {
  if (mimeType === "image/png") {
    return bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e &&
      bytes[3] === 0x47;
  }
  if (mimeType === "image/jpeg") {
    return bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff;
  }
  if (mimeType === "image/webp") {
    return bytes[0] === 0x52 && bytes[1] === 0x49 && bytes[2] === 0x46 &&
      bytes[3] === 0x46 && bytes[8] === 0x57 && bytes[9] === 0x45 &&
      bytes[10] === 0x42 && bytes[11] === 0x50;
  }
  return false;
}

function extensionForMime(mimeType: string): string {
  if (mimeType === "image/png") return "png";
  if (mimeType === "image/webp") return "webp";
  return "jpg";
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
