import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.4";
import { createIdentityProviderAdapter } from "./identity_provider.ts";

type RpcBody = Record<string, unknown>;

const jsonHeaders = {
  "content-type": "application/json; charset=utf-8",
};

export function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: jsonHeaders,
  });
}

export async function handleIdentityRpc(
  request: Request,
  rpcName: string,
  mapBody: (body: RpcBody) => RpcBody,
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
  const provider = createIdentityProviderAdapter();
  if (
    provider.availability() !== "configured" &&
    rpcName !== "identity_start_verification"
  ) {
    return json({ error: "provider_unavailable" }, 503);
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
  const { data, error } = await client.rpc(rpcName, mapBody(body.value));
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

async function safeJson(
  request: Request,
): Promise<{ ok: true; value: RpcBody } | { ok: false }> {
  try {
    const value = await request.json();
    if (value && typeof value === "object" && !Array.isArray(value)) {
      return { ok: true, value: value as RpcBody };
    }
    return { ok: false };
  } catch {
    return { ok: false };
  }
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
