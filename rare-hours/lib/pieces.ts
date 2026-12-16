import { q, one } from "./db";
import { dropState, availability, dropOf, type DropState } from "./drops";
import { rankMatches, type Availability } from "./matching-rules";
import { doorTime } from "./config";
import type { Product } from "./types";

export type RailItem = {
  id: number; slug: string; name: string; brand: string; size: string; priceCents: number; image: string;
  availability: Availability; doorTime: string | null; frames: string[] | null; reasons: string[];
};

export const publicSpin = (p: Product) => (p.spin && p.spin.approved && p.spin.frames.length ? p.spin : null);

export async function listPieces(): Promise<{ pieces: Product[]; state: DropState }> {
  const [pieces, state] = await Promise.all([q<Product>("SELECT * FROM products WHERE status <> 'draft' ORDER BY (status='sold'), id"), dropState()]);
  return { pieces, state };
}

export async function getPiece(slug: string) {
  const piece = await one<Product>("SELECT * FROM products WHERE slug=$1 AND status <> 'draft'", [slug]);
  if (!piece) return null;
  const { pieces, state } = await listPieces();
  const rail: RailItem[] = rankMatches(piece, pieces, (p) => availability(p, state)).map(({ piece: p, reasons }) => {
    const a = availability(p, state), d = dropOf(p, state);
    return {
      id: p.id, slug: p.slug, name: p.name, brand: p.brand, size: p.size, priceCents: p.price_cents,
      image: publicSpin(p)?.poster ?? p.photos[0] ?? "", availability: a,
      doorTime: a === "future" && d ? doorTime(d.opens_at) : null, frames: publicSpin(p)?.frames ?? null, reasons,
    };
  });
  return { piece, state, rail, availability: availability(piece, state), drop: dropOf(piece, state) };
}
