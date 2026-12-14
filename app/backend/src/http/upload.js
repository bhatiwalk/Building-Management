import fs from 'node:fs';
import path from 'node:path';
import { randomUUID } from 'node:crypto';
import { config } from '../config.js';
import { badRequest } from './respond.js';

export const MAX_IMAGE_BYTES = 3 * 1024 * 1024;
const TYPES = {
  'image/png': '.png',
  'image/jpeg': '.jpg',
  'image/webp': '.webp',
};

function extensionFor(buffer, contentType) {
  if (buffer.length >= 8 && buffer[0] === 0x89 && buffer[1] === 0x50) return '.png';
  if (buffer.length >= 3 && buffer[0] === 0xff && buffer[1] === 0xd8) return '.jpg';
  if (buffer.length >= 12 && String(buffer.subarray(8, 12)) === 'WEBP') return '.webp';
  return TYPES[contentType] ?? null;
}

/** Read a raw image body and save it under data/uploads. Returns the public URL path. */
export async function saveImageUpload(req, folder) {
  const chunks = [];
  let size = 0;
  for await (const chunk of req) {
    size += chunk.length;
    if (size > MAX_IMAGE_BYTES) throw badRequest('Image is too large. Keep it under 3 MB');
    chunks.push(chunk);
  }
  const buffer = Buffer.concat(chunks);
  if (!buffer.length) throw badRequest('No image file was sent');
  const ext = extensionFor(buffer, String(req.headers['content-type'] ?? '').split(';')[0].trim());
  if (!ext) throw badRequest('Send a PNG, JPG or WebP image');
  const dir = path.join(config.uploadsDir, folder);
  fs.mkdirSync(dir, { recursive: true });
  const name = `${randomUUID()}${ext}`;
  fs.writeFileSync(path.join(dir, name), buffer);
  return `/uploads/${folder}/${name}`;
}
