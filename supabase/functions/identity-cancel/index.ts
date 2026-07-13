import { handleIdentityRpc } from "../_shared/identity_http.ts";

Deno.serve((request) =>
  handleIdentityRpc(request, "identity_cancel_draft", (body) => ({
    verification_id: body.verificationId,
  }))
);
