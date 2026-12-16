import Link from "next/link";
import { q } from "@/lib/db";
import { adminConfigured, isAdmin } from "@/lib/auth";
import { dropState, availability } from "@/lib/drops";
import { doorTime, euro } from "@/lib/config";
import { toInput } from "@/lib/time";
import { mollieConfigured } from "@/lib/mollie";
import type { Order, Product } from "@/lib/types";
import { deleteDrop, loginAction, logoutAction, remindAction, saveDrop, saveOffersAction, saveSocialAction, saveOrderCosts } from "./actions";
import { getOffers } from "@/lib/offers";
import { getSocial } from "@/lib/social";
import { orderTotal } from "@/lib/checkout";

const eur = (c: number | null) => (c === null ? "" : (c / 100).toFixed(2));

export default async function Admin({ searchParams }: { searchParams: Promise<{ msg?: string; wrong?: string }> }) {
  const sp = await searchParams;
  if (!(await isAdmin())) {
    return (
      <main className="admin" style={{ maxWidth: 420 }}>
        <h1>Admin</h1>
        {!adminConfigured() ? <p className="bad">Set ADMIN_PASSWORD in the Vercel project settings, then redeploy.</p> : (
          <form action={loginAction}>
            <label htmlFor="pw">Password</label><input id="pw" name="password" type="password" autoComplete="current-password" required />
            {sp.wrong && <p className="bad" style={{ marginTop: 8 }}>Wrong password.</p>}
            <button style={{ marginTop: 12 }}>Sign in</button>
          </form>
        )}
      </main>
    );
  }
  const [state, pieces, orders, holds, emails] = await Promise.all([
    dropState(), q<Product>("SELECT * FROM products ORDER BY id"),
    q<Order & { product: string; buy_cost_cents: number }>("SELECT o.*, p.name || COALESCE(' + ' || p2.name, '') AS product, (p.buy_cost_cents + COALESCE(p2.buy_cost_cents, 0))::int AS buy_cost_cents FROM orders o JOIN products p ON p.id=o.product_id LEFT JOIN products p2 ON p2.id=o.extra_product_id ORDER BY o.id DESC LIMIT 200"),
    q<{ kind: string; n: number; waiting: number }>("SELECT kind, count(*)::int AS n, count(*) FILTER (WHERE notified_at IS NULL)::int AS waiting FROM holds GROUP BY kind"),
    q<{ id: number; recipient: string; subject: string; sent: boolean; created_at: Date }>("SELECT id, recipient, subject, sent, created_at FROM emails ORDER BY id DESC LIMIT 15"),
  ]);
  const offers = await getOffers(), social = await getSocial();
  const bySrc = await q<{ src: string; visits: number; checkouts: number }>("SELECT src, count(*) FILTER (WHERE name IN ('home_view','drop_view','piece_view'))::int AS visits, count(*) FILTER (WHERE name='checkout_view')::int AS checkouts FROM events WHERE at > now() - interval '14 days' GROUP BY src");
  const ev = await q<{ name: string; n: number }>("SELECT name, count(*)::int AS n FROM events WHERE at > now() - interval '14 days' GROUP BY name");
  const n = (k: string) => ev.find((e) => e.name === k)?.n ?? 0;
  const recent = orders.filter((o) => o.created_at.getTime() > Date.now() - 14 * 864e5);
  const funnel: [string, number][] = [["Home visits", n("home_view")], ["Piece views", n("piece_view")], ["360 opened", n("spin_open")], ["Rail taps", n("rail_tap")],
    ["Checkout opened", n("checkout_view")], ["Payment started", recent.length], ["Paid", recent.filter((o) => o.status === "paid").length]];
  const byPiece = await q<{ slug: string; views: number; spins: number }>(
    "SELECT slug, count(*) FILTER (WHERE name='piece_view')::int AS views, count(*) FILTER (WHERE name='spin_open')::int AS spins FROM events WHERE at > now() - interval '14 days' AND slug <> '' GROUP BY slug ORDER BY 2 DESC LIMIT 12");
  const paid = orders.filter((o) => o.status === "paid");
  const profit = (o: (typeof paid)[number]) => orderTotal(o) - o.buy_cost_cents - (o.fee_cents ?? 0) - (o.shipping_cost_cents ?? 0);
  return (
    <main className="admin">
      <h1>Admin</h1>
      <p className="quiet">{state.current ? `Doors are open until ${doorTime(state.current.closes_at)}.` : state.next ? `Doors are closed. Next: ${doorTime(state.next.opens_at)}.` : "Doors are closed. No drop is scheduled."} All times are Amsterdam time.
        {" "}Payments: {mollieConfigured() ? "Mollie connected." : "Mollie not connected (test payments only, and none on the live site)."}</p>
      {sp.msg && <p style={{ marginTop: 10 }}>{sp.msg}</p>}

      <h2 id="drops">Drops</h2>
      <div className="scroll"><table>
        <thead><tr><th>Name</th><th>Opens</th><th>Closes</th><th></th></tr></thead>
        <tbody>
          {[...state.drops, null].map((d) => (
            <tr key={d?.id ?? "new"}>
              <td><input form={`drop-${d?.id ?? "new"}`} name="name" defaultValue={d?.name ?? ""} placeholder="New drop" aria-label="Drop name" /></td>
              <td><input form={`drop-${d?.id ?? "new"}`} name="opens" type="datetime-local" defaultValue={d ? toInput(d.opens_at) : ""} aria-label="Opens" required /></td>
              <td><input form={`drop-${d?.id ?? "new"}`} name="closes" type="datetime-local" defaultValue={d ? toInput(d.closes_at) : ""} aria-label="Closes" required /></td>
              <td style={{ whiteSpace: "nowrap" }}>
                <form id={`drop-${d?.id ?? "new"}`} action={saveDrop} style={{ display: "inline" }}><input type="hidden" name="id" value={d?.id ?? ""} /><button>{d ? "Save" : "Add drop"}</button></form>{" "}
                {d && <form action={deleteDrop} style={{ display: "inline" }}><input type="hidden" name="id" value={d.id} /><button className="ghost">Delete</button></form>}
              </td>
            </tr>
          ))}
        </tbody>
      </table></div>

      <h2 id="pieces">Pieces</h2>
      <p><Link className="btn" href="/admin/pieces/new">Add a piece</Link></p>
      <div className="scroll"><table style={{ marginTop: 12 }}>
        <thead><tr><th>Piece</th><th>Tags</th><th>Drop</th><th>State</th><th>360</th><th className="num">Price</th></tr></thead>
        <tbody>
          {pieces.map((p) => (
            <tr key={p.id}>
              <td><Link href={`/admin/pieces/${p.id}`}>{p.name}</Link></td>
              <td className="quiet">{[p.brand, p.category, p.colour, p.season, p.style, p.size].filter(Boolean).join(" · ")}</td>
              <td>{state.drops.find((d) => d.id === p.drop_id)?.name ?? <span className="bad">none</span>}</td>
              <td>{p.status === "draft" ? "draft (hidden)" : availability(p, state)}</td>
              <td>{p.spin ? (p.spin.approved ? `${p.spin.frames.length} frames` : <span className="bad">needs approval</span>) : p.spin_report ? <span className="bad">{p.spin_report.needed} more photos</span> : "none"}</td>
              <td className="num">{euro(p.price_cents)}</td>
            </tr>
          ))}
        </tbody>
      </table></div>

      <h2 id="offers">Offers</h2>
      <p className="quiet">These are real discounts, taken off at checkout exactly as shown in the shop. 0 switches an offer off and removes it from the shop. The two never stack: a buyer gets whichever saves more. The shop was seeded with test values (10%, 5%, FIRSTHOUR): set your own before going live.</p>
      <form action={saveOffersAction} className="rowf" style={{ marginTop: 10, maxWidth: 640 }}>
        <div><label htmlFor="bp">Bundle deal: % off when two pieces are bought together</label><input id="bp" name="bundle" inputMode="numeric" defaultValue={offers.bundlePercent} /></div>
        <div><label htmlFor="cp">Code: % off one order</label><input id="cp" name="percent" inputMode="numeric" defaultValue={offers.codePercent} /></div>
        <div><label htmlFor="cc">Code given to people who sign up</label><input id="cc" name="code" defaultValue={offers.code} /></div>
        <button>Save offers</button>
      </form>

      <h2 id="social">TikTok and Instagram</h2>
      <p className="quiet">Your handles, without the @. Once saved, the links appear in the menu and at the bottom of the home page. In your bios, use the shop link with <code>?utm_source=tiktok</code> or <code>?utm_source=instagram</code> at the end so the funnel below can tell them apart.</p>
      <form action={saveSocialAction} className="rowf" style={{ marginTop: 10, maxWidth: 640 }}>
        <div><label htmlFor="ig">Instagram handle</label><input id="ig" name="instagram" defaultValue={social.instagram} autoCapitalize="none" /></div>
        <div><label htmlFor="tt">TikTok handle</label><input id="tt" name="tiktok" defaultValue={social.tiktok} autoCapitalize="none" /></div>
        <button>Save handles</button>
      </form>

      <h2 id="orders">Orders</h2>
      {orders.length === 0 ? <p className="quiet">No orders yet.</p> : (
        <div className="scroll"><table>
          <thead><tr><th>#</th><th>When</th><th>Piece</th><th>Buyer</th><th>Ship to</th><th>Status</th><th className="num">Paid</th></tr></thead>
          <tbody>{orders.map((o) => (
            <tr key={o.id}><td>{o.id}</td><td>{doorTime(o.created_at)}</td><td>{o.product}</td><td>{o.name}<br /><span className="quiet">{o.email}</span></td>
              <td>{o.address}<br />{o.postcode} {o.city}</td><td>{o.status}{o.test ? " (test)" : ""}</td><td className="num">{euro(orderTotal(o))}{o.discount_cents ? <><br /><span className="quiet">{o.discount_label}</span></> : ""}</td></tr>
          ))}</tbody>
        </table></div>
      )}

      <h2 id="profit">Profit per piece</h2>
      {paid.length === 0 ? <p className="quiet">Appears once a piece is sold. Buy cost comes from the piece; enter the Mollie fee and your real shipping cost per order here.</p> : (
        <div className="scroll"><table>
          <thead><tr><th>Piece</th><th className="num">Sale</th><th className="num">Shipping charged</th><th className="num">Buy cost</th><th>Mollie fee</th><th>Shipping cost</th><th></th><th className="num">Profit</th></tr></thead>
          <tbody>
            {paid.map((o) => (
              <tr key={o.id}>
                <td>{o.product}{o.test ? " (test)" : ""}</td><td className="num">{euro(o.price_cents - o.discount_cents)}</td><td className="num">{euro(o.shipping_charge_cents)}</td><td className="num">{euro(o.buy_cost_cents)}</td>
                <td className="inline"><input form={`cost-${o.id}`} name="fee" defaultValue={eur(o.fee_cents)} placeholder="not entered" inputMode="decimal" aria-label="Mollie fee in euros" /></td>
                <td className="inline"><input form={`cost-${o.id}`} name="ship" defaultValue={eur(o.shipping_cost_cents)} placeholder="not entered" inputMode="decimal" aria-label="Shipping cost in euros" /></td>
                <td><form id={`cost-${o.id}`} action={saveOrderCosts}><input type="hidden" name="id" value={o.id} /><button className="ghost">Save</button></form></td>
                <td className="num">{euro(profit(o))}{o.fee_cents === null || o.shipping_cost_cents === null ? <span className="bad"> *</span> : ""}</td>
              </tr>
            ))}
            <tr><td colSpan={7}>Total</td><td className="num">{euro(paid.reduce((a, o) => a + profit(o), 0))}</td></tr>
          </tbody>
        </table></div>
      )}
      {paid.some((o) => o.fee_cents === null || o.shipping_cost_cents === null) && <p className="quiet" style={{ marginTop: 8 }}><span className="bad">*</span> Fee or shipping cost not entered yet, so this profit is too high. VAT is not deducted here.</p>}

      <h2 id="funnel">Funnel, last 14 days</h2>
      <p className="quiet">Anonymous counts from this shop only: no cookies and no visitor tracking. Change one thing at a time and compare week to week; a handful of visits proves nothing.</p>
      <div className="scroll"><table style={{ marginTop: 8, maxWidth: 520 }}><tbody>
        {funnel.map(([label, v], i) => <tr key={label}><td>{label}</td><td className="num">{v}</td><td className="num quiet">{i > 0 && funnel[1][1] > 0 && i > 1 ? `${((v / funnel[1][1]) * 100).toFixed(1)}% of piece views` : ""}</td></tr>)}
      </tbody></table></div>
      <div className="scroll"><table style={{ marginTop: 14, maxWidth: 520 }}><thead><tr><th>Came from</th><th className="num">Page views</th><th className="num">Checkout opened</th></tr></thead>
        <tbody>{["tiktok", "instagram", ""].map((s) => { const r = bySrc.find((x) => x.src === s); return <tr key={s}><td>{s === "tiktok" ? "TikTok" : s === "instagram" ? "Instagram" : "Everything else"}</td><td className="num">{r?.visits ?? 0}</td><td className="num">{r?.checkouts ?? 0}</td></tr>; })}</tbody></table></div>
      {byPiece.length > 0 && <div className="scroll"><table style={{ marginTop: 14, maxWidth: 520 }}><thead><tr><th>Piece</th><th className="num">Views</th><th className="num">360 opened</th></tr></thead>
        <tbody>{byPiece.map((b) => <tr key={b.slug}><td>{b.slug}</td><td className="num">{b.views}</td><td className="num">{b.spins}</td></tr>)}</tbody></table></div>}

      <h2 id="holds">Hold my spot</h2>
      <p>{holds.length === 0 ? "Nobody has signed up yet." : holds.map((h) => `${h.n} by ${h.kind} (${h.waiting} not told yet)`).join(", ") + "."} Phone numbers are stored only; reminders go by email.</p>
      <form action={remindAction} style={{ marginTop: 10 }}><button>Send drop reminders now</button></form>

      <h2 id="outbox">Email outbox</h2>
      {emails.length === 0 ? <p className="quiet">No emails yet.</p> : (
        <div className="scroll"><table><tbody>{emails.map((e) => <tr key={e.id}><td>{doorTime(e.created_at)}</td><td>{e.recipient}</td><td>{e.subject}</td><td>{e.sent ? "sent" : <span className="bad">logged only (no email provider set)</span>}</td></tr>)}</tbody></table></div>
      )}
      <form action={logoutAction} style={{ marginTop: 48 }}><button className="ghost">Sign out</button></form>
    </main>
  );
}
