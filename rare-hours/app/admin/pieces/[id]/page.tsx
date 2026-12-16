import Link from "next/link";
import { notFound, redirect } from "next/navigation";
import { one, q } from "@/lib/db";
import { isAdmin } from "@/lib/auth";
import { CATEGORIES, GRADES, SEASONS, SHOP } from "@/lib/config";
import { rankMatches } from "@/lib/matching-rules";
import { availability, dropState } from "@/lib/drops";
import type { Product } from "@/lib/types";
import { PhotoUploader, SpinUploader } from "@/components/Uploader";
import { deletePiece, removeImage, savePiece, spinAction } from "../../actions";

export default async function PieceAdmin({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<{ msg?: string }> }) {
  if (!(await isAdmin())) redirect("/admin");
  const { id } = await params, { msg } = await searchParams;
  const p = id === "new" ? null : await one<Product>("SELECT * FROM products WHERE id=$1", [Number(id) || 0]);
  if (id !== "new" && !p) notFound();
  const state = await dropState();
  const matches = p ? rankMatches(p, await q<Product>("SELECT * FROM products"), (x) => availability(x, state)) : [];
  const r = p?.spin_report;
  return (
    <main className="admin">
      <p><Link href="/admin">Back to admin</Link>{p && p.status !== "draft" && <> · <Link href={`/piece/${p.slug}`}>View in shop</Link></>}</p>
      <h1 style={{ marginTop: 14 }}>{p ? p.name : "New piece"}</h1>
      {msg && <p style={{ marginTop: 8 }}>{msg}</p>}

      <h2>Details and tags</h2>
      <form action={savePiece} className="grid">
        <input type="hidden" name="id" value={p?.id ?? ""} />
        <div><label htmlFor="name">Name</label><input id="name" name="name" defaultValue={p?.name} required /></div>
        <div><label htmlFor="slug">Web address (slug)</label><input id="slug" name="slug" defaultValue={p?.slug} placeholder="made from the name" /></div>
        <div><label htmlFor="brand">Brand</label><input id="brand" name="brand" defaultValue={p?.brand} /></div>
        <div><label htmlFor="category">Category</label><select id="category" name="category" defaultValue={p?.category ?? "jacket"}>{CATEGORIES.map((c) => <option key={c}>{c}</option>)}</select></div>
        <div><label htmlFor="colour">Colour (one word: black, navy, olive...)</label><input id="colour" name="colour" defaultValue={p?.colour} /></div>
        <div><label htmlFor="season">Season</label><select id="season" name="season" defaultValue={p?.season ?? "all"}>{SEASONS.map((c) => <option key={c}>{c}</option>)}</select></div>
        <div><label htmlFor="style">Style (one word: technical, workwear...)</label><input id="style" name="style" defaultValue={p?.style} /></div>
        <div><label htmlFor="size">Size (M, 32, 43...)</label><input id="size" name="size" defaultValue={p?.size} /></div>
        <div><label htmlFor="grade">Condition grade</label><select id="grade" name="grade" defaultValue={p?.grade || "Very good"}>{GRADES.map((c) => <option key={c}>{c}</option>)}</select></div>
        <div><label htmlFor="drop">Drop</label><select id="drop" name="drop" defaultValue={p?.drop_id ?? ""}><option value="">none</option>{state.drops.map((d) => <option key={d.id} value={d.id}>{d.name}</option>)}</select></div>
        <div><label htmlFor="price">Price in euros</label><input id="price" name="price" inputMode="decimal" defaultValue={p ? (p.price_cents / 100).toFixed(2) : ""} required /></div>
        <div><label htmlFor="cost">What you paid for it, in euros (never shown to buyers)</label><input id="cost" name="cost" inputMode="decimal" defaultValue={p ? (p.buy_cost_cents / 100).toFixed(2) : ""} /></div>
        <div className="wide"><label htmlFor="measurements">Measurements, one per line as "Label: value"</label><textarea id="measurements" name="measurements" rows={4} defaultValue={p?.measurements.map((m) => `${m.label}: ${m.value}`).join("\n")} placeholder={"Chest (pit to pit): 56 cm\nLength (back): 68 cm"} /></div>
        <div className="wide"><label htmlFor="description">Condition notes</label><textarea id="description" name="description" rows={3} defaultValue={p?.description} /></div>
        <div className="wide"><label htmlFor="checks">Authenticity checks done, one per line</label><textarea id="checks" name="checks" rows={4} defaultValue={p?.checks.join("\n")} placeholder={"Neck label checked\nProduct code verified"} /></div>
        {p && (p.status === "draft" || p.status === "available") && <div className="wide"><label><input type="checkbox" name="listed" defaultChecked={p.status === "available"} style={{ width: "auto", marginRight: 8 }} />Listed in the shop (unticked = hidden draft)</label></div>}
        {p && p.status !== "draft" && p.status !== "available" && <p className="wide quiet">State: {p.status}. Set by checkout.</p>}
        <div className="wide"><button>{p ? "Save" : "Create draft"}</button></div>
      </form>

      {p && (
        <>
          <h2 id="photos">Photos</h2>
          <div className="thumbs">{p.photos.map((u) => (
            <figure key={u}><img src={u} alt="" /><form action={removeImage}><input type="hidden" name="id" value={p.id} /><input type="hidden" name="url" value={u} /><button className="ghost" style={{ padding: "2px 6px", marginTop: 4 }}>Remove</button></form></figure>
          ))}</div>
          <h3>Add gallery photos</h3>
          <PhotoUploader productId={p.id} kind="photo" />

          <h2>Flaws</h2>
          <p className="quiet">Every flaw gets its own close-up and a name. If there are none, the shop says "No flaws found".</p>
          <div className="thumbs" style={{ marginTop: 10 }}>{p.flaws.map((f) => (
            <figure key={f.url}><img src={f.url} alt="" />{f.name}<form action={removeImage}><input type="hidden" name="id" value={p.id} /><input type="hidden" name="url" value={f.url} /><button className="ghost" style={{ padding: "2px 6px", marginTop: 4 }}>Remove</button></form></figure>
          ))}</div>
          <h3>Add a flaw</h3>
          <PhotoUploader productId={p.id} kind="flaw" />

          <h2 id="spin">360 spin</h2>
          <h3>Shooting guide</h3>
          <ul className="guide">
            <li>{SHOP.recommendedSpinAngles} photos, one every 15 degrees. Mark the floor, or count turns of the hanger.</li>
            <li>Jacket on a hanger or mannequin, zipped, sleeves hanging the same way in every photo.</li>
            <li>Same distance for every photo. Phone on a tripod or a stack of books, at chest height of the jacket. Turn the jacket, not the phone.</li>
            <li>Same light for every photo. Daylight from a window behind you, or two lamps. No flash, and lock exposure if your phone can.</li>
            <li>A plain wall or sheet behind it, in a different tone from the jacket. Leave space around the whole jacket.</li>
            <li>Keep the phone's file names (IMG_0001, IMG_0002...). They give the rotation order.</li>
            <li>Fewer than {SHOP.minSpinAngles} usable photos means no spin: the piece gets a normal gallery and we tell you how many are missing. Angles are never made up.</li>
          </ul>
          <SpinUploader productId={p.id} />
          {r && (
            <>
              <h3>Last run</h3>
              <p className={r.ok ? undefined : "bad"}>{r.message}</p>
              <p className="quiet">Order from {r.sortedBy === "filename" ? "file names" : "visual similarity (file names had no usable numbers); check the direction below"}. Cut-out: {r.cutout === "plain-background" ? "plain background" : r.cutout === "model" ? "outline model (busy background); check the edges" : "mixed methods; check the edges"}.</p>
              {r.frames.some((f) => !f.usable) && <ul className="guide" style={{ marginTop: 8 }}>{r.frames.filter((f) => !f.usable).map((f) => <li key={f.name} className="bad">{f.name}: {f.reason}</li>)}</ul>}
            </>
          )}
          {p.spin && (
            <>
              <h3>{p.spin.frames.length} frames. {p.spin.approved ? "Live in the shop." : "Not live yet: check every frame, then approve."}</h3>
              <div className="thumbs">{p.spin.frames.map((u, i) => (
                <figure key={u}><img src={u} alt={`Frame ${i + 1}`} loading="lazy" />{i + 1}
                  <form action={spinAction} style={{ display: "flex", gap: 4, marginTop: 4 }}><input type="hidden" name="id" value={p.id} /><input type="hidden" name="i" value={i} />
                    <button className="ghost" name="act" value="left" style={{ padding: "2px 6px" }} title="Move one earlier">←</button>
                    <button className="ghost" name="act" value="first" style={{ padding: "2px 6px" }} title="Start the spin here">1st</button></form>
                </figure>
              ))}</div>
              <form action={spinAction} className="rowf" style={{ marginTop: 14 }}><input type="hidden" name="id" value={p.id} />
                {p.spin.approved ? <button name="act" value="hide" className="ghost">Take off the shop</button> : <button name="act" value="approve">Approve and show in shop</button>}
                <button name="act" value="reverse" className="ghost">Reverse direction</button>
                <button name="act" value="remove" className="ghost">Delete spin</button>
              </form>
            </>
          )}

          <h2>Wear it with (preview)</h2>
          <p className="quiet">What the rail shows for this piece, and why. Rules live in lib/matching-rules.ts.</p>
          <table style={{ marginTop: 8 }}><tbody>{matches.map((m) => <tr key={m.piece.id}><td>{m.piece.name}</td><td className="num">{m.score}</td><td className="quiet">{m.reasons.join(", ")}</td></tr>)}</tbody></table>

          <form action={deletePiece} style={{ marginTop: 48 }}><input type="hidden" name="id" value={p.id} /><button className="ghost">Delete this piece</button></form>
        </>
      )}
    </main>
  );
}
