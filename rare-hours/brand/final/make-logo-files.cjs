const opentype = require('opentype.js'), fs = require('fs');
const f4 = opentype.parse(fs.readFileSync('c400.ttf').buffer), f7 = opentype.parse(fs.readFileSync('c700.ttf').buffer);
const OUT = '/home/user/Antrophic-claude-code/rare-hours/brand/final/'; fs.mkdirSync(OUT, { recursive: true });
const S = 200, cap = S * 0.7, adv = (f, ch, s) => f.getAdvanceWidth(ch, s), P = (f, ch, x, y, s) => f.getPath(ch, x, y, s).toPathData(2);
const wR = adv(f4, 'R', S), wH = adv(f7, 'H', S);

const ClipperLib = require('clipper-lib'), SC = 100;
function flatten(cmds) { const polys = []; let cur = null, px = 0, py = 0;
  for (const c of cmds) {
    if (c.type === 'M') { cur = [{ X: c.x, Y: c.y }]; polys.push(cur); }
    else if (c.type === 'L') cur.push({ X: c.x, Y: c.y });
    else if (c.type === 'Q') for (let i = 1; i <= 16; i++) { const t = i / 16, u = 1 - t; cur.push({ X: u * u * px + 2 * u * t * c.x1 + t * t * c.x, Y: u * u * py + 2 * u * t * c.y1 + t * t * c.y }); }
    else if (c.type === 'C') for (let i = 1; i <= 16; i++) { const t = i / 16, u = 1 - t; cur.push({ X: u*u*u*px + 3*u*u*t*c.x1 + 3*u*t*t*c.x2 + t*t*t*c.x, Y: u*u*u*py + 3*u*u*t*c.y1 + 3*u*t*t*c.y2 + t*t*t*c.y }); }
    if (c.type !== 'Z') { px = c.x; py = c.y; } }
  return polys.map(p => p.map(q => ({ X: Math.round(q.X * SC), Y: Math.round(q.Y * SC) }))); }
function hideArea(Rcmds, grow, circles, rect) {
  const co = new ClipperLib.ClipperOffset(2, 0.25 * SC); co.AddPaths(flatten(Rcmds), ClipperLib.JoinType.jtRound, ClipperLib.EndType.etClosedPolygon);
  const grown = new ClipperLib.Paths(); co.Execute(grown, grow * SC);
  const extra = circles.map(([cx, cy, r]) => Array.from({ length: 40 }, (_, i) => ({ X: Math.round((cx + r * Math.cos(i * Math.PI / 20)) * SC), Y: Math.round((cy + r * Math.sin(i * Math.PI / 20)) * SC) })));
  const [x, y, w, h] = rect; extra.push([{ X: x * SC, Y: y * SC }, { X: (x + w) * SC, Y: y * SC }, { X: (x + w) * SC, Y: (y + h) * SC }, { X: x * SC, Y: (y + h) * SC }]);
  const cl = new ClipperLib.Clipper(); cl.AddPaths(grown, ClipperLib.PolyType.ptSubject, true); cl.AddPaths(extra, ClipperLib.PolyType.ptClip, true);
  const u = new ClipperLib.Paths(); cl.Execute(ClipperLib.ClipType.ctUnion, u, ClipperLib.PolyFillType.pftNonZero, ClipperLib.PolyFillType.pftNonZero);
  return u.map(p => 'M' + p.map(q => (q.X / SC).toFixed(2) + ' ' + (q.Y / SC).toFixed(2)).join('L') + 'Z').join(''); }
let n = 0; const PATCH = [[135.5, 128, 8]], RECT = [96, 53, 13, 58];
function logo(o) {
  const id = 'rh' + (++n), dx = wR * 0.6, dy = cap * 0.42, mw = dx + wH, mh = cap + dy;
  const pad = o.pad ?? 24, W = o.name ? Math.max(mw + 80, 560) : mw + pad * 2, ox = (W - mw) / 2, top = pad;
  const gold = o.gold || o.flat || `url(#${id}g)`, ink = o.flat || o.ink;
  const R = P(f4, 'R', ox, top + cap, S), H = P(f7, 'H', ox + dx, top + cap + dy, S);
  let Ht = top + mh + pad, extra = '';
  if (o.name) {
    const fs_ = 21, sp = 17, ny = top + mh + 92; let x = 0; const parts = [];
    const word = (t) => { let d = ''; for (const ch of t) { d += P(f4, ch, x, ny, fs_); x += adv(f4, ch, fs_) + sp; } return d; };
    const a = word('RARE'); const xa = x - sp; x = xa + 66; const xb0 = x - sp + 0; const b = word('HOURS'); const total = x - sp;
    const off = W / 2 - total / 2, mid = xa + 33, my = ny - fs_ * 0.35;
    extra = `<g transform="translate(${off.toFixed(2)} 0)"><path d="${a}${b}" fill="${ink}"/><path d="M${mid} ${my - 6}l4.5 6l-4.5 6l-4.5 -6z" fill="${gold}"/><rect x="${-86}" y="${my - .5}" width="56" height="1" fill="${gold}"/><rect x="${total + 30}" y="${my - .5}" width="56" height="1" fill="${gold}"/></g>`;
    Ht = ny + 26;
  }
  const VH = top + mh + 40;
  const defs = `<defs>${(o.flat || o.gold) ? '' : `<linearGradient id="${id}g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${o.g[0]}"/><stop offset=".3" stop-color="${o.g[1]}"/><stop offset=".48" stop-color="${o.g[2]}"/><stop offset=".7" stop-color="${o.g[1]}"/><stop offset="1" stop-color="${o.g[0]}"/></linearGradient>`}
<clipPath id="${id}m"><path clip-rule="evenodd" d="M0 0H${W.toFixed(1)}V${VH.toFixed(1)}H0Z${hideArea(f4.getPath('R', ox, top + cap, S).commands, 6.5, PATCH.map(p => [ox + p[0], top + p[1], p[2]]), [ox + RECT[0], top + RECT[1], RECT[2], RECT[3]])}"/></clipPath></defs>`;
  const body = `${defs}<g clip-path="url(#${id}m)"><path d="${H}" fill="none" stroke="${gold}" stroke-width="${o.sw || 1.5}"/></g><path d="${R}" fill="${ink}"/>${extra}`;
  return { W, H: Ht, body, ox, top };
}
const wrap = (m, bg) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${m.W.toFixed(1)} ${m.H.toFixed(1)}" role="img" aria-label="Rare Hours">${bg || ''}${m.body}</svg>\n`;
const GOLD = ['#9a7741', '#e3c48d', '#fff1d0'], GOLDP = ['#8a6630', '#b98f4e', '#d3ad6c'];
const patch = global.PATCH || null;
const V = {
  'logo-on-dark': { ink: '#ece8e0', g: GOLD, name: true }, 'logo-on-light': { ink: '#141311', g: GOLDP, name: true, sw: 1.8 },
  'logo-gold-foil': { ink: '#d2ad6e', g: GOLD, name: true }, 'logo-one-colour-white': { flat: '#ffffff', name: true }, 'logo-one-colour-black': { flat: '#000000', name: true },
  'monogram-on-dark': { ink: '#ece8e0', g: GOLD }, 'monogram-on-light': { ink: '#141311', g: GOLDP, sw: 1.8 }, 'monogram-one-colour-white': { flat: '#ffffff' }, 'monogram-one-colour-black': { flat: '#000000' },
};
for (const [k, o] of Object.entries(V)) fs.writeFileSync(OUT + k + '.svg', wrap(logo({ ...o, patch: [wR * 0.6 + 8, cap * 0.42 + 6, 9] })));
const X = { 'monogram-foil-plate': { ink: 'none', gold: '#000000' }, 'monogram-print-on-dark': { ink: '#ffffff', gold: 'none' }, 'monogram-print-on-light': { ink: '#141311', gold: 'none' },
  'monogram-small-white': { flat: '#ffffff', sw: 4.2 } };
for (const [k, o] of Object.entries(X)) fs.writeFileSync(OUT + k + '.svg', wrap(logo(o)));
const ring = (c, bg) => { const mm = logo({ ...c, sw: 2.4, pad: 0 }); return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${D} ${D}">${bg ? `<rect width="${D}" height="${D}" fill="#0a0908"/>` : ''}${c.gold !== 'none' ? `<circle cx="256" cy="256" r="236" fill="none" stroke="#000" stroke-width="2.5"/><circle cx="256" cy="256" r="224" fill="none" stroke="#000" stroke-width="1"/>` : ''}<g transform="translate(${tx.toFixed(1)} ${ty.toFixed(1)}) scale(${k})">${mm.body}</g></svg>\n`; };
// profile picture and site icon: monogram in a double gold ring on black
const m = logo({ ink: '#ece8e0', g: GOLD, sw: 2.4, pad: 0, patch: [wR * 0.6 + 8, cap * 0.42 + 6, 9] }), D = 512, k = 0.92, tx = (D - m.W * k) / 2, ty = (D - (m.H) * k) / 2 + 4;
const round = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${D} ${D}" role="img" aria-label="Rare Hours"><rect width="${D}" height="${D}" fill="#0a0908"/><circle cx="256" cy="256" r="236" fill="none" stroke="#b08a4e" stroke-width="2.5"/><circle cx="256" cy="256" r="224" fill="none" stroke="#b08a4e" stroke-width="1" opacity=".6"/><g transform="translate(${tx.toFixed(1)} ${ty.toFixed(1)}) scale(${k})">${m.body}</g></svg>\n`;
fs.writeFileSync(OUT + 'profile-picture.svg', round);
fs.writeFileSync(OUT + 'profile-picture-foil-plate.svg', ring({ ink: 'none', gold: '#000000' }, false));
fs.writeFileSync(OUT + 'profile-picture-print.svg', ring({ ink: '#ffffff', gold: 'none' }, true));
console.log(wR, wH, cap);
