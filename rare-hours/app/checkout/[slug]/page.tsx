import Link from "next/link";
import Track from "@/components/Track";
import { notFound, redirect } from "next/navigation";
import { getPiece } from "@/lib/pieces";
import { startCheckout } from "@/lib/checkout";
import { getOffers, price } from "@/lib/offers";
import { SHOP, euro } from "@/lib/config";
import { mollieConfigured } from "@/lib/mollie";

async function pay(slug: string, withSlug: string, form: FormData) {
  "use server";
  const f = (k: string) => String(form.get(k) ?? "").trim().slice(0, 200);
  const b = { email: f("email"), name: f("name"), address: f("address"), postcode: f("postcode"), city: f("city") };
  const code = f("code").slice(0, 40);
  const back = (msg: string) => `/checkout/${slug}?${new URLSearchParams({ ...(withSlug ? { with: withSlug } : {}), ...(code ? { code } : {}), e: msg })}`;
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(b.email) || !b.name || !b.address || !b.postcode || !b.city)
    redirect(back("Please fill in every field with a valid email address."));
  const r = await startCheckout(withSlug ? [slug, withSlug] : [slug], b, code);
  redirect(r.ok ? r.url : back(r.error));
}

export default async function Checkout({ params, searchParams }: { params: Promise<{ slug: string }>; searchParams: Promise<{ e?: string; with?: string; code?: string }> }) {
  const { slug } = await params, sp = await searchParams, e = sp.e, code = (sp.code ?? "").slice(0, 40);
  const data = await getPiece(slug);
  if (!data) notFound();
  const p = data.piece;
  const other = sp.with && sp.with !== slug ? await getPiece(sp.with) : null;
  const second = other && other.availability === "open" ? other.piece : null;
  const offers = await getOffers();
  const cost = price([p.price_cents, ...(second ? [second.price_cents] : [])], offers, code);
  const total = cost.subtotal - cost.discount + SHOP.shippingChargeCents;
  return (
    <main className="page">
      <Track name="checkout_view" slug={slug} />
      <h1>{second ? "Your two pieces" : p.name}</h1>
      {e && <p className="err" role="alert">{e}</p>}
      {other && !second && !e && <p className="err" role="status">{other.piece.name} can no longer be bought, so this is {p.name} on its own.</p>}
      {data.availability !== "open" && !e ? <p>This piece cannot be bought right now. <Link href={`/piece/${slug}`}>Back to the piece</Link></p> : (
        <>
          <div className="sum">
            <span>{p.name}, size {p.size}</span><span>{euro(p.price_cents)}</span>
            {second && <><span>{second.name}, size {second.size}</span><span>{euro(second.price_cents)}</span></>}
            {cost.discount > 0 && <><span className="save">{cost.label}</span><span className="save">-{euro(cost.discount)}</span></>}
            <span>Shipping, Netherlands</span><span>{euro(SHOP.shippingChargeCents)}</span>
            <span className="tot">Total</span><span className="tot">{euro(total)}</span>
          </div>
          {offers.codePercent > 0 && (
            <form className="code" method="get">
              {second && <input type="hidden" name="with" value={second.slug} />}
              <label htmlFor="code">Discount code</label>
              <div><input id="code" name="code" defaultValue={code} autoCapitalize="characters" autoComplete="off" /><button>Apply</button></div>
              {cost.codeRejected && <p role="alert">That code is not valid.</p>}
              {cost.codeOk && !cost.label.startsWith("Code") && <p role="status">The bundle deal saves you more than the code, so the bundle deal is applied.</p>}
            </form>
          )}
          <p className="quiet">When you continue, {second ? "both pieces are" : "the piece is"} held for you for {SHOP.checkoutHoldMinutes} minutes.</p>
          <form className="form" action={pay.bind(null, slug, second?.slug ?? "")}>
            <input type="hidden" name="code" value={code} />
            <label htmlFor="email">Email</label><input id="email" name="email" type="email" autoComplete="email" required />
            <label htmlFor="name">Full name</label><input id="name" name="name" autoComplete="name" required />
            <label htmlFor="address">Street and number</label><input id="address" name="address" autoComplete="street-address" required />
            <label htmlFor="postcode">Postcode</label><input id="postcode" name="postcode" autoComplete="postal-code" required />
            <label htmlFor="city">City</label><input id="city" name="city" autoComplete="address-level2" required />
            <button className="buy" style={{ marginTop: 28 }}>{mollieConfigured() ? `Pay ${euro(total)}` : `Continue to test payment · ${euro(total)}`}</button>
          </form>
          <p className="quiet" style={{ marginTop: 14, fontSize: 13 }}>By paying you agree to the <Link href="/legal/terms">terms</Link> and <Link href="/legal/returns">returns</Link> policy.</p>
        </>
      )}
    </main>
  );
}
