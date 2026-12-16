import crypto from "node:crypto";
import { q, one } from "./db";
import { SHOP, euro, siteUrl } from "./config";
import { createPayment, getPayment, mollieConfigured, refundPayment, testPaymentsAllowed } from "./mollie";
import { sendEmail } from "./email";
import type { Order, Product } from "./types";

export type Buyer = { email: string; name: string; address: string; postcode: string; city: string };

// THE LOCK. One SQL statement moves the piece from available to reserved, and only if its drop is open
// right now. Postgres lets exactly one buyer win; everyone else gets zero rows back.
export async function startCheckout(slug: string, b: Buyer): Promise<{ ok: true; url: string } | { ok: false; error: string }> {
  const product = await one<Product>(
    `UPDATE products p SET status='reserved', reserved_until = now() + ($2 || ' minutes')::interval
     WHERE p.slug = $1
       AND (p.status = 'available' OR (p.status = 'reserved' AND p.reserved_until < now()))
       AND EXISTS (SELECT 1 FROM drops d WHERE d.id = p.drop_id AND d.opens_at <= now() AND d.closes_at > now())
     RETURNING *`, [slug, String(SHOP.checkoutHoldMinutes)]);
  if (!product) {
    const p = await one<Product>("SELECT status FROM products WHERE slug=$1", [slug]);
    if (!p) return { ok: false, error: "This piece does not exist." };
    if (p.status === "sold") return { ok: false, error: "This piece has been sold." };
    if (p.status === "reserved") return { ok: false, error: "Someone else is paying for this piece right now. If they do not finish, it comes back within 20 minutes." };
    return { ok: false, error: "The doors are closed. This piece cannot be bought right now." };
  }
  // A reservation that timed out leaves a pending order behind; close it.
  await q("UPDATE orders SET status='expired' WHERE product_id=$1 AND status='pending'", [product.id]);
  const token = crypto.randomBytes(16).toString("hex");
  const test = !mollieConfigured();
  const order = (await one<Order>(
    `INSERT INTO orders (token, product_id, email, name, address, postcode, city, price_cents, shipping_charge_cents, test)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) RETURNING *`,
    [token, product.id, b.email, b.name, b.address, b.postcode, b.city, product.price_cents, SHOP.shippingChargeCents, test]))!;
  await q("UPDATE products SET reserved_order=$1 WHERE id=$2", [order.id, product.id]);
  const release = () => settle(order.token, "failed");

  if (!mollieConfigured()) {
    if (!testPaymentsAllowed()) { await release(); return { ok: false, error: "Payments are not set up yet." }; }
    return { ok: true, url: `/order/${token}` };
  }
  try {
    const base = siteUrl();
    const pay = await createPayment({
      cents: order.price_cents + order.shipping_charge_cents, description: `${SHOP.name}: ${product.name}`,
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
  const order = await one<Order>("UPDATE orders SET status=$2, paid_at = CASE WHEN $2='paid' THEN now() ELSE NULL END WHERE token=$1 AND status='pending' RETURNING *", [token, result]);
  if (!order) return; // already handled
  if (result !== "paid") {
    await q("UPDATE products SET status='available', reserved_until=NULL, reserved_order=NULL WHERE id=$1 AND reserved_order=$2 AND status='reserved'", [order.product_id, order.id]);
    return;
  }
  const product = await one<Product>("UPDATE products SET status='sold', reserved_until=NULL WHERE id=$1 AND reserved_order=$2 AND status='reserved' RETURNING *", [order.product_id, order.id]);
  if (!product) {
    // Paid after the hold ran out and the piece went to someone else. Give the money straight back.
    await q("UPDATE orders SET status='refunded' WHERE id=$1", [order.id]);
    let refunded = false;
    if (order.mollie_id) { try { await refundPayment(order.mollie_id, order.price_cents + order.shipping_charge_cents); refunded = true; } catch (e) { console.error(e); } }
    await sendEmail(order.email, `${SHOP.name}: your payment is being refunded`,
      `Hi ${order.name},\n\nYour payment arrived after the hold on this piece had ended, and it was sold to someone else. ` +
      `We are refunding the full amount to you.\n\nSorry about that.\n${SHOP.name}`);
    if (process.env.ORDERS_EMAIL) await sendEmail(process.env.ORDERS_EMAIL, `Late payment on order #${order.id}: ${refunded ? "refunded automatically" : "REFUND BY HAND IN MOLLIE"}`, `Order #${order.id}, ${order.email}.`);
    return;
  }
  const total = euro(order.price_cents + order.shipping_charge_cents);
  await sendEmail(order.email, `${SHOP.name}: order #${order.id} confirmed`,
    `Hi ${order.name},\n\nIt's yours: ${product.name}, size ${product.size}.\n\nPiece: ${euro(order.price_cents)}\nShipping: ${euro(order.shipping_charge_cents)}\nTotal paid: ${total}\n\n` +
    `We ship to:\n${order.name}\n${order.address}\n${order.postcode} ${order.city}\n\nYour order: ${siteUrl()}/order/${order.token}\n\n${SHOP.name}` + (order.test ? "\n\n(TEST ORDER. No money moved.)" : ""));
  if (process.env.ORDERS_EMAIL) await sendEmail(process.env.ORDERS_EMAIL, `New order #${order.id}: ${product.name} (${total})${order.test ? " TEST" : ""}`,
    `${product.name}, size ${product.size}\n${total}\n\n${order.name}\n${order.address}\n${order.postcode} ${order.city}\n${order.email}`);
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
