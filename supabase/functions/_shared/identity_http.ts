import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.4";
import { createIdentityProviderAdapter } from "./identity_provider.ts";

type RpcBody = Record<string, unknown>;

const jsonHeaders = {
  "content-type": "application/json; charset=utf-8",
  "x-content-type-options": "nosniff",
  "cache-control": "no-store",
};

const maxJsonBodyBytes = 128 * 1024;

export function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: jsonHeaders,
  });
}

export async function handleIdentityRpc(
  request: Request,
  rpcName: string,
  mapBody: (body: RpcBody) => RpcBody | Promise<RpcBody>,
): Promise<Response> {
  if (request.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }
  const authorization = request.headers.get("authorization");
  if (!authorization) {
    return json({ error: "unauthorized" }, 401);
  }
  const body = await safeJson(request);
  if (!body.ok) {
    return json({ error: "invalid_json" }, 400);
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
  const rateLimit = await client.rpc(
    "identity_check_rate_limit",
    rateLimitRpcArgs(rpcName),
  );
  if (rateLimit.error) {
    if (rateLimit.error.code === "P0001") {
      return json({ error: "rate_limited", retryAfterSeconds: 60 }, 429);
    }
    return json({ error: "server_misconfigured" }, 500);
  }
  const provider = createIdentityProviderAdapter();
  if (
    provider.availability() !== "configured" &&
    rpcName !== "identity_start_verification"
  ) {
    return json({ error: "provider_unavailable" }, 503);
  }
  const { data, error } = await client.rpc(rpcName, await mapBody(body.value));
  if (error) {
    return json({ error: stableError(error.code) }, statusFor(error.code));
  }
  return json({ verification: data, document: data });
}

export function requireString(
  body: RpcBody,
  key: string,
): string | undefined {
  const value = body[key];
  return typeof value === "string" && value.trim().length > 0
    ? value
    : undefined;
}

export function rateLimitRpcArgs(rpcName: string): RpcBody {
  return {
    p_operation: rpcName,
    max_attempts: 30,
    window_seconds: 60,
  };
}

async function safeJson(
  request: Request,
): Promise<{ ok: true; value: RpcBody } | { ok: false }> {
  try {
    const text = await request.text();
    if (new TextEncoder().encode(text).byteLength > maxJsonBodyBytes) {
      return { ok: false };
    }
    const value = JSON.parse(text);
    if (value && typeof value === "object" && !Array.isArray(value)) {
      return { ok: true, value: value as RpcBody };
    }
    return { ok: false };
  } catch {
    return { ok: false };
  }
}

export async function sha256Hex(value: string | Uint8Array): Promise<string> {
  const bytes = typeof value === "string"
    ? new TextEncoder().encode(value)
    : value;
  const digest = await crypto.subtle.digest("SHA-256", bytes.slice());
  return [...new Uint8Array(digest)]
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

function stableError(code: string | undefined): string {
  return switchCode(code, {
    "28000": "unauthorized",
    "42501": "forbidden",
    "P0002": "not_found",
    "P0001": "invalid_transition",
    "22023": "invalid_input",
    defaultValue: "server_failure",
  });
}

function statusFor(code: string | undefined): number {
  return switchCode(code, {
    "28000": 401,
    "42501": 403,
    "P0002": 404,
    "P0001": 409,
    "22023": 400,
    defaultValue: 500,
  });
}

function switchCode<T>(
  code: string | undefined,
  values: Record<string, T> & { defaultValue: T },
): T {
  return code && code in values ? values[code] : values.defaultValue;
}
