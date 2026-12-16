// node build.mjs overview   -> out/overview.png (all pieces, luxury version), for approval before any PDF is made
import fs from "node:fs"; import path from "node:path"; import { fileURLToPath } from "node:url"; import { createRequire } from "node:module";
import { pieces, FONT_CSS } from "./pieces.mjs";
const here = path.dirname(fileURLToPath(import.meta.url)), out = path.join(here, "out"); fs.mkdirSync(out, { recursive: true });
const { chromium } = createRequire(import.meta.url)("playwright");
const trimmed = (p) => { const clip = p.round ? `<clipPath id="c-${p.id}"><circle cx="${p.w / 2}" cy="${p.h / 2}" r="${p.w / 2}"/></clipPath>` : `<clipPath id="c-${p.id}"><rect width="${p.w}" height="${p.h}" rx="0.4"/></clipPath>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${p.w * 3.2}" height="${p.h * 3.2}" viewBox="0 0 ${p.w} ${p.h}"><defs>${clip}</defs><g clip-path="url(#c-${p.id})">${p.art}${p.hole ? `<circle cx="${p.hole[0]}" cy="${p.hole[1]}" r="2" fill="#2a2825"/>` : ""}</g></svg>`; };
if (process.argv[2] === "overview") {
  const html = `<!doctype html><meta charset="utf-8"><style>${FONT_CSS}body{margin:0;background:#2a2825;color:#d8d3c9;font:13px Inter;padding:40px;width:1720px}h1{font:400 34px "Instrument Serif";margin:0 0 6px}p{margin:0 0 26px;color:#a7a299}
  .g{display:flex;flex-wrap:wrap;gap:34px 30px;align-items:flex-end}.p svg{display:block;box-shadow:0 10px 30px rgba(0,0,0,.45)}.p span{display:block;margin-top:9px}</style>
  <h1>Rare Hours printed pieces: overview, luxury version</h1><p>Shown at the trimmed size, all to the same scale. Text in [square brackets] is a placeholder for you to fill in. Dashed squares are where the QR codes go.</p>
  <div class="g">${pieces("lux").map((p) => `<div class="p">${trimmed(p)}<span>${p.name} · ${p.w} x ${p.h} mm</span></div>`).join("")}</div>`;
  fs.writeFileSync(path.join(here, "overview.html"), html);
  const b = await chromium.launch(), pg = await b.newPage({ viewport: { width: 1800, height: 1000 }, deviceScaleFactor: 2 });
  await pg.goto("file://" + path.join(here, "overview.html")); await pg.evaluate(() => document.fonts.ready); await pg.waitForTimeout(800);
  await pg.screenshot({ path: path.join(out, "overview.png"), fullPage: true }); await b.close(); console.log("out/overview.png");
}
