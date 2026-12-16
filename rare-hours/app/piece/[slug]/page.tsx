import Link from "next/link";
import { notFound } from "next/navigation";
import PieceStage from "@/components/PieceStage";
import HoldForm from "@/components/HoldForm";
import { getPiece, publicSpin, type RailItem } from "@/lib/pieces";
import { SHOP, doorTime, euro } from "@/lib/config";

export default async function PiecePage({ params }: { params: Promise<{ slug: string }> }) {
  const data = await getPiece((await params).slug);
  if (!data) notFound();
  const { piece: p, availability: a, drop, state, rail } = data;
  const spin = publicSpin(p);
  const main: RailItem = { id: p.id, slug: p.slug, name: p.name, brand: p.brand, size: p.size, priceCents: p.price_cents, image: spin?.poster ?? p.photos[0] ?? "",
    availability: a, doorTime: a === "future" && drop ? doorTime(drop.opens_at) : null, frames: spin?.frames ?? null, reasons: [] };
  const nextDoor = state.next ? doorTime(state.next.opens_at) : null;
  const report = p.spin_report;
  return (
    <main>
      <PieceStage main={main} photos={p.photos.length ? p.photos : [main.image]} sold={a === "sold"} rail={rail} nextDoor={nextDoor}
        sub={`${a === "sold" ? "Sold · " : ""}${p.brand} · size ${p.size}${p.photos.length > 1 ? ` · ${p.photos.length} photos, swipe` : ""}`} />
      <section className="facts">
        <p className="price">{a === "sold" ? "Sold" : euro(p.price_cents)}</p>
        {a === "open" && <Link className="buy" href={`/checkout/${p.slug}`}>Buy</Link>}
        {a === "sold" && <p className="state quiet">This piece existed once. It went for {euro(p.price_cents)}.</p>}
        {a === "held" && <p className="state">Someone is paying for this piece right now. If they don&apos;t finish, it comes back within {SHOP.checkoutHoldMinutes} minutes.</p>}
        {a === "future" && drop && <><p className="state">Doors open {doorTime(drop.opens_at)}, Amsterdam time.</p><HoldForm slug={p.slug} label="Tell me when it drops" button="Tell me" /></>}
        {a === "closed" && <p className="state">The doors are closed.{nextDoor ? ` They open again ${nextDoor}.` : ""}</p>}
        {a === "open" && <p className="state quiet">One piece. Shipping in the Netherlands {euro(SHOP.shippingChargeCents)}.</p>}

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
    </main>
  );
}
