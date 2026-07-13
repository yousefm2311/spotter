import { handleIdentityRpc } from "../_shared/identity_http.ts";

Deno.serve((request) =>
  handleIdentityRpc(request, "identity_record_consent", (body) => ({
    verification_id: body.verificationId,
    consent_version: body.consentVersion,
    policy_version: body.policyVersion,
    idempotency_key: body.idempotencyKey,
  }))
);
