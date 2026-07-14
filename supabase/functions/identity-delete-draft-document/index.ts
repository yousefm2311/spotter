import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.4";
import { json, sha256Hex } from "../_shared/identity_http.ts";

type DeleteBody = {
  verificationId?: string;
  side?: string;
  idempotencyKey?: string;
};

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }
  const authorization = request.headers.get("authorization");
  if (!authorization) {
    return json({ error: "unauthorized" }, 401);
  }
  const body = await safeBody(request);
  if (!body?.verificationId || !body.idempotencyKey) {
    return json({ error: "invalid_json" }, 400);
  }
  if (body.side !== "front" && body.side !== "back") {
    return json({ error: "invalid_side" }, 400);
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
  const rateLimit = await client.rpc("identity_check_rate_limit", {
    p_operation: "delete_document",
    max_attempts: 20,
    window_seconds: 60,
  });
  if (rateLimit.error) {
    if (rateLimit.error.code === "P0001") {
      return json({ error: "rate_limited", retryAfterSeconds: 60 }, 429);
    }
    return json({ error: "server_misconfigured" }, 500);
  }
  const payloadHash = await sha256Hex(JSON.stringify(body));
  const { data: storagePath, error } = await client.rpc(
    "identity_delete_draft_document",
    {
      verification_id: body.verificationId,
      side: body.side,
      idempotency_key: body.idempotencyKey,
      payload_hash: payloadHash,
    },
  );
  if (error || typeof storagePath !== "string") {
    return json({
      error: error?.code === "P0001" ? "invalid_state" : "not_found",
    }, error?.code === "P0001" ? 409 : 404);
  }
  if (storagePath.length === 0) {
    return json({ deleted: true, idempotent: true });
  }
  const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false },
  });
  const remove = await serviceClient.storage
    .from("identity-documents")
    .remove([storagePath]);
  if (remove.error) {
    await client.rpc("identity_mark_document_cleanup_failed", {
      storage_path: storagePath,
      idempotency_key: body.idempotencyKey,
    });
    return json({ error: "storage_failure" }, 502);
  }
  await serviceClient.rpc("identity_mark_document_cleanup_done", {
    storage_path: storagePath,
  });
  await client.rpc("identity_complete_document_delete", {
    verification_id: body.verificationId,
    side: body.side,
    idempotency_key: body.idempotencyKey,
  });
  return json({ deleted: true });
});

async function safeBody(request: Request): Promise<DeleteBody | null> {
  try {
    const value = await request.json();
    return value && typeof value === "object" && !Array.isArray(value)
      ? value as DeleteBody
      : null;
  } catch {
    return null;
  }
}
