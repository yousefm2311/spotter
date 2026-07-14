import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { rateLimitRpcArgs } from "./identity_http.ts";

Deno.test("shared identity rate-limit RPC uses executable argument names", () => {
  assertEquals(rateLimitRpcArgs("identity_start_verification"), {
    p_operation: "identity_start_verification",
    max_attempts: 30,
    window_seconds: 60,
  });
});
