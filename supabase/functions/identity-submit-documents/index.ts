import { handleIdentityRpc } from "../_shared/identity_http.ts";

Deno.serve((request) =>
  handleIdentityRpc(request, "identity_submit_documents", (body) => ({
    verification_id: body.verificationId,
    idempotency_key: body.idempotencyKey,
  }))
);
