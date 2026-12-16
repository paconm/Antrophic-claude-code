import Link from "next/link";
import { notFound } from "next/navigation";
import PieceStage from "@/components/PieceStage";
import HoldForm from "@/components/HoldForm";
import { getPiece, publicSpin, type RailItem } from "@/lib/pieces";
import BuyBar from "@/components/BuyBar";
import Track from "@/components/Track";
import type { Metadata } from "next";
import { SHOP, doorTime, euro, siteUrl } from "@/lib/config";
import { getOffers, price } from "@/lib/offers";

// Link previews in TikTok, Instagram and WhatsApp: the piece's own photo, name, size and price.
export async function generateMetadata({ params }: { params: Promise<{ slug: string }> }): Promise<Metadata> {
  const data = await getPiece((await params).slug);
  if (!data) return {};
  const p = data.piece, img = publicSpin(p)?.poster ?? p.photos[0];
  const title = `${p.name}, size ${p.size} · Rare Hours`;
  const description = data.availability === "sold" ? "Sold. Each piece exists once." : `${p.brand}, ${p.grade.toLowerCase()} condition, ${euro(p.price_cents)}. One piece, checked by us.`;
  const image = img ? (img.startsWith("http") ? img : siteUrl() + img) : undefined;
  return { title, description, openGraph: { title, description, type: "website", images: image ? [image] : [] }, twitter: { card: "summary_large_image", title, description, images: image ? [image] : [] } };
}

export default async function PiecePage({ params }: { params: Promise<{ slug: string }> }) {
  const data = await getPiece((await params).slug);
  if (!data) notFound();
  const { piece: p, availability: a, drop, state, rail } = data;
  const spin = publicSpin(p);
  const main: RailItem = { id: p.id, slug: p.slug, name: p.name, brand: p.brand, size: p.size, priceCents: p.price_cents, image: spin?.poster ?? p.photos[0] ?? "",
    availability: a, doorTime: a === "future" && drop ? doorTime(drop.opens_at) : null, frames: spin?.frames ?? null, reasons: [] };
  const nextDoor = state.next ? doorTime(state.next.opens_at) : null;
  const report = p.spin_report;
  // Bundle deal: the best match that can be bought right now, at the real bundle percentage set in the admin.
  const offers = await getOffers();
  const mate = a === "open" && offers.bundlePercent > 0 ? rail.find((r) => r.availability === "open") : undefined;
  const both = mate ? price([p.price_cents, mate.priceCents], offers, "") : null;
  return (
    <main>
      <PieceStage main={main} photos={p.photos.length ? p.photos : [main.image]} sold={a === "sold"} rail={rail} nextDoor={nextDoor}
        sub={`${a === "sold" ? "Sold · " : ""}${p.brand} · size ${p.size}${p.photos.length > 1 ? ` · ${p.photos.length} photos, swipe` : ""}`} />
      <section className="facts">
        <p className="price">{a === "sold" ? "Sold" : euro(p.price_cents)}</p>
        {a === "open" && <Link id="buy-main" className="buy" href={`/checkout/${p.slug}`}>Buy now · {euro(p.price_cents)}</Link>}
        {a === "sold" && <p className="state quiet">This piece existed once. It went for {euro(p.price_cents)}.</p>}
        {a === "held" && <p className="state">Someone is paying for this piece right now. If they don&apos;t finish, it comes back within {SHOP.checkoutHoldMinutes} minutes.</p>}
        {a === "future" && drop && <><p className="state">Doors open {doorTime(drop.opens_at)}, Amsterdam time.</p><HoldForm slug={p.slug} label="Tell me when it drops" button="Tell me" /></>}
        {a === "closed" && <p className="state">The doors are closed.{nextDoor ? ` They open again ${nextDoor}.` : ""}</p>}
        {a === "open" && (
          <p className="assure">
            <span>One piece. When you start paying it is held for you for {SHOP.checkoutHoldMinutes} minutes.</span>
            <span>iDEAL, card or Apple Pay. Shipping in the Netherlands {euro(SHOP.shippingChargeCents)}.</span>
            <span>Checked by us before it ships. <Link href="/legal/returns">Returns</Link></span>
          </p>
        )}
        {mate && both && (
          <div className="bundle">
            <img src={mate.image} alt="" loading="lazy" />
            <div>
              <p className="lead">Bundle deal: {offers.bundlePercent}% off both</p>
              <p>Add <Link href={`/piece/${mate.slug}`}>{mate.name}, size {mate.size}</Link>. Together {euro(both.subtotal - both.discount)}, you save {euro(both.discount)}.</p>
            </div>
            <Link className="buy line" href={`/checkout/${p.slug}?with=${mate.slug}`}>Buy both · {euro(both.subtotal - both.discount)}</Link>
          </div>
        )}
        {a === "open" && offers.codePercent > 0 && <p className="codeline">Exclusive: {offers.codePercent}% off one order for people on the list. <Link href="/#doors">Get the code</Link></p>}
        {(a === "sold" || a === "held") && rail.some((r) => r.availability === "open") && (
          <div className="still-here">
            <p className="quiet">Still here</p>
            {rail.filter((r) => r.availability === "open").slice(0, 3).map((r) => (
              <Link key={r.slug} href={`/piece/${r.slug}`}><img src={r.image} alt="" loading="lazy" /><span>{r.name}, {r.size}</span><span>{euro(r.priceCents)}</span></Link>
            ))}
          </div>
        )}

        <h2>Size</h2>
        <dl><dt>Tagged size</dt><dd>{p.size}</dd>{p.measurements.map((m) => <div key={m.label} style={{ display: "contents" }}><dt>{m.label}</dt><dd>{m.value}</dd></div>)}</dl>

        <h2>Condition</h2>
        <dl><dt>Grade</dt><dd>{p.grade}</dd></dl>
        {p.description && <p style={{ marginTop: 12 }}>{p.description}</p>}
        {p.flaws.length === 0 ? <p className="quiet" style={{ marginTop: 12 }}>No flaws found.</p> : p.flaws.map((f, i) => (
          <figure className="flaw" key={f.url}><img src={f.url} alt={f.name} loading="lazy" /><figcaption>{i + 1}. {f.name}</figcaption></figure>
        ))}

        <h2>Authenticity checks done</h2>
        <ul>{p.checks.map((c) => <li key={c}>{c}</li>)}</ul>

        {!spin && report && !report.ok && <p className="quiet" style={{ marginTop: 28 }}>No 360 view for this piece: {report.usable} angles photographed.</p>}
      </section>
      {a === "open" && <BuyBar href={`/checkout/${p.slug}`} name={p.name} price={euro(p.price_cents)} />}
      <Track name="piece_view" slug={p.slug} />
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify({
        "@context": "https://schema.org", "@type": "Product", name: p.name, brand: p.brand || undefined, color: p.colour || undefined, size: p.size || undefined,
        image: p.photos.map((u) => (u.startsWith("http") ? u : siteUrl() + u)), itemCondition: "https://schema.org/UsedCondition",
        offers: { "@type": "Offer", price: (p.price_cents / 100).toFixed(2), priceCurrency: "EUR", url: `${siteUrl()}/piece/${p.slug}`,
          availability: a === "sold" ? "https://schema.org/SoldOut" : a === "open" ? "https://schema.org/InStock" : "https://schema.org/PreOrder" },
      }).replace(/</g, "\\u003c") }} />
    </main>
  );
}
