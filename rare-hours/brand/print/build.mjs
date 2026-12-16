// node build.mjs overview   -> out/overview.png (all pieces, luxury version)
// node build.mjs pdf        -> out/lux/*.pdf, out/budget/*.pdf, out/previews/*.png, and a check of every page
// Needs Playwright (NODE_PATH=$(npm root -g) if it is installed globally).
import fs from "node:fs"; import path from "node:path"; import { fileURLToPath } from "node:url"; import { createRequire } from "node:module";
import { pieces, FONT_CSS, GOLD } from "./pieces.mjs";
const here = path.dirname(fileURLToPath(import.meta.url)), out = path.join(here, "out"); fs.mkdirSync(out, { recursive: true });
const { chromium } = createRequire(import.meta.url)("playwright");
const BLEED = 3, SLUG = 6, M = BLEED + SLUG, SAFE = 4;

// Logos are put into the page as real vector shapes (not as linked pictures), so the PDF stays sharp at any size.
let uid = 0;
const inline = (svg) => svg.replace(/<image href="\.\.\/final\/([^"]+)" x="([^"]+)" y="([^"]+)" width="([^"]+)" height="([^"]+)"\/>/g, (_, file, x, y, w, h) => {
  let src = fs.readFileSync(path.join(here, "../final", file), "utf8"), vb = src.match(/viewBox="([^"]+)"/)[1], p = "L" + (++uid) + "_";
  src = src.replace(/^<svg[^>]*>/, "").replace(/<\/svg>\s*$/, "").replace(/id="([^"]+)"/g, `id="${p}$1"`).replace(/url\(#([^)]+)\)/g, `url(#${p}$1)`);
  return `<svg class="logo" x="${x}" y="${y}" width="${w}" height="${h}" viewBox="${vb}" data-ratio="${vb.split(" ")[2] / vb.split(" ")[3]}">${src}</svg>`; });

const trimmed = (p, scale) => { const clip = p.round ? `<circle cx="${p.w / 2}" cy="${p.h / 2}" r="${p.w / 2}"/>` : `<rect width="${p.w}" height="${p.h}" rx="0.4"/>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${p.w * scale}" height="${p.h * scale}" viewBox="0 0 ${p.w} ${p.h}"><defs><clipPath id="c-${p.id}-${++uid}">${clip}</clipPath></defs><g clip-path="url(#c-${p.id}-${uid})">${inline(p.art)}${p.hole ? `<circle cx="${p.hole[0]}" cy="${p.hole[1]}" r="2" fill="#2a2825"/>` : ""}</g></svg>`; };
const shell = (body, extra = "") => `<!doctype html><meta charset="utf-8"><style>${FONT_CSS}${extra}</style>${body}`;

if (process.argv[2] === "overview") {
  const html = shell(`<h1>Rare Hours printed pieces: overview, luxury version</h1><p>Shown at the trimmed size, all to the same scale. Text in [square brackets] is a placeholder for you to fill in. Dashed squares are where the QR codes go.</p>
  <div class="g">${pieces("lux").map((p) => `<div class="p">${trimmed(p, 3.2)}<span>${p.name} · ${p.w} x ${p.h} mm</span></div>`).join("")}</div>`,
  `body{margin:0;background:#2a2825;color:#d8d3c9;font:13px Inter;padding:40px;width:1720px}h1{font:400 34px "Instrument Serif";margin:0 0 6px}p{margin:0 0 26px;color:#a7a299}.g{display:flex;flex-wrap:wrap;gap:34px 30px;align-items:flex-end}.p svg{display:block;box-shadow:0 10px 30px rgba(0,0,0,.45)}.p span{display:block;margin-top:9px}`);
  fs.writeFileSync(path.join(here, "overview.html"), html);
  const b = await chromium.launch(), pg = await b.newPage({ viewport: { width: 1800, height: 1000 }, deviceScaleFactor: 2 });
  await pg.goto("file://" + path.join(here, "overview.html")); await pg.evaluate(() => document.fonts.ready); await pg.waitForTimeout(800);
  await pg.screenshot({ path: path.join(out, "overview.png"), fullPage: true }); await b.close(); console.log("out/overview.png");
}

if (process.argv[2] === "pdf") {
  // One printer's sheet: trim size plus 3 mm bleed, crop marks in the 6 mm slug outside it, a label under it.
  const sheet = (p, layer, inner, label) => { const W = p.w + 2 * M, H = p.h + 2 * M, k = "#000", mk = (x1, y1, x2, y2) => `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="${k}" stroke-width="0.09"/>`;
    const marks = p.round ? "" : [[0, 0], [p.w, 0], [0, p.h], [p.w, p.h]].map(([x, y]) => mk(x, y < 1 ? -M : p.h + M, x, y < 1 ? -BLEED - 1 : p.h + BLEED + 1) + mk(x < 1 ? -M : p.w + M, y, x < 1 ? -BLEED - 1 : p.w + BLEED + 1, y)).join("");
    return `<section style="width:${W}mm;height:${H}mm"><svg xmlns="http://www.w3.org/2000/svg" width="${W}mm" height="${H}mm" viewBox="${-M} ${-M} ${W} ${H}" data-piece="${p.id}" data-layer="${layer}" data-w="${p.w}" data-h="${p.h}" data-round="${p.round ? 1 : 0}">
      <defs><clipPath id="b${++uid}"><rect x="${-BLEED}" y="${-BLEED}" width="${p.w + 2 * BLEED}" height="${p.h + 2 * BLEED}"/></clipPath></defs><g class="art" clip-path="url(#b${uid})">${inner}</g>${marks}
      <text x="${-BLEED}" y="${p.h + M - 1.2}" font-family="Inter" font-size="1.9" fill="#000">${p.name} · ${label}</text><text x="${-BLEED}" y="${-BLEED - 1.4}" font-family="Inter" font-size="1.9" fill="#000">${layer} · trim ${p.w} x ${p.h} mm · bleed 3 mm</text></svg></section>`; };
  const cutLayer = (p) => (p.round ? `<circle cx="${p.w / 2}" cy="${p.h / 2}" r="${p.w / 2}" fill="none" stroke="#ff00ff" stroke-width="0.1"/>` : `<rect width="${p.w}" height="${p.h}" fill="none" stroke="#ff00ff" stroke-width="0.1"/>`) + (p.hole ? `<circle cx="${p.hole[0]}" cy="${p.hole[1]}" r="2" fill="none" stroke="#ff00ff" stroke-width="0.1"/>` : "");
  const b = await chromium.launch(), report = [], files = [];
  for (const v of ["lux", "budget"]) {
    fs.mkdirSync(path.join(out, v), { recursive: true }); fs.mkdirSync(path.join(out, "previews"), { recursive: true });
    const P = pieces(v, "preview"), PR = pieces(v, "print"), FO = pieces(v, "foil"), label = v === "lux" ? "luxury version" : "budget version, one black ink";
    for (const item of [...new Set(P.map((p) => p.item))]) {
      const idx = P.map((p, i) => (p.item === item ? i : -1)).filter((i) => i >= 0), pages = [];
      for (const i of idx) {
        const p = P[i], hasFoil = v === "lux" && /#000000/.test(FO[i].art.replace(/class="bg"[^>]*>/g, "")) || (v === "lux" && /foil-plate|one-colour-black/.test(FO[i].art));
        if (v === "lux") pages.push(sheet(p, "PREVIEW", inline(p.art), label + ", for reference only"));
        pages.push(sheet(p, "PRINT", inline(PR[i].art), label));
        if (hasFoil) pages.push(sheet(p, "FOIL", inline(FO[i].art), label + ", foil area in solid black"));
        if (p.round || p.hole) pages.push(sheet(p, "CUT", cutLayer(p), label + ", cut line"));
      }
      const p0 = P[idx[0]], W = p0.w + 2 * M, H = p0.h + 2 * M, file = path.join(out, v, item + ".pdf");
      const tmp = path.join(here, ".sheet.html"); fs.writeFileSync(tmp, shell(pages.join(""), `@page{size:${W}mm ${H}mm;margin:0}body{margin:0}section{page-break-after:always;overflow:hidden}svg{display:block}`));
      const pg = await b.newPage(); await pg.goto("file://" + tmp);
      await pg.evaluate(() => document.fonts.ready); await pg.waitForTimeout(300);
      // The checks: every text and logo inside the 4 mm safe margin, no text under 6.5 pt, no logo stretched.
      const problems = await pg.evaluate(({ SAFE }) => { const bad = [];
        for (const svg of document.querySelectorAll("section > svg")) { const w = +svg.dataset.w, h = +svg.dataset.h, round = svg.dataset.round === "1", who = svg.dataset.piece + " / " + svg.dataset.layer, m = svg.getScreenCTM().inverse();
          for (const el of svg.querySelectorAll(".art text, .art svg.logo")) { if (el.closest("svg.logo") && el.tagName === "text") continue;
            if (el.tagName === "text" && getComputedStyle(el).fill === "none") continue;
            const r = el.getBoundingClientRect(), a = new DOMPoint(r.left, r.top).matrixTransform(m), z = new DOMPoint(r.right, r.bottom).matrixTransform(m);
            const inside = round ? [a, z, new DOMPoint(a.x, z.y), new DOMPoint(z.x, a.y)].every((q) => Math.hypot(q.x - w / 2, q.y - h / 2) <= w / 2 - SAFE + 0.05) || el.matches("svg.logo") : a.x >= SAFE - 0.05 && a.y >= SAFE - 0.05 && z.x <= w - SAFE + 0.05 && z.y <= h - SAFE + 0.05;
            if (!inside) bad.push(`${who}: ${el.tagName === "text" ? '"' + el.textContent.slice(0, 30) + '"' : "logo"} reaches outside the safe margin (${a.x.toFixed(1)}, ${a.y.toFixed(1)} to ${z.x.toFixed(1)}, ${z.y.toFixed(1)})`);
            if (el.tagName === "text" && parseFloat(el.getAttribute("font-size")) / 0.3528 < 6.49) bad.push(`${who}: text under 6.5 pt`);
            if (el.matches("svg.logo") && Math.abs(+el.getAttribute("width") / +el.getAttribute("height") - +el.dataset.ratio) > 0.002) bad.push(`${who}: logo stretched`); } }
        return bad; }, { SAFE });
      await pg.pdf({ path: file, preferCSSPageSize: true, printBackground: true }); await pg.close();
      report.push(...problems.map((x) => `[${v}] ${x}`)); files.push(`${v}/${item}.pdf  (${pages.length} pages, ${W} x ${H} mm sheet)`);
      const pv = await b.newPage({ deviceScaleFactor: 2 }); fs.writeFileSync(tmp, shell(`<div style="display:inline-flex;gap:26px;padding:26px;background:#2a2825">${idx.map((i) => trimmed(P[i], 5)).join("")}</div>`, "body{margin:0}")); await pv.goto("file://" + tmp);
      await pv.evaluate(() => document.fonts.ready); await pv.waitForTimeout(200); await (await pv.$("div")).screenshot({ path: path.join(out, "previews", `${item}-${v}.png`) }); await pv.close();
    }
  }
  await b.close(); fs.rmSync(path.join(here, ".sheet.html"), { force: true }); console.log(files.join("\n")); console.log(report.length ? "PROBLEMS:\n" + report.join("\n") : "checks: all text and logos inside the safe margin, no text under 6.5 pt, no logo stretched");
}
