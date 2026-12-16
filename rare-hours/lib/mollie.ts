// Mollie Payments API over plain fetch. The key comes from MOLLIE_API_KEY and nowhere else.
// Which methods show (iDEAL, cards, Apple Pay) is decided by what is enabled in the Mollie dashboard.
const API = "https://api.mollie.com/v2";

export function mollieConfigured(): boolean { return !!process.env.MOLLIE_API_KEY; }
// Without a key, a clearly marked test payment is allowed everywhere except the production deployment.
export function testPaymentsAllowed(): boolean { return !mollieConfigured() && process.env.VERCEL_ENV !== "production"; }

async function call(path: string, init?: RequestInit): Promise<any> {
  const r = await fetch(API + path, { ...init, headers: { Authorization: `Bearer ${process.env.MOLLIE_API_KEY}`, "Content-Type": "application/json" }, cache: "no-store" });
  const body = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(`Mollie ${r.status}: ${body.detail ?? body.title ?? "request failed"}`);
  return body;
}
const amount = (cents: number) => ({ currency: "EUR", value: (cents / 100).toFixed(2) });

export async function createPayment(o: { cents: number; description: string; redirectUrl: string; webhookUrl: string | null; token: string }) {
  const p = await call("/payments", { method: "POST", body: JSON.stringify({
    amount: amount(o.cents), description: o.description, redirectUrl: o.redirectUrl,
    ...(o.webhookUrl ? { webhookUrl: o.webhookUrl } : {}), metadata: { token: o.token },
  }) });
  return { id: p.id as string, checkoutUrl: p._links?.checkout?.href as string };
}
export async function getPayment(id: string): Promise<{ id: string; status: string; token: string | null }> {
  const p = await call(`/payments/${encodeURIComponent(id)}`);
  return { id: p.id, status: p.status, token: p.metadata?.token ?? null };
}
export async function refundPayment(id: string, cents: number): Promise<void> {
  await call(`/payments/${encodeURIComponent(id)}/refunds`, { method: "POST", body: JSON.stringify({ amount: amount(cents) }) });
}
