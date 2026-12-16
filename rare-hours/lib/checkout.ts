import crypto from "node:crypto";
import { q, one } from "./db";
import { SHOP, euro, siteUrl } from "./config";
import { createPayment, getPayment, mollieConfigured, refundPayment, testPaymentsAllowed } from "./mollie";
import { sendEmail } from "./email";
import { getOffers, price } from "./offers";
import type { Order, Product } from "./types";

export type Buyer = { email: string; name: string; address: string; postcode: string; city: string };

const OPEN = `(p.status = 'available' OR (p.status = 'reserved' AND p.reserved_until < now()))
       AND EXISTS (SELECT 1 FROM drops d WHERE d.id = p.drop_id AND d.opens_at <= now() AND d.closes_at > now())`;
export const orderTotal = (o: Pick<Order, "price_cents" | "discount_cents" | "shipping_charge_cents">) => o.price_cents - o.discount_cents + o.shipping_charge_cents;

// THE LOCK. One SQL statement moves each piece from available to reserved, and only if its drop is open
// right now. Postgres lets exactly one buyer win a piece. A bundle needs both pieces: if only one could be
// locked, it is let go again and nothing is sold.
export async function startCheckout(slugs: string[], b: Buyer, code = ""): Promise<{ ok: true; url: string } | { ok: false; error: string }> {
  slugs = [...new Set(slugs)].slice(0, 2);
  const locked = await q<Product>(
    `UPDATE products p SET status='reserved', reserved_until = now() + ($2 || ' minutes')::interval, reserved_order = NULL
     WHERE p.slug = ANY($1::text[]) AND ${OPEN} RETURNING *`, [slugs, String(SHOP.checkoutHoldMinutes)]);
  if (locked.length < slugs.length) {
    if (locked.length) await q("UPDATE products SET status='available', reserved_until=NULL WHERE id = ANY($1::int[]) AND status='reserved' AND reserved_order IS NULL", [locked.map((x) => x.id)]);
    const missing = slugs.find((sl) => !locked.some((x) => x.slug === sl))!;
    const p = await one<Product>("SELECT name, status FROM products WHERE slug=$1", [missing]);
    if (!p) return { ok: false, error: "This piece does not exist." };
    if (p.status === "sold") return { ok: false, error: `${p.name} has been sold.` };
    if (p.status === "reserved") return { ok: false, error: `Someone else is paying for ${p.name} right now. If they do not finish, it comes back within ${SHOP.checkoutHoldMinutes} minutes.` };
    return { ok: false, error: "The doors are closed. This cannot be bought right now." };
  }
  const pieces = slugs.map((sl) => locked.find((x) => x.slug === sl)!), ids = pieces.map((x) => x.id);
  // A hold that timed out leaves a pending order behind; close it.
  await q("UPDATE orders SET status='expired' WHERE (product_id = ANY($1::int[]) OR extra_product_id = ANY($1::int[])) AND status='pending'", [ids]);
  const cost = price(pieces.map((x) => x.price_cents), await getOffers(), code);
  const token = crypto.randomBytes(16).toString("hex");
  const test = !mollieConfigured();
  const order = (await one<Order>(
    `INSERT INTO orders (token, product_id, extra_product_id, email, name, address, postcode, city, price_cents, discount_cents, discount_label, shipping_charge_cents, test)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13) RETURNING *`,
    [token, ids[0], ids[1] ?? null, b.email, b.name, b.address, b.postcode, b.city, cost.subtotal, cost.discount, cost.label, SHOP.shippingChargeCents, test]))!;
  await q("UPDATE products SET reserved_order=$1 WHERE id = ANY($2::int[])", [order.id, ids]);
  const release = () => settle(order.token, "failed");

  if (!mollieConfigured()) {
    if (!testPaymentsAllowed()) { await release(); return { ok: false, error: "Payments are not set up yet." }; }
    return { ok: true, url: `/order/${token}` };
  }
  try {
    const base = siteUrl();
    const pay = await createPayment({
      cents: orderTotal(order), description: `${SHOP.name}: ${pieces.map((x) => x.name).join(" + ")}`,
      redirectUrl: `${base}/order/${token}`, webhookUrl: base.includes("localhost") ? null : `${base}/api/mollie/webhook`, token,
    });
    await q("UPDATE orders SET mollie_id=$1 WHERE id=$2", [pay.id, order.id]);
    return { ok: true, url: pay.checkoutUrl };
  } catch (e) {
    console.error(e);
    await release();
    return { ok: false, error: "The payment could not be started. Nothing was charged. Please try again." };
  }
}

// Applies a final payment result exactly once, whether it arrives by webhook, by the buyer returning, or both.
export async function settle(token: string, result: "paid" | "failed" | "expired"): Promise<void> {
  // A payment can land after its hold was closed; it is still claimed here so that it gets refunded below.
  const from = result === "paid" ? "('pending','expired','failed')" : "('pending')";
  const order = await one<Order>(`UPDATE orders SET status=$2, paid_at = CASE WHEN $2='paid' THEN now() ELSE NULL END WHERE token=$1 AND status IN ${from} RETURNING *`, [token, result]);
  if (!order) return; // already handled
  const want = order.extra_product_id ? 2 : 1;
  if (result !== "paid") {
    await q("UPDATE products SET status='available', reserved_until=NULL, reserved_order=NULL WHERE reserved_order=$1 AND status='reserved'", [order.id]);
    return;
  }
  const sold = await q<Product>("UPDATE products SET status='sold', reserved_until=NULL WHERE reserved_order=$1 AND status='reserved' RETURNING *", [order.id]);
  if (sold.length < want) {
    // Paid after the hold ran out and a piece went to someone else. Undo and give the money straight back.
    if (sold.length) await q("UPDATE products SET status='available', reserved_order=NULL WHERE id = ANY($1::int[])", [sold.map((x) => x.id)]);
    await q("UPDATE orders SET status='refunded' WHERE id=$1", [order.id]);
    let refunded = false;
    if (order.mollie_id) { try { await refundPayment(order.mollie_id, orderTotal(order)); refunded = true; } catch (e) { console.error(e); } }
    await sendEmail(order.email, `${SHOP.name}: your payment is being refunded`,
      `Hi ${order.name},\n\nYour payment arrived after the hold on your order had ended, and a piece was sold to someone else. ` +
      `We are refunding the full amount to you.\n\nSorry about that.\n${SHOP.name}`);
    if (process.env.ORDERS_EMAIL) await sendEmail(process.env.ORDERS_EMAIL, `Late payment on order #${order.id}: ${refunded ? "refunded automatically" : "REFUND BY HAND IN MOLLIE"}`, `Order #${order.id}, ${order.email}.`);
    return;
  }
  const total = euro(orderTotal(order));
  const lines = sold.map((x) => `${x.name}, size ${x.size}: ${euro(x.price_cents)}`).join("\n");
  await sendEmail(order.email, `${SHOP.name}: order #${order.id} confirmed`,
    `Hi ${order.name},\n\nIt's yours:\n${lines}\n${order.discount_cents ? `${order.discount_label}: -${euro(order.discount_cents)}\n` : ""}Shipping: ${euro(order.shipping_charge_cents)}\nTotal paid: ${total}\n\n` +
    `We ship to:\n${order.name}\n${order.address}\n${order.postcode} ${order.city}\n\nYour order: ${siteUrl()}/order/${order.token}\n\n${SHOP.name}` + (order.test ? "\n\n(TEST ORDER. No money moved.)" : ""));
  if (process.env.ORDERS_EMAIL) await sendEmail(process.env.ORDERS_EMAIL, `New order #${order.id}: ${sold.map((x) => x.name).join(" + ")} (${total})${order.test ? " TEST" : ""}`,
    `${lines}\n${total}\n\n${order.name}\n${order.address}\n${order.postcode} ${order.city}\n${order.email}`);
}

// Asks Mollie for the truth about one payment and applies it.
export async function syncPayment(mollieId: string): Promise<void> {
  const p = await getPayment(mollieId);
  const order = await one<Order>("SELECT * FROM orders WHERE mollie_id=$1", [mollieId]);
  if (!order) return;
  if (p.status === "paid") await settle(order.token, "paid");
  else if (p.status === "expired") await settle(order.token, "expired");
  else if (p.status === "failed" || p.status === "canceled") await settle(order.token, "failed");
}
