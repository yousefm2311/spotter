import { handleIdentityRpc, sha256Hex } from "../_shared/identity_http.ts";

Deno.serve((request) =>
  handleIdentityRpc(request, "identity_record_consent", async (body) => {
    const payload = {
      verification_id: body.verificationId,
      consent_version: body.consentVersion,
      policy_version: body.policyVersion,
      document_processing: body.documentProcessing,
      ocr_processing: body.ocrProcessing,
      biometric_processing: body.biometricProcessing,
      liveness_processing: body.livenessProcessing,
      face_comparison: body.faceComparison,
      manual_review: body.manualReview,
      retention_policy: body.retentionPolicy,
      idempotency_key: body.idempotencyKey,
    };
    return {
      ...payload,
      payload_hash: await sha256Hex(JSON.stringify(payload)),
    };
  })
);
