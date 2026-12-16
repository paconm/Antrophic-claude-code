import sharp from "sharp";
import { segment, type Mask, type Raw } from "./segment";
import { SHOP } from "../config";
import type { FrameReport, SpinReport } from "../types";

// The 360 pipeline. Input: photos of one piece from every side. Output: an ordered, cut-out, centred,
// evenly lit WebP sequence plus a poster. No pixels are generated: with too few angles there is no spin.
export const FRAME_W = 1000, FRAME_H = 1250;
const GARMENT_HEIGHT = 0.8;                       // garment fills this share of the frame height, every frame
const BACKDROP = { r: 231, g: 229, b: 225 };      // one neutral studio tone behind every frame
const WORK = 640;                                  // analysis size (longest side)

export type InputPhoto = { name: string; data: Buffer };
export type SpinResult = { report: SpinReport; frames: Buffer[]; poster: Buffer | null; stills: Buffer[] };

type Analysed = {
  name: string; data: Buffer; usable: boolean; reason?: string; mask: Mask; scale: number;
  box: { x0: number; y0: number; x1: number; y1: number }; lum: number; bg: [number, number, number] | null;
  sharp: number; sig: Float32Array;
};

async function analyse(p: InputPhoto): Promise<Analysed> {
  const base = sharp(p.data, { failOn: "none" }).rotate();
  const { data, info } = await base.clone().resize(WORK, WORK, { fit: "inside" }).removeAlpha().raw().toBuffer({ resolveWithObject: true });
  const img: Raw = { w: info.width, h: info.height, rgb: new Uint8Array(data.buffer, data.byteOffset, data.length) };
  const mask = await segment(img);
  const { w, h } = img, n = w * h;
  let x0 = w, y0 = h, x1 = -1, y1 = -1, count = 0, lum = 0, br = 0, bgg = 0, bgb = 0, bn = 0;
  const grey = new Float32Array(n);
  for (let p2 = 0; p2 < n; p2++) {
    const i = p2 * 3, l = 0.2126 * img.rgb[i] + 0.7152 * img.rgb[i + 1] + 0.0722 * img.rgb[i + 2];
    grey[p2] = l;
    if (mask.alpha[p2] >= 128) {
      const x = p2 % w, y = (p2 / w) | 0; count++; lum += l;
      if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
    } else if (mask.alpha[p2] === 0) { br += img.rgb[i]; bgg += img.rgb[i + 1]; bgb += img.rgb[i + 2]; bn++; }
  }
  // Sharpness: variance of a Laplacian over the garment.
  let s1 = 0, s2 = 0, sn = 0;
  for (let y = Math.max(1, y0); y < Math.min(h - 1, y1); y++) for (let x = Math.max(1, x0); x < Math.min(w - 1, x1); x++) {
    const p2 = y * w + x; if (mask.alpha[p2] < 128) continue;
    const v = 4 * grey[p2] - grey[p2 - 1] - grey[p2 + 1] - grey[p2 - w] - grey[p2 + w]; s1 += v; s2 += v * v; sn++;
  }
  const sharpness = sn ? s2 / sn - (s1 / sn) ** 2 : 0;
  const a: Analysed = {
    name: p.name, data: p.data, usable: true, mask, scale: 1, box: { x0, y0, x1, y1 }, lum: count ? lum / count : 0,
    bg: bn > n * 0.05 ? [br / bn, bgg / bn, bgb / bn] : null, sharp: sharpness, sig: new Float32Array(24 * 32),
  };
  const cover = count / n;
  if (cover < 0.04) { a.usable = false; a.reason = "no garment found, or it is too small in the frame"; }
  else if (cover > 0.85) { a.usable = false; a.reason = "garment fills the whole frame; step back so the background shows on every side"; }
  else if (y0 <= 1 && y1 >= h - 2) { a.usable = false; a.reason = "garment is cut off at the top and bottom of the photo"; }
  else if (x0 <= 1 && x1 >= w - 2) { a.usable = false; a.reason = "garment is cut off at both sides of the photo"; }
  if (a.usable) {
    // Signature for similarity: the garment at its true proportions, centred in a 32x32 square, grey on black.
    // Keeping the proportions matters: how wide the piece looks is the main cue for how far it has turned.
    a.sig = new Float32Array(32 * 32);
    const bw = x1 - x0 + 1, bh = y1 - y0 + 1, side = Math.max(bw, bh), ox = x0 - (side - bw) / 2, oy = y0 - (side - bh) / 2;
    for (let y = 0; y < 32; y++) for (let x = 0; x < 32; x++) {
      const sx = Math.floor(ox + (x + 0.5) * side / 32), sy = Math.floor(oy + (y + 0.5) * side / 32);
      if (sx < 0 || sy < 0 || sx >= w || sy >= h) continue;
      const p2 = sy * w + sx;
      a.sig[y * 32 + x] = mask.alpha[p2] >= 128 ? 0.25 + 0.75 * grey[p2] / 255 : 0;
    }
  }
  return a;
}

const dist = (a: Float32Array, b: Float32Array) => { let d = 0; for (let i = 0; i < a.length; i++) d += (a[i] - b[i]) ** 2; return Math.sqrt(d / a.length); };
const median = (v: number[]) => { const s = v.slice().sort((p, q) => p - q); return s.length ? s[s.length >> 1] : 0; };
const clamp = (v: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, v));
const natural = new Intl.Collator("en", { numeric: true, sensitivity: "base" });

// Filename order is trusted when every name carries a number and no two names carry the same last number.
function namesAreOrdered(names: string[]): boolean {
  const nums = names.map((n) => n.replace(/\.[^.]+$/, "").match(/(\d+)(?!.*\d)/)?.[1]);
  if (nums.some((n) => n === undefined)) return false;
  return new Set(nums.map(Number)).size === names.length;
}

// Fallback: walk from the first photo to its most similar unvisited neighbour, like turning the piece by hand.
function visualOrder(items: Analysed[]): Analysed[] {
  const left = items.slice(1), out = [items[0]];
  while (left.length) {
    const last = out[out.length - 1]; let bi = 0, bd = Infinity;
    left.forEach((c, i) => { const d = dist(last.sig, c.sig); if (d < bd) { bd = d; bi = i; } });
    out.push(left.splice(bi, 1)[0]);
  }
  return out;
}

async function render(a: Analysed, gains: [number, number, number], fit: number): Promise<Buffer> {
  // Work from the full-size photo so the frame keeps its real detail.
  const full = await sharp(a.data, { failOn: "none" }).rotate().removeAlpha().resize(2400, 2400, { fit: "inside", withoutEnlargement: true })
    .raw().toBuffer({ resolveWithObject: true });
  const W = full.info.width, H = full.info.height, k = W / a.mask.w;
  const left = clamp(Math.floor(a.box.x0 * k), 0, W - 1), top = clamp(Math.floor(a.box.y0 * k), 0, H - 1);
  const width = clamp(Math.ceil((a.box.x1 - a.box.x0 + 1) * k), 1, W - left), height = clamp(Math.ceil((a.box.y1 - a.box.y0 + 1) * k), 1, H - top);
  const alphaR = await sharp(Buffer.from(a.mask.alpha), { raw: { width: a.mask.w, height: a.mask.h, channels: 1 } })
    .resize(W, H, { fit: "fill", kernel: "cubic" }).blur(Math.max(0.6, k * 0.6)).extract({ left, top, width, height }).raw().toBuffer({ resolveWithObject: true });
  const ach = alphaR.info.channels, alpha = alphaR.data;
  const rgb = await sharp(full.data, { raw: { width: W, height: H, channels: 3 } }).extract({ left, top, width, height }).raw().toBuffer();
  const rgba = Buffer.alloc(width * height * 4);
  for (let p = 0; p < width * height; p++) {
    for (let c = 0; c < 3; c++) rgba[p * 4 + c] = clamp(Math.round(rgb[p * 3 + c] * gains[c]), 0, 255);
    rgba[p * 4 + 3] = alpha[p * ach];
  }
  const targetH = Math.round(FRAME_H * GARMENT_HEIGHT * fit);
  const targetW = Math.max(1, Math.round(width * targetH / height));
  const cut = await sharp(rgba, { raw: { width, height, channels: 4 } }).resize(targetW, targetH, { fit: "fill" }).png().toBuffer();
  return sharp({ create: { width: FRAME_W, height: FRAME_H, channels: 3, background: BACKDROP } })
    .composite([{ input: cut, left: Math.round((FRAME_W - targetW) / 2), top: Math.round((FRAME_H - targetH) / 2) }])
    .webp({ quality: 82 }).toBuffer();
}

export async function processSpin(photos: InputPhoto[]): Promise<SpinResult> {
  const analysed: Analysed[] = [];
  for (const p of photos) {
    try { analysed.push(await analyse(p)); }
    catch { analysed.push({ name: p.name, usable: false, reason: "file could not be read as a photo" } as Analysed); }
  }
  // Blur is judged against the rest of the set, since fabric and light change what "sharp" means.
  const medSharp = median(analysed.filter((a) => a.usable).map((a) => a.sharp));
  for (const a of analysed) if (a.usable && a.sharp < medSharp * 0.3) { a.usable = false; a.reason = "blurry compared with the other photos"; }

  const byName = analysed.slice().sort((a, b) => natural.compare(a.name, b.name));
  const ordered = namesAreOrdered(byName.map((a) => a.name));
  let usable = byName.filter((a) => a.usable);
  if (!ordered && usable.length > 2) usable = visualOrder(usable);

  // Even out exposure (garment brightness) and white balance (background tint) to the middle of the set.
  const lumTarget = median(usable.map((a) => a.lum));
  const tint = (a: Analysed) => { const m = (a.bg![0] + a.bg![1] + a.bg![2]) / 3 || 1; return a.bg!.map((c) => c / m); };
  const withBg = usable.filter((a) => a.bg);
  const tintTarget = [0, 1, 2].map((c) => median(withBg.map((a) => tint(a)[c])) || 1);
  const gainsFor = (a: Analysed): [number, number, number] => {
    const e = clamp(lumTarget / (a.lum || lumTarget || 1), 0.75, 1.33);
    const t = a.bg ? tint(a) : [1, 1, 1];
    return [0, 1, 2].map((c) => e * clamp(tintTarget[c] / (t[c] || 1), 0.85, 1.18)) as [number, number, number];
  };

  const rendered: Buffer[] = [];
  // Every frame gets the same garment height. If the widest angle would not fit the frame at that height,
  // the whole set is scaled down together, so the piece never changes size or shape between frames.
  const widest = Math.max(0, ...usable.map((a) => (a.box.x1 - a.box.x0 + 1) / (a.box.y1 - a.box.y0 + 1)));
  const fit = Math.min(1, (FRAME_W * 0.92) / (widest * FRAME_H * GARMENT_HEIGHT || 1));
  for (const a of usable) rendered.push(await render(a, gainsFor(a), fit));

  const ok = usable.length >= SHOP.minSpinAngles;
  const needed = Math.max(0, SHOP.minSpinAngles - usable.length);
  const methods = new Set(analysed.filter((a) => a.mask).map((a) => a.mask.method));
  const frames: FrameReport[] = byName.map((a) => ({ name: a.name, usable: a.usable, reason: a.reason, order: a.usable ? usable.indexOf(a) + 1 : undefined }));
  const rejected = analysed.length - usable.length;
  const message = ok
    ? `Spin built from ${usable.length} angles${rejected ? `; ${rejected} photo${rejected > 1 ? "s" : ""} left out` : ""}.` +
      (usable.length < SHOP.recommendedSpinAngles ? ` It will look smoother with ${SHOP.recommendedSpinAngles}.` : "")
    : `Only ${usable.length} usable angle${usable.length === 1 ? "" : "s"}. A spin needs ${SHOP.minSpinAngles}, so ${needed} more photo${needed === 1 ? " is" : "s are"} needed. Until then this piece shows a normal gallery.`;
  return {
    report: { ok, usable: usable.length, needed, total: analysed.length, sortedBy: ordered ? "filename" : "visual",
      cutout: methods.size > 1 ? "mixed" : (methods.values().next().value ?? "plain-background"), frames, message },
    frames: ok ? rendered : [], poster: ok ? rendered[0] : null, stills: ok ? [] : rendered,
  };
}
