import Link from "next/link";
import Track from "@/components/Track";
import { notFound, redirect } from "next/navigation";
import { getPiece } from "@/lib/pieces";
import { startCheckout } from "@/lib/checkout";
import { SHOP, euro } from "@/lib/config";
import { mollieConfigured } from "@/lib/mollie";

async function pay(slug: string, form: FormData) {
  "use server";
  const f = (k: string) => String(form.get(k) ?? "").trim().slice(0, 200);
  const b = { email: f("email"), name: f("name"), address: f("address"), postcode: f("postcode"), city: f("city") };
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(b.email) || !b.name || !b.address || !b.postcode || !b.city)
    redirect(`/checkout/${slug}?e=${encodeURIComponent("Please fill in every field with a valid email address.")}`);
  const r = await startCheckout(slug, b);
  redirect(r.ok ? r.url : `/checkout/${slug}?e=${encodeURIComponent(r.error)}`);
}

export default async function Checkout({ params, searchParams }: { params: Promise<{ slug: string }>; searchParams: Promise<{ e?: string }> }) {
  const { slug } = await params, { e } = await searchParams;
  const data = await getPiece(slug);
  if (!data) notFound();
  const p = data.piece, total = p.price_cents + SHOP.shippingChargeCents;
  return (
    <main className="page">
      <Track name="checkout_view" slug={slug} />
      <h1>{p.name}</h1>
      {e && <p className="err" role="alert">{e}</p>}
      {data.availability !== "open" && !e ? <p>This piece cannot be bought right now. <Link href={`/piece/${slug}`}>Back to the piece</Link></p> : (
        <>
          <div className="sum"><span>{p.brand}, size {p.size}</span><span>{euro(p.price_cents)}</span><span>Shipping, Netherlands</span><span>{euro(SHOP.shippingChargeCents)}</span><span>Total</span><span>{euro(total)}</span></div>
          <p className="quiet">When you continue, the piece is held for you for {SHOP.checkoutHoldMinutes} minutes.</p>
          <form className="form" action={pay.bind(null, slug)}>
            <label htmlFor="email">Email</label><input id="email" name="email" type="email" autoComplete="email" required />
            <label htmlFor="name">Full name</label><input id="name" name="name" autoComplete="name" required />
            <label htmlFor="address">Street and number</label><input id="address" name="address" autoComplete="street-address" required />
            <label htmlFor="postcode">Postcode</label><input id="postcode" name="postcode" autoComplete="postal-code" required />
            <label htmlFor="city">City</label><input id="city" name="city" autoComplete="address-level2" required />
            <button className="buy" style={{ marginTop: 28 }}>{mollieConfigured() ? `Pay ${euro(total)}` : "Continue to test payment"}</button>
          </form>
          <p className="quiet" style={{ marginTop: 14, fontSize: 13 }}>By paying you agree to the <Link href="/legal/terms">terms</Link> and <Link href="/legal/returns">returns</Link> policy.</p>
        </>
      )}
    </main>
  );
}
