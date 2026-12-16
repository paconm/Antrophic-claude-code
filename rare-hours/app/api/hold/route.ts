import { one } from "@/lib/db";
import { addHold } from "@/lib/holds";

export async function POST(req: Request) {
  const body = await req.json().catch(() => ({}));
  let productId = 0;
  if (typeof body.slug === "string") {
    const p = await one<{ id: number }>("SELECT id FROM products WHERE slug=$1 AND status <> 'draft'", [body.slug]);
    if (!p) return Response.json({ ok: false }, { status: 404 });
    productId = p.id;
  }
  const ok = await addHold(String(body.contact ?? ""), productId);
  return Response.json({ ok }, { status: ok ? 200 : 400 });
}
