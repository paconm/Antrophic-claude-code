// Builds the example pieces and the example part of the home film from example-footage/*.mp4.
//   npm run examples        (needs ffmpeg; run after `npm run placeholders`)
// The clips are AI-generated example footage of unbranded jackets (see README). They exist only so the
// owners can judge the look. The live shop must only ever show real photos of real stock.
import sharp from "sharp";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { processSpin } from "../lib/spin/pipeline";
import { SCENES } from "../lib/film";

const root = process.cwd();
const write = (file: string, buf: Buffer) => { fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, buf); };
function frames(clip: string): string[] {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "rh-"));
  execFileSync("ffmpeg", ["-v", "error", "-i", path.join(root, "example-footage", clip), "-start_number", "0", path.join(dir, "%03d.png")]);
  return fs.readdirSync(dir).sort().map((f) => path.join(dir, f));
}

// 24 evenly spaced frames of one turn, treated exactly like 24 uploaded phone photos.
async function spin(clip: string, slug: string, lastFrame: number) {
  const all = frames(clip), photos = [];
  for (let i = 0; i < 24; i++) photos.push({ name: `${String(i + 1).padStart(2, "0")}.jpg`, data: await sharp(all[Math.round((i * lastFrame) / 24)]).jpeg({ quality: 92 }).toBuffer() });
  const r = await processSpin(photos);
  console.log(slug, "->", r.report.message, r.report.frames.filter((f) => !f.usable).map((f) => `${f.name}: ${f.reason}`));
  const out = path.join(root, "public/seed", slug, "spin");
  fs.rmSync(out, { recursive: true, force: true });
  r.frames.forEach((b, i) => write(path.join(out, `${String(i + 1).padStart(2, "0")}.webp`), b));
  if (r.poster) write(path.join(out, "poster.webp"), r.poster);
  return all;
}

// Film scenes 3 to 6 from the overshirt clip: hold on the front, the real turn, then two slow push-ins.
// Scenes 1, 2 and 7 (bag, bag opening, worn) stay plain placeholders until there is footage for them.
async function film(all: string[], lastFrame: number) {
  const W = 768, H = 1344, ease = (t: number) => t * t * (3 - 2 * t), mix = (a: number, b: number, t: number) => a + (b - a) * t;
  const shot = async (src: string, cx: number, cy: number, zoom: number) => {
    const w = Math.round(W / zoom), h = Math.round(H / zoom);
    const left = Math.round(Math.min(W - w, Math.max(0, cx * W - w / 2))), top = Math.round(Math.min(H - h, Math.max(0, cy * H - h / 2)));
    return sharp(src).extract({ left, top, width: w, height: h }).resize(720, 1280, { kernel: "lanczos3" }).sharpen({ sigma: zoom > 1.5 ? 1 : 0.5 }).toBuffer();
  };
  const collar = [0.5, 0.34], pocket = [0.62, 0.45];
  for (let f = 1; f <= 140; f++) {
    const si = SCENES.findIndex((s) => f >= s.from && f <= s.to), s = SCENES[si], t = (f - s.from) / Math.max(1, s.to - s.from);
    let img: Buffer;
    if (si === 2) img = await shot(all[0], 0.5, 0.5, mix(1.1, 1, ease(t)));
    else if (si === 3) img = await shot(all[Math.round(t * lastFrame)], 0.5, 0.5, 1);
    else if (si === 4) img = await shot(all[lastFrame], mix(0.5, collar[0], ease(t)), mix(0.5, collar[1], ease(t)), mix(1, 2.7, ease(t)));
    else if (si === 5) img = await shot(all[lastFrame], mix(collar[0], pocket[0], ease(t)), mix(collar[1], pocket[1], ease(t)), mix(2.7, 3, ease(t)));
    else continue;
    const name = `${String(f).padStart(3, "0")}.webp`;
    write(path.join(root, "public/film/m", name), await sharp(img).webp({ quality: 78 }).toBuffer());
    // Desktop: the same portrait frame, centred over a soft blurred fill of itself.
    const bg = await sharp(img).resize(1600, 900, { fit: "cover" }).blur(40).modulate({ brightness: 0.82 }).toBuffer();
    const fg = await sharp(img).resize({ height: 900 }).toBuffer();
    write(path.join(root, "public/film/d", name), await sharp(bg).composite([{ input: fg, gravity: "centre" }]).webp({ quality: 78 }).toBuffer());
  }
}

(async () => {
  const shirt = await spin("overshirt-navy.mp4", "test-jacket-01", 157);
  await spin("puffer-black.mp4", "test-jacket-02", 120);
  await film(shirt, 157);
  console.log("done");
})();
