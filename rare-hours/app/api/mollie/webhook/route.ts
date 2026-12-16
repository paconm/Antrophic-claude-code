import { syncPayment } from "@/lib/checkout";

// Mollie posts only a payment id. The status is always fetched from Mollie itself, never trusted from the request.
export async function POST(req: Request) {
  try {
    const id = String((await req.formData()).get("id") ?? "");
    if (/^tr_[A-Za-z0-9]+$/.test(id)) await syncPayment(id);
  } catch (e) { console.error("Mollie webhook", e); return new Response("retry", { status: 500 }); }
  return new Response("ok");
}
