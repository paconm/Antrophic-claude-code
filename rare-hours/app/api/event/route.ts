import { q } from "@/lib/db";

// Anonymous funnel counts: what happened and on which piece. No cookies, no visitor ids, no IP addresses stored.
const NAMES = new Set(["home_view", "film_end", "drop_view", "piece_view", "spin_open", "rail_tap", "checkout_view"]);
export async function POST(req: Request) {
  const b = await req.json().catch(() => ({}));
  if (!NAMES.has(b.name)) return new Response(null, { status: 400 });
  if (/bot|crawl|spider|preview|headless/i.test(req.headers.get("user-agent") ?? "")) return new Response(null, { status: 204 });
  await q("INSERT INTO events (name, slug, src) VALUES ($1, $2, $3)", [b.name, String(b.slug ?? "").slice(0, 80), b.src === "tiktok" || b.src === "instagram" ? b.src : ""]);
  return new Response(null, { status: 204 });
}
