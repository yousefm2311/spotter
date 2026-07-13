import { handleIdentityRpc } from "../_shared/identity_http.ts";

Deno.serve((request) =>
  handleIdentityRpc(
    request,
    "identity_provider_unavailable_action",
    (body) => ({
      verification_id: body.verificationId,
      idempotency_key: body.idempotencyKey,
    }),
  )
);
