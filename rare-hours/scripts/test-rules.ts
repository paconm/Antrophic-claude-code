// Quick check of the "wear it with" rules against the seed pieces:  npm run test:rules
import { rankMatches } from "../lib/matching-rules";
import { SEED_PIECES } from "../lib/seed";
const pieces = SEED_PIECES.map((p) => ({ ...p, brand: "Test" }));
const avail = (p: (typeof pieces)[number]) => (p.status === "sold" ? "sold" : p.drop === 2 ? "future" : "open") as any;
let failed = 0;
for (const cur of pieces.filter((p) => p.category === "jacket")) {
  const r = rankMatches(cur, pieces, avail);
  console.log(`\n${cur.slug} (${cur.colour}, ${cur.season}, ${cur.size})`);
  for (const m of r) console.log(`  ${String(m.score).padStart(3)}  ${m.piece.slug.padEnd(18)} ${avail(m.piece).padEnd(7)} ${m.reasons.join(", ")}`);
  if (r.some((m) => m.piece.status === "sold")) { console.error("FAIL: a sold piece was recommended"); failed++; }
  if (r.some((m) => m.piece.slug === cur.slug)) { console.error("FAIL: a piece recommended itself"); failed++; }
  if (r[0] && r[0].piece.category === "jacket") { console.error("FAIL: first match is not a complementary category"); failed++; }
  if (!r.some((m) => avail(m.piece) === "future")) { console.error("FAIL: no future-drop piece in the rail"); failed++; }
}
console.log(failed ? `\n${failed} check(s) failed` : "\nAll rule checks passed");
process.exit(failed ? 1 : 0);
