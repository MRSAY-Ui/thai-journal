#!/usr/bin/env node
/**
 * Minimal PNG -> ASCII preview. Decodes IHDR + IDAT (zlib, unfilter),
 * downsamples to a grid and prints luminance characters.
 *
 * Usage: node tool/png_ascii.mjs <file.png> [cols] [rows]
 */
import { readFileSync } from 'node:fs';
import { inflateSync } from 'node:zlib';

const file = process.argv[2];
const COLS = Number(process.argv[3] ?? 100);
const ROWS = Number(process.argv[4] ?? 40);
// Optional crop: --crop x,y,w,h (source pixels)
const cropArg = process.argv.find((a) => a.startsWith('--crop='));
let crop = null;
if (cropArg) {
  const [x, y, w, h] = cropArg.split('=')[1].split(',').map(Number);
  crop = { x, y, w, h };
}

const buf = readFileSync(file);
let pos = 8;
const chunks = [];
while (pos < buf.length) {
  const len = buf.readUInt32BE(pos);
  const type = buf.toString('ascii', pos + 4, pos + 8);
  const data = buf.subarray(pos + 8, pos + 8 + len);
  chunks.push({ type, data });
  pos += 12 + len;
}
const ihdr = chunks.find((c) => c.type === 'IHDR').data;
const width = ihdr.readUInt32BE(0);
const height = ihdr.readUInt32BE(4);
const bitDepth = ihdr[8];
const colorType = ihdr[9];
if (bitDepth !== 8) throw new Error(`unsupported bit depth ${bitDepth}`);
const bpp = colorType === 6 ? 4 : colorType === 2 ? 3 : 1;
const raw = inflateSync(Buffer.concat(chunks.filter((c) => c.type === 'IDAT').map((c) => c.data)));
const stride = width * bpp;
const out = Buffer.alloc(height * stride);
let rp = 0;
for (let y = 0; y < height; y++) {
  const filter = raw[rp++];
  const row = out.subarray(y * stride, (y + 1) * stride);
  const prev = y > 0 ? out.subarray((y - 1) * stride, y * stride) : null;
  for (let x = 0; x < stride; x++) {
    const a = x >= bpp ? row[x - bpp] : 0;
    const b = prev ? prev[x] : 0;
    const c = prev && x >= bpp ? prev[x - bpp] : 0;
    let v = raw[rp++];
    if (filter === 1) v = (v + a) & 255;
    else if (filter === 2) v = (v + b) & 255;
    else if (filter === 3) v = (v + ((a + b) >> 1)) & 255;
    else if (filter === 4) {
      const p = a + b - c;
      const pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
      v = (v + (pa <= pb && pa <= pc ? a : pb <= pc ? b : c)) & 255;
    }
    row[x] = v;
  }
}
const cx = crop ? crop.x : 0;
const cy = crop ? crop.y : 0;
const cw = crop ? crop.w : width;
const ch = crop ? crop.h : height;
const chars = ' .:-=+*#%@';
for (let r = 0; r < ROWS; r++) {
  let line = '';
  for (let c = 0; c < COLS; c++) {
    const x = cx + Math.floor(((c + 0.5) / COLS) * cw);
    const y = cy + Math.floor(((r + 0.5) / ROWS) * ch);
    const i = y * stride + x * bpp;
    const lum = colorType === 6
      ? 0.299 * out[i] + 0.587 * out[i + 1] + 0.114 * out[i + 2]
      : out[i];
    line += chars[Math.min(chars.length - 1, Math.floor((lum / 256) * chars.length))];
  }
  console.log(line);
}
