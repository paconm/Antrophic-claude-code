import { q } from "./db";
import { SHOP, doorTime, siteUrl } from "./config";
import { sendEmail } from "./email";
import { getOffers } from "./offers";

export function parseContact(raw: string): { contact: string; kind: "email" | "phone" } | null {
  const v = raw.trim();
  if (/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(v) && v.length < 200) return { contact: v.toLowerCase(), kind: "email" };
  const digits = v.replace(/[\s().-]/g, "");
  if (/^\+?\d{8,15}$/.test(digits)) return { contact: digits, kind: "phone" };
  return null;
}

// product_id 0 means "the next drop" (the home page form); otherwise one specific upcoming piece.
export async function addHold(raw: string, productId = 0): Promise<boolean> {
  const c = parseContact(raw);
  if (!c) return false;
  const fresh = await q("INSERT INTO holds (contact, kind, product_id) VALUES ($1,$2,$3) ON CONFLICT (contact, product_id) DO NOTHING RETURNING id", [c.contact, c.kind, productId]);
  const o = await getOffers();
  if (fresh.length && c.kind === "email" && o.codePercent > 0)
    await sendEmail(c.contact, `${SHOP.name}: your code ${o.code}`, `Your spot is held.\n\nYour code is ${o.code}: ${o.codePercent}% off one order. Enter it at checkout.\n\n${SHOP.name}`);
  return true;
}

// Emails everyone waiting, once, when a drop is open or opens within the next 24 hours.
// Phone numbers are stored but not messaged yet (needs an SMS provider).
export async function sendDropReminders(): Promise<number> {
  const drop = (await q("SELECT * FROM drops WHERE closes_at > now() AND opens_at < now() + interval '24 hours' ORDER BY opens_at LIMIT 1"))[0];
  if (!drop) return 0;
  const rows = await q<{ id: number; contact: string; product_id: number; name: string | null; slug: string | null; drop_id: number | null }>(
    `UPDATE holds h SET notified_at = now() FROM (
       SELECT h2.id, p.name, p.slug, p.drop_id FROM holds h2 LEFT JOIN products p ON p.id = h2.product_id
       WHERE h2.notified_at IS NULL AND h2.kind = 'email' AND (h2.product_id = 0 OR p.drop_id = $1)
     ) x WHERE h.id = x.id RETURNING h.id, h.contact, h.product_id, x.name, x.slug, x.drop_id`, [drop.id]);
  for (const r of rows) {
    const what = r.slug ? `${r.name} is in this drop: ${siteUrl()}/piece/${r.slug}` : `See the pieces: ${siteUrl()}/drop`;
    await sendEmail(r.contact, `${SHOP.name}: doors open ${doorTime(drop.opens_at)}`,
      `You asked us to hold your spot.\n\nDoors open ${doorTime(drop.opens_at)} and close ${doorTime(drop.closes_at)} (Amsterdam time). Each piece exists once.\n\n${what}\n\n${SHOP.name}`);
  }
  return rows.length;
}
