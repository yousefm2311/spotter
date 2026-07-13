import { handleIdentityRpc } from "../_shared/identity_http.ts";

Deno.serve((request) =>
  handleIdentityRpc(request, "identity_start_verification", (body) => ({
    idempotency_key: body.idempotencyKey,
  }))
);
