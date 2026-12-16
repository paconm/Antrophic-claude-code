// Rare Hours printed pieces. Every piece is drawn as SVG in millimetres at its true trimmed size.
// Facts we were not given are marked placeholders in [SQUARE BRACKETS]; never replace them with invented values.
export const INK = "#0b0b0a", CREAM = "#ebe6dc", GOLD = "#c9a064", WHITE = "#ffffff";
const LOGO = { w: 560, h: 340.8 }, MONO = { w: 301.6, h: 246.8 };
const PT = 0.3528; // one point in mm
const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;");

// v: "lux" (black stock with gold, cream stock with black and gold) or "budget" (one black ink on cream)
export function pieces(v = "lux") {
  const lux = v === "lux", dark = lux ? INK : CREAM, onDark = lux ? GOLD : INK, accent = lux ? GOLD : INK;
  const F = "../final/";
  const fullOnDark = lux ? "logo-gold-foil.svg" : "logo-one-colour-black.svg", monoOnDark = lux ? "monogram-on-dark.svg" : "monogram-one-colour-black.svg";
  const img = (file, cx, cy, h, ratio) => `<image href="${F}${file}" x="${cx - (h * ratio.w / ratio.h) / 2}" y="${cy - h / 2}" width="${h * ratio.w / ratio.h}" height="${h}"/>`;
  const caps = (t, x, y, pt, fill, sp = 0.22, anchor = "middle") => `<text x="${x}" y="${y}" font-family="Cinzel" font-size="${pt * PT}" letter-spacing="${pt * PT * sp}" text-anchor="${anchor}" fill="${fill}">${esc(t)}</text>`;
  const serif = (t, x, y, pt, fill, anchor = "start") => `<text x="${x}" y="${y}" font-family="Instrument Serif" font-size="${pt * PT}" text-anchor="${anchor}" fill="${fill}">${esc(t)}</text>`;
  const sans = (t, x, y, pt, fill, anchor = "start") => `<text x="${x}" y="${y}" font-family="Inter" font-size="${pt * PT}" text-anchor="${anchor}" fill="${fill}">${esc(t)}</text>`;
  const rule = (x1, x2, y, c = INK, w = 0.18) => `<line x1="${x1}" y1="${y}" x2="${x2}" y2="${y}" stroke="${c}" stroke-width="${w}"/>`;
  const field = (label, x1, x2, y) => sans(label, x1, y - 1.2, 6.5, INK) + rule(x1, x2, y + 0.6, INK, 0.15);
  const lines = (arr, x, y, pt, lead, fn, fill = INK, anchor) => arr.map((t, i) => fn(t, x, y + i * lead, pt, fill, anchor)).join("");
  const qr = (x, y, s) => `<rect x="${x}" y="${y}" width="${s}" height="${s}" fill="none" stroke="${INK}" stroke-width="0.2" stroke-dasharray="0.8 0.6"/>` + sans("QR", x + s / 2, y + s / 2 + 0.2, 6.5, INK, "middle") + sans("placeholder", x + s / 2, y + s / 2 + 2.9, 6.5, INK, "middle");
  const bg = (w, h, c) => `<rect x="-3" y="-3" width="${w + 6}" height="${h + 6}" fill="${c}"/>`; // runs into the 3 mm bleed

  return [
    { id: "business-card-front", name: "Business card, front", w: 85, h: 55, stock: "dark",
      art: bg(85, 55, dark) + img(fullOnDark, 42.5, 27.5, 38, LOGO) },
    { id: "business-card-back", name: "Business card, back", w: 85, h: 55, stock: "cream",
      art: bg(85, 55, CREAM) + caps("[NAME ONE]  ·  [NAME TWO]", 7, 14, 8.5, INK, 0.2, "start") + sans("[ROLE]", 7, 19, 6.5, INK) + rule(7, 19, 23.5, accent, 0.25)
        + lines(["[YOUR EMAIL]", "Instagram  [INSTAGRAM HANDLE]", "TikTok  [TIKTOK HANDLE]", "[WEBSITE]"], 7, 31, 7, 4.6, sans) + qr(62, 32, 16) },

    { id: "thank-you-front", name: "Thank-you note, front", w: 105, h: 148, stock: "dark",
      art: bg(105, 148, dark) + img(monoOnDark, 52.5, 60, 34, MONO) + serif("Thank you. It is yours now.", 52.5, 100, 17, lux ? "#ece8e0" : INK, "middle") },
    { id: "thank-you-back", name: "Thank-you note, back", w: 105, h: 148, stock: "cream",
      art: bg(105, 148, CREAM) + serif("For", 14, 26, 15, INK) + rule(24, 91, 26.6, INK, 0.15)
        + lines(["Thank you for your order.", "This piece was checked by the two of us before", "we packed it, and it exists only once.", "We hope you wear it for many years.", "If anything is not as we described it, write", "to us at [YOUR EMAIL]."], 14, 46, 12.5, 7.4, serif)
        + rule(14, 60, 112, INK, 0.15) + sans("Signed", 14, 116, 6.5, INK) + rule(14, 26, 126, accent, 0.25) + sans("Returns: [RETURNS ADDRESS]", 14, 133, 6.5, INK) },

    { id: "seal-sticker", name: "Seal sticker, 40 mm", w: 40, h: 40, round: true, stock: "dark",
      art: lux ? `<rect x="-3" y="-3" width="46" height="46" fill="#0a0908"/><image href="${F}profile-picture.svg" x="2" y="2" width="36" height="36"/>`
        : `<rect x="-3" y="-3" width="46" height="46" fill="${WHITE}"/><circle cx="20" cy="20" r="17.6" fill="none" stroke="${INK}" stroke-width="0.25"/>` + img("monogram-one-colour-black.svg", 20.6, 20.4, 15.5, MONO) },

    { id: "swing-tag-front", name: "Swing tag, front", w: 50, h: 90, hole: [25, 9], stock: "dark",
      art: bg(50, 90, dark) + img(monoOnDark, 25.6, 44, 24, MONO) + caps("RARE HOURS", 25.4, 67, 6.5, lux ? "#ece8e0" : INK, 0.55) },
    { id: "swing-tag-back", name: "Swing tag, back", w: 50, h: 90, hole: [25, 9], stock: "cream",
      art: bg(50, 90, CREAM) + ["Piece", "Size", "Condition", "Checked by", "Date"].map((l, i) => field(l, 6, 44, 24 + i * 8.6)).join("") + qr(17.5, 65, 15) },

    { id: "checked-card-front", name: "Checked card, front", w: 74, h: 105, stock: "dark",
      art: bg(74, 105, dark) + img(monoOnDark, 37.6, 44, 26, MONO) + caps("CHECKED BY US", 37.4, 72, 7.5, lux ? "#ece8e0" : INK, 0.5) + rule(31, 43, 78, onDark, 0.25) },
    { id: "checked-card-back", name: "Checked card, back", w: 74, h: 105, stock: "cream",
      art: bg(74, 105, CREAM) + caps("CHECKED", 8, 14, 8, INK, 0.4, "start")
        + ["Labels and tags", "Product code", "Badge and stitching", "Zips and hardware", ""].map((l, i) => `<rect x="8" y="${19.2 + i * 6.6}" width="2.6" height="2.6" fill="none" stroke="${INK}" stroke-width="0.15"/>` + (l ? sans(l, 13, 21.5 + i * 6.6, 7, INK) : rule(13, 66, 21.8 + i * 6.6, INK, 0.15))).join("")
        + field("Checked by", 8, 38, 60) + field("Date", 42, 66, 60) + rule(8, 20, 68, accent, 0.25) + caps("CARE", 8, 76, 8, INK, 0.4, "start")
        + lines(["Follow the care label inside the piece.", "Air it before you wash it.", "Store it on a wide hanger, out of direct sun."], 8, 82.5, 7, 4.6, sans) },

    { id: "returns-slip", name: "Returns slip", w: 105, h: 148, stock: "cream",
      art: bg(105, 148, lux ? CREAM : WHITE) + img("monogram-on-light.svg".replace("on-light", lux ? "on-light" : "one-colour-black"), 86, 17, 13, MONO) + serif("Returns", 12, 21, 24, INK)
        + field("Order number", 12, 58, 38) + field("Name", 12, 93, 49) + sans("Reason for the return", 12, 58.8, 6.5, INK) + [66, 74, 82].map((y) => rule(12, 93, y, INK, 0.15)).join("")
        + caps("STEPS", 12, 95, 8, INK, 0.4, "start")
        + lines(["1.  Write to us at [YOUR EMAIL] with your order number.", "2.  Pack the piece as you received it, with this slip inside.", "3.  Send it to [RETURNS ADDRESS]."], 12, 102, 7.5, 5.6, sans)
        + `<rect x="12" y="120" width="81" height="17" fill="none" stroke="${INK}" stroke-width="0.15" stroke-dasharray="0.8 0.6"/>` + sans("[LEGAL RETURNS TEXT: return period and conditions,", 14.5, 127, 6.5, INK) + sans("to be supplied by the owners]", 14.5, 131, 6.5, INK) },
  ];
}

export const FONT_CSS = ["Cinzel|Cinzel-Regular|400", "Instrument Serif|InstrumentSerif-Regular|400", "Inter|Inter-Regular|400"]
  .map((f) => { const [fam, file, w] = f.split("|"); return `@font-face{font-family:"${fam}";src:url("fonts/${file}.ttf");font-weight:${w};}`; }).join("");
