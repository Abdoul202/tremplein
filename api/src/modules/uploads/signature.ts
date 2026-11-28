import { createHmac, timingSafeEqual } from 'node:crypto';

function signaturePayload(key: string, expires: number, contentType: string): string {
  return `${key}:${expires}:${contentType}`;
}

export function createUploadSignature(
  secret: string,
  key: string,
  expires: number,
  contentType: string,
): string {
  return createHmac('sha256', secret).update(signaturePayload(key, expires, contentType)).digest('hex');
}

export function verifyUploadSignature(
  secret: string,
  key: string,
  expires: number,
  signature: string,
  contentType: string,
): boolean {
  const expected = createUploadSignature(secret, key, expires, contentType);
  const actualBuffer = Buffer.from(signature);
  const expectedBuffer = Buffer.from(expected);

  return actualBuffer.length === expectedBuffer.length && timingSafeEqual(actualBuffer, expectedBuffer);
}
