import path from "node:path";
import fs from "node:fs";

// Finds the garment in a photo. Two methods, chosen per photo:
// 1. Plain background (a wall or backdrop that is nearly one colour at the frame edges): colour distance
//    from that background, flood-filled inwards from the edges. Exact and fast.
// 2. Anything else: U2-Net (small variant, Apache-2.0), a salient-object model that only predicts a mask.
//    It never draws pixels; every output pixel comes from the photo.
export type Mask = { w: number; h: number; alpha: Uint8Array; method: "plain-background" | "model" };
export type Raw = { w: number; h: number; rgb: Uint8Array }; // 3 bytes per pixel

let session: Promise<any | null> | null = null;
function model(): Promise<any | null> {
  if (!session) {
    session = (async () => {
      try {
        const file = path.join(process.cwd(), "models", "u2netp.onnx");
        if (!fs.existsSync(file)) return null;
        const ort = await import("onnxruntime-web");
        ort.env.wasm.numThreads = 1;
        const s = await ort.InferenceSession.create(fs.readFileSync(file));
        return { ort, s };
      } catch (e) {
        console.error("Cut-out model unavailable, using plain-background method only:", e);
        return null;
      }
    })();
  }
  return session;
}

function borderStats(img: Raw) {
  const { w, h, rgb } = img;
  const m = Math.max(2, Math.round(Math.min(w, h) * 0.03));
  const rs: number[] = [], gs: number[] = [], bs: number[] = [];
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    if (x >= m && x < w - m && y >= m && y < h - m) continue;
    const i = (y * w + x) * 3; rs.push(rgb[i]); gs.push(rgb[i + 1]); bs.push(rgb[i + 2]);
  }
  const med = (a: number[]) => { const s = a.slice().sort((p, q) => p - q); return s[s.length >> 1]; };
  const bg = [med(rs), med(gs), med(bs)];
  let v = 0;
  for (let i = 0; i < rs.length; i++) v += (rs[i] - bg[0]) ** 2 + (gs[i] - bg[1]) ** 2 + (bs[i] - bg[2]) ** 2;
  return { bg, spread: Math.sqrt(v / rs.length) };
}

function plainMask(img: Raw, bg: number[], spread: number): Uint8Array {
  const { w, h, rgb } = img, n = w * h;
  const t = Math.max(26, spread * 3);
  const far = new Uint8Array(n);
  for (let p = 0; p < n; p++) {
    const i = p * 3;
    const d = Math.sqrt((rgb[i] - bg[0]) ** 2 + (rgb[i + 1] - bg[1]) ** 2 + (rgb[i + 2] - bg[2]) ** 2);
    far[p] = d > t ? 1 : 0;
  }
  // Flood the background in from the edges; whatever it cannot reach is garment (keeps light details inside it).
  const seen = new Uint8Array(n); const stack: number[] = [];
  const push = (p: number) => { if (!seen[p] && !far[p]) { seen[p] = 1; stack.push(p); } };
  for (let x = 0; x < w; x++) { push(x); push((h - 1) * w + x); }
  for (let y = 0; y < h; y++) { push(y * w); push(y * w + w - 1); }
  while (stack.length) {
    const p = stack.pop()!, x = p % w;
    if (x > 0) push(p - 1); if (x < w - 1) push(p + 1);
    if (p >= w) push(p - w); if (p < n - w) push(p + w);
  }
  const a = new Uint8Array(n);
  for (let p = 0; p < n; p++) a[p] = seen[p] ? 0 : 255;
  return a;
}

async function modelMask(img: Raw, m: { ort: any; s: any }): Promise<Uint8Array> {
  const S = 320, { w, h, rgb } = img;
  const data = new Float32Array(3 * S * S);
  const mean = [0.485, 0.456, 0.406], std = [0.229, 0.224, 0.225];
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) {
    const sx = Math.min(w - 1, Math.floor((x + 0.5) * w / S)), sy = Math.min(h - 1, Math.floor((y + 0.5) * h / S));
    const i = (sy * w + sx) * 3;
    for (let c = 0; c < 3; c++) data[c * S * S + y * S + x] = (rgb[i + c] / 255 - mean[c]) / std[c];
  }
  const out = await m.s.run({ [m.s.inputNames[0]]: new m.ort.Tensor("float32", data, [1, 3, S, S]) });
  const pred = out[m.s.outputNames[0]].data as Float32Array;
  let lo = Infinity, hi = -Infinity;
  for (const v of pred) { if (v < lo) lo = v; if (v > hi) hi = v; }
  const a = new Uint8Array(w * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const v = pred[Math.min(S - 1, Math.floor(y * S / h)) * S + Math.min(S - 1, Math.floor(x * S / w))];
    a[y * w + x] = Math.round(255 * (v - lo) / (hi - lo || 1));
  }
  return a;
}

// Keeps only the largest connected blob so stray specks, hooks and shadows do not shift the centring.
function largestBlob(alpha: Uint8Array, w: number, h: number): void {
  const n = w * h, label = new Int32Array(n); let best = 0, bestSize = 0, cur = 0;
  const stack: number[] = [];
  for (let s = 0; s < n; s++) {
    if (alpha[s] < 128 || label[s]) continue;
    cur++; let size = 0; label[s] = cur; stack.push(s);
    while (stack.length) {
      const p = stack.pop()!, x = p % w; size++;
      for (const q of [x > 0 ? p - 1 : -1, x < w - 1 ? p + 1 : -1, p - w, p + w]) {
        if (q >= 0 && q < n && !label[q] && alpha[q] >= 128) { label[q] = cur; stack.push(q); }
      }
    }
    if (size > bestSize) { bestSize = size; best = cur; }
  }
  for (let p = 0; p < n; p++) if (label[p] !== best) alpha[p] = 0;
}

export async function segment(img: Raw): Promise<Mask> {
  const { bg, spread } = borderStats(img);
  let method: Mask["method"] = "plain-background";
  let alpha: Uint8Array;
  const m = spread < 22 ? null : await model();
  if (m) { alpha = await modelMask(img, m); method = "model"; }
  else alpha = plainMask(img, bg, spread);
  largestBlob(alpha, img.w, img.h);
  return { w: img.w, h: img.h, alpha, method };
}
