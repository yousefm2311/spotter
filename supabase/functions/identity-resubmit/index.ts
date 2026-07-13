import { handleIdentityRpc } from "../_shared/identity_http.ts";

Deno.serve((request) =>
  handleIdentityRpc(request, "identity_create_resubmission", (body) => ({
    verification_id: body.verificationId,
    idempotency_key: body.idempotencyKey,
  }))
);
