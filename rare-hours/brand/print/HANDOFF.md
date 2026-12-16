# Rare Hours printed pieces: hand-off note

Rebuild everything with `NODE_PATH=$(npm root -g) node build.mjs pdf` (designs are in `pieces.mjs`).

## Files
`out/lux/` is the luxury version, `out/budget/` is one black ink. One PDF per piece; each page is one layer and is labelled in the margin.

| Piece | Trim size | Luxury pages | Budget pages |
| --- | --- | --- | --- |
| business-card.pdf | 85 x 55 mm | 6: front preview, print, foil; back preview, print, foil | 2 |
| thank-you-note.pdf | 105 x 148 mm (A6) | 6 | 2 |
| seal-sticker.pdf | 40 mm round | 4: preview, print, foil, cut | 2: print, cut |
| swing-tag.pdf | 50 x 90 mm, 4 mm hole | 7: front preview, print, foil, cut; back preview, print, cut | 4 |
| checked-card.pdf | 74 x 105 mm (A7) | 6 | 2 |
| returns-slip.pdf | 105 x 148 mm (A6) | 3: preview, print, foil | 1 |

`out/previews/` has one picture per piece and version. `out/overview.png` shows all of them together.

## What the layers mean
- PREVIEW: how it should look when finished. For reference only; do not print this page.
- PRINT: the ink. Nothing gold is on it.
- FOIL: everything that is gold, drawn in solid black, in exactly the same position as on the PRINT page.
- CUT: the cut line and the hole, in magenta, for the sticker and the swing tag.

Every sheet has 3 mm bleed, crop marks, and all text and logos at least 4 mm inside the trim.

## Checked
- All text and logos are inside the 4 mm safe margin; no text is under 6.5 pt; no logo is stretched (checked automatically on every page at build time, and by eye on rendered pages).
- The PDFs contain no pictures at all: everything is vector, and the three fonts are embedded.
- One known exception: on the seal sticker the two thin rings sit about 3.4 mm from the cut edge, inside the safe margin on purpose. Ask the printer whether their cutting tolerance allows it; if not, the rings can be made smaller.

## Tell the printer
- Colour: these PDFs are RGB, because they are exported from a browser. Ask the printer to convert, with these values:
  - large black areas: rich black C60 M40 Y40 K100
  - small black text and thin lines: K100 only
  - cream (only if printed as a colour instead of using cream paper): about C7 M7 Y12 K0
  - gold, if printed as flat ink instead of foil: about C20 M35 Y65 K5, or a metallic spot ink such as Pantone 871 C
- Luxury version, black sides: the black is printed as a full flood, and the off-white R and the white text are left unprinted so the paper shows through. This needs white or off-white board. If you would rather use real black board, the R and the white text need white ink or a second foil; ask for a quote for both.
- Foil: matt or satin gold foil, from the FOIL pages. The lines of the H are thin (about 0.1 to 0.15 mm on the smallest pieces). Ask the printer for their minimum foil line width; if it is thicker, tell us and the H line can be made heavier for print.
- Paper suggestions: 400 g uncoated board for the cards and tags (white or off-white for the flooded black, cream for the backs if printed separately and glued, or one cream board printed both sides); 350 g cream for the thank-you note; 120 to 160 g for the returns slip; matt black vinyl or paper for the sticker.

## Placeholders still to fill in
Nothing below was invented. Each must be replaced in `pieces.mjs` before printing:
- `[NAME ONE]`, `[NAME TWO]`, `[ROLE]` (business card)
- `[YOUR EMAIL]` (business card, thank-you note, returns slip)
- `[INSTAGRAM HANDLE]`, `[TIKTOK HANDLE]`, `[WEBSITE]` (business card)
- `[RETURNS ADDRESS]` (thank-you note, returns slip)
- `[LEGAL RETURNS TEXT]`: return period and conditions (returns slip)
- QR code on the business card: needs the shop's real address
- QR code on the swing tag: needs a real piece address, or leave the square for a sticker

## Wording to approve
The thank-you sentences, "Thank you. It is yours now.", the list of checks and the three care lines were written for you and can be changed.
