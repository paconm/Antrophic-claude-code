# Prompt for Claude Code: Rare Hours printed pieces

Paste everything below the line into Claude Code, in this repository.

---

Design the printed pieces for Rare Hours as print-ready PDFs, built from code in `rare-hours/brand/print/`.

## The brand
- Rare Hours is a two-person Dutch shop for checked second-hand designer pieces, sold in short timed drops. Each piece exists once.
- Feeling: quiet luxury. Elegant, a lot of empty space, never loud. If a piece looks like a template, remove things rather than decorate.
- Logo files are final and live in `rare-hours/brand/final/`. Use them as they are: never redraw, stretch, recolour or add effects. Keep clear space around the logo of at least the height of the letter R in the name line.
  - `logo-on-dark.svg`, `logo-on-light.svg`: full logo (RH monogram with the name).
  - `monogram-on-dark.svg`, `monogram-on-light.svg`: RH alone.
  - `logo-gold-foil.svg`: for gold foil on black.
  - `*-one-colour-black.svg`, `*-one-colour-white.svg`: for stamps and one-ink printing.
  - `profile-picture.svg`: round seal.
- Colours: black `#0b0b0a`, cream `#ebe6dc`, off-white `#ece8e0`, gold `#c9a064` (as flat ink) or real gold foil. Nothing else.
- Type: Cinzel for short lines in capitals (wide letter spacing), Instrument Serif for sentences, Inter for small practical text. All three are free to use commercially (OFL). Minimum text size 6.5 pt.
- Language: English.

## What to make
The shipping boxes are plain and stay plain: nothing is printed on the box. The brand moment comes from what is on and inside it.

1. Business card, 85 x 55 mm, two sides. Front: logo only, centred, on black. Back: cream, names, role, email, Instagram and TikTok handle, website, a small QR code to the shop.
2. Thank-you note, A6 (105 x 148 mm), two sides. Front: monogram and one short serif line. Back: three or four warm sentences, room for a handwritten name of the buyer and a signature, and the returns address line.
3. Round seal sticker, 40 mm, to close the tissue paper and to put on the plain box. Black with gold, based on `profile-picture.svg`.
4. Swing tag for each piece, 50 x 90 mm with a 4 mm hole at the top, two sides. Front: logo. Back: blank lines to fill in by hand: piece, size, condition grade, checked by, date, plus a QR code area for the piece page.
5. Authenticity and care card, A7 (74 x 105 mm): "Checked by us" with a short list of what was checked (fill-in lines), and how to care for the piece.
6. Returns slip, A6, one side, plain and clear: order number, reason, and the steps. Leave the legal text as a marked placeholder.

For each piece make two versions: a luxury version (black stock with gold foil, or cream stock with black and gold) and a budget version (one black ink on cream or white, no foil).

## Rules for facts
- Never invent names, addresses, phone numbers, chamber of commerce or VAT numbers, social handles, return periods or prices. Use clearly marked placeholders like `[YOUR EMAIL]` and list every placeholder at the end so we can fill them in.
- No fake reviews, no "since" year, no claims we have not given you.
- Do not use any other brand's name or logo anywhere.
- The QR codes must point to a real address we give you; until then draw a marked placeholder square, not a working code to a made-up address.

## Print requirements
- Build each piece as an HTML/SVG page at true size and export to PDF with Playwright (already installed; do not reinstall it).
- 3 mm bleed on every side, crop marks, and a 4 mm safe margin inside the trim for all text and logos.
- Vector logos and text only; no raster images except QR codes.
- Gold foil areas go on their own separate page or layer in solid 100% black, named "FOIL", lined up exactly with the artwork, because that is how printers ask for foil.
- Colours for the printer: black as rich black for large areas (C60 M40 Y40 K100) and plain K100 for small text. Browsers export RGB, so say this plainly in the hand-off notes and list the CMYK values the printer should use.
- Round stickers: add a cut line on a separate layer named "CUT".

## How to work
1. First show me one overview image with all six pieces (both sides, luxury version) and wait for my yes before making the PDFs.
2. Then export the PDFs to `rare-hours/brand/print/out/`, plus one PNG preview per piece.
3. Check every PDF yourself at 100%: nothing inside the safe margin is cut, no text is under 6.5 pt, the logo is not distorted.
4. Finish with a short hand-off note: the list of files, paper suggestions (for example 400 g uncoated black, 350 g cream), the placeholders still to fill in, and what to tell the printer about foil and colour.
5. Commit to the current branch. Do not open a pull request unless I ask.
