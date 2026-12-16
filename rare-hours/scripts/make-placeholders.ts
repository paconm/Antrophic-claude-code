// Makes every placeholder image in the project. Plain frames only: flat tones, a number, a simple shape.
//   npm run placeholders
// 1. public/film/{m,d}/NNN.webp  : the home film (replace with the real shoot, same names).
// 2. placeholder-photos/<piece>/ : fake "phone photos" of three test jackets, deliberately off-centre and
//    unevenly lit, then run through the real 360 pipeline into public/seed/<piece>/.
import sharp from "sharp";
import fs from "node:fs";
import path from "node:path";
import { processSpin } from "../lib/spin/pipeline";
import { SCENES, FILM_FRAMES } from "../lib/film";

const root = process.cwd();
const write = (file: string, buf: Buffer) => { fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, buf); };
const svg = (w: number, h: number, body: string) => Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${body}</svg>`);

async function film() {
  for (const [dir, w, h] of [["m", 720, 1280], ["d", 1600, 900]] as const) {
    for (let f = 1; f <= FILM_FRAMES; f++) {
      const si = SCENES.findIndex((s) => f >= s.from && f <= s.to), s = SCENES[si];
      const t = (f - s.from) / Math.max(1, s.to - s.from);
      const base = 14 + si * 5, tone = Math.round(base + t * 10);
      // A slab that grows through each scene, so scrubbing is visible on a plain frame.
      const sw = Math.round(w * (0.22 + 0.2 * t)), sh = Math.round(h * 0.56);
      const body = `<rect width="${w}" height="${h}" fill="rgb(${tone},${tone},${tone - 1})"/>
        <rect x="${(w - sw) / 2}" y="${(h - sh) / 2}" width="${sw}" height="${sh}" rx="6" fill="rgb(${tone + 22},${tone + 21},${tone + 19})"/>
        <text x="${w / 2}" y="${h / 2 - 8}" text-anchor="middle" font-family="Inter, DejaVu Sans, sans-serif" font-size="${Math.round(w * 0.03 + 8)}" fill="rgb(150,148,142)">Scene ${si + 1}: ${s.name}</text>
        <text x="${w / 2}" y="${h / 2 + 34}" text-anchor="middle" font-family="Inter, DejaVu Sans, sans-serif" font-size="${Math.round(w * 0.018 + 8)}" fill="rgb(110,108,104)">placeholder frame ${f} of ${FILM_FRAMES}</text>`;
      write(path.join(root, "public/film", dir, `${String(f).padStart(3, "0")}.webp`), await sharp(svg(w, h, body)).webp({ quality: 70 }).toBuffer());
    }
  }
}

// A fake photo: a plain wall, a plain garment block whose width follows the angle, the angle printed on it.
async function fakePhoto(colour: string, deg: number, i: number, kind = "jacket") {
  const w = 1200, h = 1600, rad = (deg * Math.PI) / 180;
  const jitter = (k: number) => Math.sin(i * 12.9898 + k * 78.233) * 0.5; // repeatable "hand-held" wobble
  const gh = h * (0.52 + 0.08 * jitter(1)), gw = gh * (kind === "trousers" ? 0.34 : kind === "shoes" ? 0.9 : 0.62) * (0.5 + 0.5 * Math.abs(Math.cos(rad)));
  const cx = w / 2 + w * 0.1 * jitter(2), cy = h / 2 + h * 0.07 * jitter(3);
  const gheight = kind === "shoes" ? gh * 0.4 : gh;
  const exposure = 1 + 0.22 * jitter(4), cast = 1 + 0.07 * jitter(5);
  const wall = [196, 192, 186].map((c, k) => Math.round(clampB(c * exposure * (k === 0 ? cast : k === 2 ? 2 - cast : 1)))).join(",");
  const mark = cx + (gw / 2 - 30) * Math.sin(rad);
  const body = `<rect width="${w}" height="${h}" fill="rgb(${wall})"/>
    <rect x="${cx - gw / 2}" y="${cy - gheight / 2}" width="${gw}" height="${gheight}" rx="${kind === "shoes" ? 60 : 36}" fill="${colour}"/>
    ${Math.cos(rad) > 0.1 ? `<circle cx="${mark}" cy="${cy - gheight * 0.22}" r="14" fill="rgb(215,212,205)"/>` : ""}
    <text x="${cx}" y="${cy + 20}" text-anchor="middle" font-family="Inter, DejaVu Sans, sans-serif" font-size="56" fill="rgb(160,158,152)">${String(deg).padStart(3, "0")}°</text>`;
  return sharp(svg(w, h, body)).modulate({ brightness: exposure }).jpeg({ quality: 86 }).toBuffer();
}
const clampB = (v: number) => Math.max(0, Math.min(255, v));

async function pieces() {
  const jackets = [
    { slug: "test-jacket-01", colour: "rgb(34,34,36)", angles: 24 },
    { slug: "test-jacket-02", colour: "rgb(38,48,74)", angles: 24 },
    { slug: "test-jacket-03", colour: "rgb(84,88,58)", angles: 6 },
  ];
  for (const j of jackets) {
    const photos = [];
    for (let i = 0; i < j.angles; i++) {
      const deg = Math.round((360 / j.angles) * i), name = `${String(i + 1).padStart(2, "0")}.jpg`;
      const data = await fakePhoto(j.colour, deg, i + j.slug.length);
      write(path.join(root, "placeholder-photos", j.slug, name), data);
      photos.push({ name, data });
    }
    const r = await processSpin(photos);
    console.log(j.slug, "->", r.report.message, `(sorted by ${r.report.sortedBy}, cut-out: ${r.report.cutout})`);
    r.frames.forEach((b, i) => write(path.join(root, "public/seed", j.slug, "spin", `${String(i + 1).padStart(2, "0")}.webp`), b));
    if (r.poster) write(path.join(root, "public/seed", j.slug, "spin/poster.webp"), r.poster);
    r.stills.forEach((b, i) => write(path.join(root, "public/seed", j.slug, `still-${String(i + 1).padStart(2, "0")}.webp`), b));
  }
  const singles = [
    ["test-trousers-01", "rgb(120,120,122)", "trousers"], ["test-trousers-02", "rgb(30,30,32)", "trousers"],
    ["test-knit-01", "rgb(226,216,196)", "jacket"], ["test-knit-02", "rgb(28,28,30)", "jacket"], ["test-shoes-01", "rgb(246,244,240)", "shoes"],
  ];
  for (const [slug, colour, kind] of singles) {
    const r = await processSpin([{ name: "01.jpg", data: await fakePhoto(colour, 0, slug.length, kind) }]);
    write(path.join(root, "public/seed", `${slug}.webp`), r.stills[0]);
  }
  for (let i = 1; i <= 3; i++) {
    const body = `<rect width="900" height="900" fill="rgb(${60 + i * 8},${60 + i * 8},${62 + i * 8})"/><circle cx="${300 + i * 90}" cy="${380 + i * 40}" r="${26 + i * 8}" fill="rgb(150,146,138)"/>
      <text x="450" y="820" text-anchor="middle" font-family="Inter, DejaVu Sans, sans-serif" font-size="34" fill="rgb(170,168,162)">placeholder flaw close-up ${i}</text>`;
    write(path.join(root, "public/seed", `flaw-0${i}.webp`), await sharp(svg(900, 900, body)).webp({ quality: 80 }).toBuffer());
  }
}

film().then(pieces).then(() => console.log("done"));
