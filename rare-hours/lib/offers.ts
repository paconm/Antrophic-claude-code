import { q } from "./db";

// REAL OFFERS ONLY. Both numbers are set by the owners in the admin and are applied at checkout exactly as shown.
// 0 switches an offer off, and then nothing about it appears in the shop.
// - Bundle deal: buy two pieces in one checkout, get this percentage off both.
// - First-drop code: people who leave their email or phone get this code for this percentage off one order.
// The two never stack: the buyer gets whichever saves more.
export type Offers = { bundlePercent: number; codePercent: number; code: string };

export async function getOffers(): Promise<Offers> {
  const rows = await q<{ key: string; value: string }>("SELECT key, value FROM settings WHERE key IN ('bundle_percent','code_percent','code')");
  const v = (k: string) => rows.find((r) => r.key === k)?.value ?? "";
  const pct = (k: string) => Math.max(0, Math.min(50, Math.round(Number(v(k)) || 0)));
  const code = v("code").trim().toUpperCase();
  return { bundlePercent: pct("bundle_percent"), codePercent: code ? pct("code_percent") : 0, code };
}

export async function saveOffers(o: Offers): Promise<void> {
  for (const [k, val] of [["bundle_percent", String(o.bundlePercent)], ["code_percent", String(o.codePercent)], ["code", o.code]])
    await q("INSERT INTO settings (key, value) VALUES ($1,$2) ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value", [k, val]);
}

// What a basket costs. piecesCents: one price, or two for a bundle. Returns the single best discount.
export function price(piecesCents: number[], offers: Offers, enteredCode: string) {
  const subtotal = piecesCents.reduce((a, b) => a + b, 0);
  const bundle = piecesCents.length >= 2 ? Math.round((subtotal * offers.bundlePercent) / 100) : 0;
  const codeOk = !!offers.code && offers.codePercent > 0 && enteredCode.trim().toUpperCase() === offers.code;
  const code = codeOk ? Math.round((subtotal * offers.codePercent) / 100) : 0;
  const discount = Math.max(bundle, code);
  const label = discount === 0 ? "" : bundle >= code ? `Bundle deal, ${offers.bundlePercent}% off both` : `Code ${offers.code}, ${offers.codePercent}% off`;
  return { subtotal, discount, label, codeOk, codeRejected: !!enteredCode.trim() && !codeOk };
}
