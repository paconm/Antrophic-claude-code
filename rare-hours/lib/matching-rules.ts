// "WEAR IT WITH" RULES. This is the only file to edit to tune recommendations.
// A candidate's score is the sum of the weights below. Higher scores come first.
// Sold pieces and drafts are never recommended, whatever they score.

export const RULES = {
  // How many pieces the rail shows.
  limit: 8,

  // Points per rule, in order of importance.
  weights: {
    complementaryCategory: 50, // jacket with trousers, knit, shoes
    compatibleColour: 20,
    sameSeason: 15,
    similarSize: 10,
    sameStyle: 6,
    sameBrand: 3,
    buyableNow: 4, // small nudge: a piece you can buy today before one from a future drop
  },

  // What goes with what. Left: the piece being viewed. Right: categories that complete the outfit, best first.
  complements: {
    jacket: ["trousers", "knit", "shoes", "tee", "accessory"],
    knit: ["jacket", "trousers", "shoes", "accessory"],
    tee: ["jacket", "trousers", "shoes", "accessory"],
    trousers: ["jacket", "knit", "shoes", "tee"],
    shoes: ["trousers", "jacket", "knit"],
    accessory: ["jacket", "knit", "tee"],
  } as Record<string, string[]>,

  // Colours that go with everything.
  neutrals: ["black", "white", "grey", "cream", "navy", "beige"],

  // Extra pairs that work, beyond the neutrals. Either direction counts.
  colourPairs: [
    ["olive", "brown"], ["olive", "orange"], ["navy", "brown"], ["blue", "brown"],
    ["green", "brown"], ["red", "blue"], ["burgundy", "olive"], ["orange", "blue"],
  ],

  // Sizes are only compared inside one family; a jacket size says nothing about a shoe size.
  sizeFamilies: {
    tops: { categories: ["jacket", "knit", "tee"], order: ["XS", "S", "M", "L", "XL", "XXL"] },
    trousers: { categories: ["trousers"], order: ["28", "29", "30", "31", "32", "33", "34", "36", "38"] },
    shoes: { categories: ["shoes"], order: ["39", "40", "41", "42", "43", "44", "45", "46"] },
  } as Record<string, { categories: string[]; order: string[] }>,

  // A top in M usually goes with these trouser waists, and so on. Used across families.
  sizeBridges: {
    XS: ["28", "29"], S: ["29", "30", "31"], M: ["31", "32", "33"], L: ["33", "34"], XL: ["34", "36"], XXL: ["36", "38"],
  } as Record<string, string[]>,
};

export type Taggable = {
  slug: string; category: string; colour: string; season: string; style: string; brand: string; size: string;
  status: string;
};
export type Availability = "open" | "held" | "future" | "closed" | "sold";
export type Ranked<T> = { piece: T; score: number; reasons: string[] };

const lc = (s: string) => s.trim().toLowerCase();

export function coloursMatch(a: string, b: string): boolean {
  const x = lc(a), y = lc(b);
  if (!x || !y) return false;
  if (RULES.neutrals.includes(x) || RULES.neutrals.includes(y)) return true;
  if (x === y) return true;
  return RULES.colourPairs.some(([p, r]) => (p === x && r === y) || (p === y && r === x));
}

export function sizesMatch(a: Taggable, b: Taggable): boolean {
  const sa = a.size.trim().toUpperCase(), sb = b.size.trim().toUpperCase();
  if (!sa || !sb) return false;
  for (const fam of Object.values(RULES.sizeFamilies)) {
    if (fam.categories.includes(a.category) && fam.categories.includes(b.category)) {
      const i = fam.order.indexOf(sa), j = fam.order.indexOf(sb);
      return i >= 0 && j >= 0 && Math.abs(i - j) <= 1; // same size or one step away
    }
  }
  return (RULES.sizeBridges[sa] ?? []).includes(sb) || (RULES.sizeBridges[sb] ?? []).includes(sa);
}

export function rankMatches<T extends Taggable>(current: Taggable, candidates: T[], availability: (p: T) => Availability): Ranked<T>[] {
  const w = RULES.weights;
  const wanted = RULES.complements[current.category] ?? [];
  const out: Ranked<T>[] = [];
  for (const piece of candidates) {
    if (piece.slug === current.slug) continue;
    const avail = availability(piece);
    if (avail === "sold" || piece.status === "sold" || piece.status === "draft") continue; // never recommend sold pieces
    let score = 0;
    const reasons: string[] = [];
    const rank = wanted.indexOf(piece.category);
    if (rank >= 0) { score += w.complementaryCategory - rank * 4; reasons.push(`${piece.category} goes with ${current.category}`); }
    if (coloursMatch(current.colour, piece.colour)) { score += w.compatibleColour; reasons.push("colours work together"); }
    if (current.season === piece.season || current.season === "all" || piece.season === "all") { score += w.sameSeason; reasons.push("same season"); }
    if (sizesMatch(current, piece)) { score += w.similarSize; reasons.push("similar size"); }
    if (lc(current.style) && lc(current.style) === lc(piece.style)) { score += w.sameStyle; reasons.push("same style"); }
    if (lc(current.brand) && lc(current.brand) === lc(piece.brand)) { score += w.sameBrand; reasons.push("same brand"); }
    if (avail === "open") score += w.buyableNow;
    if (rank < 0 && score < w.compatibleColour + w.sameSeason) continue; // same-category pieces need a good reason
    out.push({ piece, score, reasons });
  }
  return out.sort((a, b) => b.score - a.score || a.piece.slug.localeCompare(b.piece.slug)).slice(0, RULES.limit);
}
