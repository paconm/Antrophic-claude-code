// Builds a static, clickable preview of the shop (no server, no database) from the running site.
//   1. start the site:   npm run build && npm start
//   2. run:              NODE_PATH=$(npm root -g) node scripts/make-preview.mjs <output folder>
// The result is one index.html plus the photos. Buying, signing up and the admin are switched off in it.
import { createRequire } from "node:module";
import fs from "node:fs";
import path from "node:path";
const require = createRequire(import.meta.url);
const { chromium } = require("playwright");

const BASE = process.env.PREVIEW_BASE || "http://localhost:3000";
const OUT = path.resolve(process.argv[2] || "preview-out");
const ROOT = path.resolve(path.dirname(new URL(import.meta.url).pathname), "..");

const viewOf = (href) => {
  const u = new URL(href, BASE);
  if (u.origin !== new URL(BASE).origin) return null;
  const p = u.pathname.replace(/\/$/, "") || "/";
  if (p === "/") return "home";
  if (p === "/drop" || p === "/menu") return p.slice(1);
  let m;
  if ((m = p.match(/^\/piece\/([a-z0-9-]+)$/))) return `piece-${m[1]}`;
  if ((m = p.match(/^\/legal\/([a-z0-9-]+)$/))) return `legal-${m[1]}`;
  if ((m = p.match(/^\/checkout\/([a-z0-9-]+)$/))) { const w = u.searchParams.get("with"); return `checkout-${m[1]}${w ? `-with-${w}` : ""}`; }
  return "off";
};

const browser = await chromium.launch();
const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, reducedMotion: "no-preference" });
const page = await ctx.newPage();
const views = {}, pieces = {}, files = new Set(), queue = [["home", "/"]];
let header = "";

while (queue.length) {
  const [name, url] = queue.shift();
  if (views[name] !== undefined) continue;
  views[name] = "";
  const res = await page.goto(BASE + url, { waitUntil: "networkidle" });
  if (!res || res.status() !== 200) { delete views[name]; console.log("skipped", url, res && res.status()); continue; }
  const got = await page.evaluate(() => {
    // The 360 data lives in the props React gave the product stage.
    let piece = null;
    const hero = document.querySelector(".hero");
    if (hero) {
      let f = hero[Object.keys(hero).find((k) => k.startsWith("__reactFiber"))];
      while (f && !(f.memoizedProps && f.memoizedProps.main && f.memoizedProps.rail)) f = f.return;
      if (f) { const { main, rail, nextDoor } = f.memoizedProps; piece = { main, rail, nextDoor }; }
    }
    const links = [...document.querySelectorAll("a[href]")].map((a) => a.getAttribute("href"));
    const keep = [...document.body.children].filter((e) => !e.matches("script, .atmo, header.top, next-route-announcer, template, [hidden]"));
    const head = document.querySelector("header.top");
    return { html: keep.map((e) => e.outerHTML).join("\n"), header: head ? head.outerHTML : "", links, piece, title: document.title };
  });
  const fix = (html) => html
    .replace(/<script[\s\S]*?<\/script>/g, "")
    .replace(/<canvas([^>]*?)\s(?:width|height)="\d+"/g, "<canvas$1").replace(/<canvas([^>]*?)\s(?:width|height)="\d+"/g, "<canvas$1")
    .replace(/\shref="([^"]*)"/g, (all, h) => {
      h = h.replace(/&amp;/g, "&");
      if (h.startsWith("#") || /^(mailto:|tel:)/.test(h)) return all;
      if (/^https?:/.test(h) && !h.startsWith(BASE)) return `${all} target="_blank"`;
      return ` href="#${viewOf(h)}"`;
    })
    .replace(/\s(src|poster)="\/([^"]*)"/g, (all, a, p) => { files.add(p.split("?")[0]); return ` ${a}="${p.split("?")[0]}"`; })
    .replace(/\ssrcset="[^"]*"/g, "");
  views[name] = fix(got.html);
  if (!header && got.header) header = fix(got.header);
  if (got.piece) {
    const rel = (s) => { if (!s) return s; const p = s.replace(/^\//, ""); files.add(p); return p; };
    const item = (r) => ({ ...r, image: rel(r.image), frames: r.frames ? r.frames.map(rel) : null });
    pieces[name.replace(/^piece-/, "")] = { main: item(got.piece.main), rail: got.piece.rail.map(item), nextDoor: got.piece.nextDoor };
  }
  for (const h of got.links) { const v = viewOf(h); if (v && v !== "off" && views[v] === undefined) queue.push([v, new URL(h, BASE).pathname + new URL(h, BASE).search]); }
  console.log("captured", name);
}
await browser.close();

// Files: every picture the pages use, both film sets, the fonts.
fs.rmSync(OUT, { recursive: true, force: true });
const put = (rel, from) => { const to = path.join(OUT, rel); fs.mkdirSync(path.dirname(to), { recursive: true }); fs.copyFileSync(from, to); };
for (const f of files) { const from = path.join(ROOT, "public", f); if (fs.existsSync(from)) put(f, from); else console.log("missing file", f); }
// PREVIEW_FILM=m ships only the phone film set (fewer files); wide screens then show the phone frames cropped.
const sets = process.env.PREVIEW_FILM === "m" ? ["m"] : ["m", "d"];
for (const d of sets) for (const f of fs.readdirSync(path.join(ROOT, "public/film", d))) put(`film/${d}/${f}`, path.join(ROOT, "public/film", d, f));
for (const f of ["InstrumentSerif-Regular.ttf", "Inter-Regular.ttf", "Inter-Medium.ttf"]) put(`fonts/${f}`, path.join(ROOT, "brand/print/fonts", f));

const film = fs.readFileSync(path.join(ROOT, "lib/film.ts"), "utf8");
const scenes = [...film.matchAll(/from: (\d+), to: (\d+), caption: (\[[^\]]*\])/g)].map((m) => ({ from: +m[1], to: +m[2], caption: JSON.parse(m[3]) }));
const frames = +film.match(/FILM_FRAMES = (\d+)/)[1];
const frag = fs.readFileSync(path.join(ROOT, "components/Atmosphere.tsx"), "utf8").match(/const FRAG = `([\s\S]*?)`;/)[1];
const css = fs.readFileSync(path.join(ROOT, "app/globals.css"), "utf8");
const runtime = fs.readFileSync(path.join(ROOT, "scripts/preview-runtime.js"), "utf8");
const safe = (o) => JSON.stringify(o).replace(/</g, "\\u003c");

fs.writeFileSync(path.join(OUT, "index.html"), `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>Rare Hours shop preview</title>
<meta name="claude:search" content="Clickable preview of the Rare Hours web shop: home film, drop page, product pages with 360 view, menu and legal templates. Test pieces only; buying and signup are switched off.">
<style>
@font-face { font-family: "Instrument Serif"; src: url(fonts/InstrumentSerif-Regular.ttf); font-display: swap; }
@font-face { font-family: "Inter"; font-weight: 400; src: url(fonts/Inter-Regular.ttf); font-display: swap; }
@font-face { font-family: "Inter"; font-weight: 500 700; src: url(fonts/Inter-Medium.ttf); font-display: swap; }
:root { --font-serif: "Instrument Serif"; --font-sans: "Inter"; }
${css}
.pv-note { position: fixed; left: 12px; right: 12px; bottom: 14px; z-index: 90; padding: 12px 14px; background: #111; border: 1px solid #e2b276; color: #f3efe8; font: 400 14px/1.4 var(--sans); opacity: 0; pointer-events: none; transition: opacity .25s; }
.pv-note.on { opacity: 1; }
</style>
</head>
<body>
<div class="atmo" aria-hidden="true"><canvas></canvas></div>
${header}
<div id="app"></div>
<div class="pv-note" role="status"></div>
<script id="pv-data" type="application/json">${safe({ views, pieces, scenes, frames, frag, sets })}</script>
<script>
${runtime}
</script>
</body>
</html>
`);
console.log(`\n${Object.keys(views).length} pages, ${files.size} pictures -> ${OUT}`);
