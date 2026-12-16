import Link from "next/link";
import Track from "@/components/Track";
import { listPieces, publicSpin } from "@/lib/pieces";
import { availability, dropOf } from "@/lib/drops";
import { doorTime, euro } from "@/lib/config";

export default async function DropPage() {
  const { pieces, state } = await listPieces();
  const head = state.current ? `Open until ${doorTime(state.current.closes_at)}.`
    : state.next ? `Doors open ${doorTime(state.next.opens_at)}. Until then you can look, not buy.` : "The doors are closed. The next drop has no date yet.";
  return (
    <main>
      <Track name="drop_view" />
      <div className="drop-head"><h1>The pieces</h1><p>{head}</p></div>
      <div className="pieces">
        {pieces.map((p) => {
          const a = availability(p, state), d = dropOf(p, state);
          const note = a === "sold" ? "Sold" : a === "future" && d ? `Opens ${doorTime(d.opens_at)}` : a === "held" ? "In someone's checkout" : euro(p.price_cents);
          return (
            <Link key={p.id} href={`/piece/${p.slug}`} className={a === "sold" ? "is-sold" : undefined}>
              <img src={publicSpin(p)?.poster ?? p.photos[0]} alt={`${p.name}, ${p.colour} ${p.category}`} loading="lazy" />
              <span className="meta"><b>{p.name}</b><span>{p.size} · {note}</span></span>
            </Link>
          );
        })}
      </div>
    </main>
  );
}
