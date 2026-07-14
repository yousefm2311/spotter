import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  decodeBase64,
  imageDimensions,
  signatureMatches,
} from "./identity_upload_validation.ts";

Deno.test("upload validation rejects invalid Base64", () => {
  assertEquals(decodeBase64("not base64!"), null);
});

Deno.test("upload validation accepts PNG signature and dimensions", () => {
  const bytes = new Uint8Array(33);
  bytes.set([0x89, 0x50, 0x4e, 0x47], 0);
  bytes.set([0x49, 0x48, 0x44, 0x52], 12);
  bytes.set([0, 0, 2, 0], 16);
  bytes.set([0, 0, 1, 44], 20);

  assert(signatureMatches(bytes, "image/png"));
  assertEquals(imageDimensions(bytes, "image/png"), {
    width: 512,
    height: 300,
  });
});

Deno.test("upload validation rejects mismatched MIME signature", () => {
  const bytes = new Uint8Array([0x89, 0x50, 0x4e, 0x47]);

  assertEquals(signatureMatches(bytes, "image/jpeg"), false);
});

Deno.test("upload validation reads JPEG dimensions", () => {
  const bytes = new Uint8Array([
    0xff,
    0xd8,
    0xff,
    0xc0,
    0x00,
    0x11,
    0x08,
    0x01,
    0x2c,
    0x02,
    0x00,
    0x03,
    0xff,
    0xd9,
  ]);

  assert(signatureMatches(bytes, "image/jpeg"));
  assertEquals(imageDimensions(bytes, "image/jpeg"), {
    width: 512,
    height: 300,
  });
});

Deno.test("upload validation rejects corrupt JPEG dimensions", () => {
  const bytes = new Uint8Array([0xff, 0xd8, 0xff, 0x00, 0x00]);

  assertEquals(imageDimensions(bytes, "image/jpeg"), null);
});

Deno.test("upload validation rejects truncated PNG header-only payload", () => {
  const bytes = new Uint8Array(24);
  bytes.set([0x89, 0x50, 0x4e, 0x47], 0);
  bytes.set([0, 0, 2, 0], 16);
  bytes.set([0, 0, 1, 44], 20);

  assert(signatureMatches(bytes, "image/png"));
  assertEquals(imageDimensions(bytes, "image/png"), null);
});
