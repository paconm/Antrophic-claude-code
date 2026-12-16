import { q } from "./db";
import type { Drop, Product } from "./types";
import type { Availability } from "./matching-rules";

// All drop logic runs on the server clock. Nothing here is decorative: no fake timers.
export type DropState = { now: Date; current: Drop | null; next: Drop | null; drops: Drop[] };

export async function dropState(): Promise<DropState> {
  const drops = await q<Drop>("SELECT * FROM drops ORDER BY opens_at");
  const now = new Date();
  const current = drops.find((d) => d.opens_at <= now && d.closes_at > now) ?? null;
  const next = drops.find((d) => d.opens_at > now) ?? null;
  return { now, current, next, drops };
}

export function availability(p: Pick<Product, "status" | "drop_id" | "reserved_until">, s: DropState): Availability {
  if (p.status === "sold") return "sold";
  const drop = s.drops.find((d) => d.id === p.drop_id);
  if (!drop || drop.closes_at <= s.now) return "closed";
  if (drop.opens_at > s.now) return "future";
  if (p.status === "reserved" && p.reserved_until && p.reserved_until > s.now) return "held";
  return "open";
}

export function dropOf(p: Pick<Product, "drop_id">, s: DropState): Drop | null {
  return s.drops.find((d) => d.id === p.drop_id) ?? null;
}
