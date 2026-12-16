"use server";
import { redirect } from "next/navigation";
import { revalidatePath } from "next/cache";
import { q, one } from "@/lib/db";
import { login, logout, requireAdmin } from "@/lib/auth";
import { fromInput } from "@/lib/time";
import { sendDropReminders } from "@/lib/holds";
import type { Product } from "@/lib/types";
import { saveOffers } from "@/lib/offers";
import { saveSocial } from "@/lib/social";

const s = (f: FormData, k: string) => String(f.get(k) ?? "").trim();
const cents = (v: string) => (v === "" ? null : Math.round(parseFloat(v.replace(",", ".")) * 100));

export async function loginAction(f: FormData) { redirect((await login(s(f, "password"))) ? "/admin" : "/admin?wrong=1"); }
export async function logoutAction() { await logout(); redirect("/admin"); }

export async function saveDrop(f: FormData) {
  await requireAdmin();
  const opens = fromInput(s(f, "opens")), closes = fromInput(s(f, "closes")), name = s(f, "name") || "Drop", id = Number(s(f, "id"));
  if (!opens || !closes || closes <= opens) redirect("/admin?msg=" + encodeURIComponent("A drop needs an opening time and a later closing time."));
  if (id) await q("UPDATE drops SET name=$1, opens_at=$2, closes_at=$3 WHERE id=$4", [name, opens, closes, id]);
  else await q("INSERT INTO drops (name, opens_at, closes_at) VALUES ($1,$2,$3)", [name, opens, closes]);
  revalidatePath("/admin"); redirect("/admin?msg=" + encodeURIComponent("Drop saved."));
}
export async function deleteDrop(f: FormData) {
  await requireAdmin();
  const id = Number(s(f, "id"));
  const used = await one("SELECT 1 FROM products WHERE drop_id=$1 LIMIT 1", [id]);
  if (used) redirect("/admin?msg=" + encodeURIComponent("Move its pieces to another drop first."));
  await q("DELETE FROM drops WHERE id=$1", [id]); redirect("/admin");
}

export async function savePiece(f: FormData) {
  await requireAdmin();
  const id = Number(s(f, "id"));
  const name = s(f, "name") || "Untitled piece";
  const slug = (s(f, "slug") || name).toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") || `piece-${Date.now()}`;
  const measurements = s(f, "measurements").split("\n").map((l) => l.split(":")).filter((p) => p.length >= 2 && p[0].trim()).map(([a, ...b]) => ({ label: a.trim(), value: b.join(":").trim() }));
  const checks = s(f, "checks").split("\n").map((l) => l.trim()).filter(Boolean);
  const vals = [slug, name, s(f, "brand"), s(f, "category"), s(f, "colour").toLowerCase(), s(f, "season"), s(f, "style").toLowerCase(), s(f, "size"),
    JSON.stringify(measurements), s(f, "grade"), s(f, "description"), JSON.stringify(checks), cents(s(f, "price")) ?? 0, cents(s(f, "cost")) ?? 0, Number(s(f, "drop")) || null];
  const listed = s(f, "listed") === "on";
  let pid = id;
  try {
    if (id) {
      // Only draft <-> available can be changed by hand. Reserved and sold belong to checkout.
      await q(`UPDATE products SET slug=$1,name=$2,brand=$3,category=$4,colour=$5,season=$6,style=$7,size=$8,measurements=$9::jsonb,grade=$10,description=$11,checks=$12::jsonb,price_cents=$13,buy_cost_cents=$14,drop_id=$15,
        status = CASE WHEN status IN ('draft','available') THEN $17 ELSE status END WHERE id=$16`, [...vals, id, listed ? "available" : "draft"]);
    } else {
      pid = (await one<{ id: number }>(`INSERT INTO products (slug,name,brand,category,colour,season,style,size,measurements,grade,description,checks,price_cents,buy_cost_cents,drop_id,status)
        VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9::jsonb,$10,$11,$12::jsonb,$13,$14,$15,'draft') RETURNING id`, vals))!.id;
    }
  } catch { redirect(`/admin/pieces/${id || "new"}?msg=` + encodeURIComponent("That web address (slug) is already used by another piece.")); }
  redirect(`/admin/pieces/${pid}?msg=` + encodeURIComponent("Saved."));
}

export async function deletePiece(f: FormData) {
  await requireAdmin();
  const id = Number(s(f, "id"));
  if (await one("SELECT 1 FROM orders WHERE product_id=$1 LIMIT 1", [id])) redirect(`/admin/pieces/${id}?msg=` + encodeURIComponent("This piece has orders and cannot be deleted."));
  await q("DELETE FROM products WHERE id=$1", [id]); redirect("/admin");
}

export async function spinAction(f: FormData) {
  await requireAdmin();
  const id = Number(s(f, "id")), act = s(f, "act");
  const p = await one<Product>("SELECT * FROM products WHERE id=$1", [id]);
  if (p?.spin) {
    const spin = { ...p.spin };
    if (act === "approve") spin.approved = true;
    if (act === "hide") spin.approved = false;
    if (act === "reverse") spin.frames = [spin.frames[0], ...spin.frames.slice(1).reverse()]; // same start, opposite direction
    const i = Number(s(f, "i"));
    if (act === "left" && i > 0) [spin.frames[i - 1], spin.frames[i]] = [spin.frames[i], spin.frames[i - 1]];
    if (act === "first") spin.frames = [...spin.frames.slice(i), ...spin.frames.slice(0, i)]; // start the spin on this angle
    if (act === "remove") await q("UPDATE products SET spin=NULL, spin_report=NULL WHERE id=$1", [id]);
    else await q("UPDATE products SET spin=$1::jsonb WHERE id=$2", [JSON.stringify(spin), id]);
  }
  redirect(`/admin/pieces/${id}#spin`);
}

export async function removeImage(f: FormData) {
  await requireAdmin();
  const id = Number(s(f, "id")), url = s(f, "url");
  const p = await one<Product>("SELECT * FROM products WHERE id=$1", [id]);
  if (p) await q("UPDATE products SET photos=$1::jsonb, flaws=$2::jsonb WHERE id=$3", [JSON.stringify(p.photos.filter((u) => u !== url)), JSON.stringify(p.flaws.filter((x) => x.url !== url)), id]);
  redirect(`/admin/pieces/${id}#photos`);
}

export async function saveOrderCosts(f: FormData) {
  await requireAdmin();
  await q("UPDATE orders SET fee_cents=$1, shipping_cost_cents=$2 WHERE id=$3", [cents(s(f, "fee")), cents(s(f, "ship")), Number(s(f, "id"))]);
  redirect("/admin#profit");
}

export async function remindAction() {
  await requireAdmin();
  const n = await sendDropReminders();
  redirect("/admin?msg=" + encodeURIComponent(n ? `${n} reminder${n > 1 ? "s" : ""} written to the outbox.` : "Nothing to send: no drop is open or opening within 24 hours, or everyone has been told."));
}

export async function saveOffersAction(f: FormData) {
  await requireAdmin();
  const pct = (k: string) => Math.max(0, Math.min(50, Math.round(Number(s(f, k).replace(",", ".")) || 0)));
  await saveOffers({ bundlePercent: pct("bundle"), codePercent: pct("percent"), code: s(f, "code").toUpperCase().replace(/[^A-Z0-9]/g, "").slice(0, 20) });
  revalidatePath("/", "layout");
  redirect("/admin?msg=" + encodeURIComponent("Offers saved.") + "#offers");
}

export async function saveSocialAction(f: FormData) {
  await requireAdmin();
  await saveSocial({ instagram: s(f, "instagram"), tiktok: s(f, "tiktok") });
  revalidatePath("/", "layout");
  redirect("/admin?msg=" + encodeURIComponent("Handles saved. A handle that is not valid is left empty.") + "#social");
}
