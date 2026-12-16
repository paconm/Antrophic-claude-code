// TEST DATA ONLY. Runs once, when the products table is empty. Every image is a plain placeholder frame
// made by scripts/make-placeholders.ts: no brand, shop or web photos. Delete these pieces in the admin
// once real stock is in.
type Run = (text: string, params?: unknown[]) => Promise<any[]>;

const spin = (slug: string, n: number) => ({
  frames: Array.from({ length: n }, (_, i) => `/seed/${slug}/spin/${String(i + 1).padStart(2, "0")}.webp`),
  poster: `/seed/${slug}/spin/poster.webp`, approved: true,
});
const stills = (slug: string, n: number) => Array.from({ length: n }, (_, i) => `/seed/${slug}/still-${String(i + 1).padStart(2, "0")}.webp`);
// The example clip changes its lighting halfway, so only part of the turn passed the pipeline checks.
const PUFFER_FRAMES = 17;
const checks = ["Placeholder: label checked", "Placeholder: product code verified", "Placeholder: badge and stitching inspected"];
const jacketMeasures = [{ label: "Chest (pit to pit)", value: "56 cm" }, { label: "Length (back)", value: "68 cm" }, { label: "Sleeve", value: "65 cm" }];

export const SEED_PIECES = [
  // Jackets 01 and 02 use AI-generated example footage (see example-footage/ and the README), cut into frames and
  // run through the real 360 pipeline. They are not real items. Delete them before the shop goes live.
  { slug: "test-jacket-01", name: "Example overshirt", category: "jacket", colour: "navy", season: "autumn", style: "workwear", size: "L",
    price: 28000, cost: 12000, drop: 1, status: "available", grade: "Very good", measurements: jacketMeasures,
    photos: ["/seed/test-jacket-01/spin/poster.webp", "/seed/test-jacket-01/spin/07.webp", "/seed/test-jacket-01/spin/13.webp", "/seed/test-jacket-01/spin/19.webp"], spin: spin("test-jacket-01", 24),
    flaws: [{ name: "Placeholder flaw: small pull on hem", url: "/seed/flaw-02.webp" }, { name: "Placeholder flaw: fading at collar", url: "/seed/flaw-03.webp" }] },
  { slug: "test-jacket-02", name: "Example puffer", category: "jacket", colour: "black", season: "winter", style: "technical", size: "M",
    price: 42000, cost: 21000, drop: 1, status: "available", grade: "Excellent", measurements: jacketMeasures,
    photos: ["/seed/test-jacket-02/spin/poster.webp", "/seed/test-jacket-02/spin/09.webp", "/seed/test-jacket-02/spin/16.webp"], spin: spin("test-jacket-02", PUFFER_FRAMES),
    flaws: [{ name: "Placeholder flaw: light mark on left cuff", url: "/seed/flaw-01.webp" }] },
  { slug: "test-jacket-03", name: "Test jacket 03", category: "jacket", colour: "olive", season: "autumn", style: "military", size: "M",
    price: 19500, cost: 8000, drop: 1, status: "available", grade: "Good", measurements: jacketMeasures,
    photos: stills("test-jacket-03", 6), spin: null, flaws: [] }, // only 6 angles: shows the gallery fallback
  { slug: "test-trousers-01", name: "Test trousers 01", category: "trousers", colour: "grey", season: "all", style: "technical", size: "32",
    price: 14000, cost: 6000, drop: 1, status: "available", grade: "Very good", measurements: [{ label: "Waist", value: "42 cm" }, { label: "Inseam", value: "78 cm" }],
    photos: ["/seed/test-trousers-01.webp"], spin: null, flaws: [] },
  { slug: "test-knit-01", name: "Test knit 01", category: "knit", colour: "cream", season: "winter", style: "technical", size: "M",
    price: 16500, cost: 7000, drop: 1, status: "available", grade: "Excellent", measurements: [{ label: "Chest (pit to pit)", value: "54 cm" }],
    photos: ["/seed/test-knit-01.webp"], spin: null, flaws: [] },
  { slug: "test-knit-02", name: "Test knit 02", category: "knit", colour: "black", season: "winter", style: "technical", size: "M",
    price: 15000, cost: 6500, drop: 1, status: "sold", grade: "Very good", measurements: [],
    photos: ["/seed/test-knit-02.webp"], spin: null, flaws: [] }, // sold: stays visible, never recommended
  { slug: "test-shoes-01", name: "Test shoes 01", category: "shoes", colour: "white", season: "all", style: "minimal", size: "43",
    price: 21000, cost: 9000, drop: 2, status: "available", grade: "Very good", measurements: [],
    photos: ["/seed/test-shoes-01.webp"], spin: null, flaws: [] }, // in the future drop
  { slug: "test-trousers-02", name: "Test trousers 02", category: "trousers", colour: "black", season: "winter", style: "workwear", size: "33",
    price: 12500, cost: 5000, drop: 2, status: "available", grade: "Good", measurements: [],
    photos: ["/seed/test-trousers-02.webp"], spin: null, flaws: [] },
];

export async function seedIfEmpty(run: Run): Promise<void> {
  const [{ n }] = await run("SELECT count(*)::int AS n FROM products");
  if (n > 0) return;
  const [{ d }] = await run("SELECT count(*)::int AS d FROM drops");
  if (d === 0) {
    // Real clock: the test drop opens now for 14 days; the next one opens 21 days from now. Edit both in the admin.
    await run("INSERT INTO drops (id, name, opens_at, closes_at) VALUES (1, 'Test drop', now(), now() + interval '14 days'), (2, 'Next test drop', now() + interval '21 days', now() + interval '23 days') ON CONFLICT DO NOTHING");
    await run("SELECT setval(pg_get_serial_sequence('drops','id'), 2)");
  }
  // TEST OFFERS so the buttons can be judged. Set your own numbers (or 0 to switch off) in the admin.
  await run("INSERT INTO settings (key, value) VALUES ('bundle_percent','10'), ('code_percent','5'), ('code','FIRSTHOUR') ON CONFLICT DO NOTHING");
  for (const p of SEED_PIECES) {
    await run(
      `INSERT INTO products (slug,name,brand,category,colour,season,style,size,measurements,grade,description,checks,price_cents,buy_cost_cents,drop_id,status,photos,flaws,spin)
       VALUES ($1,$2,'Test',$3,$4,$5,$6,$7,$8::jsonb,$9,$10,$11::jsonb,$12,$13,$14,$15,$16::jsonb,$17::jsonb,$18::jsonb) ON CONFLICT (slug) DO NOTHING`,
      [p.slug, p.name, p.category, p.colour, p.season, p.style, p.size, JSON.stringify(p.measurements), p.grade,
        p.slug === "test-jacket-01" || p.slug === "test-jacket-02" ? "Example piece. The pictures are AI-generated example footage to show the look of the shop; this is not a real item." : "Placeholder piece for judging the layout. Replace with the real description.", JSON.stringify(checks), p.price, p.cost, p.drop, p.status,
        JSON.stringify(p.photos), JSON.stringify(p.flaws), p.spin ? JSON.stringify(p.spin) : null],
    );
  }
}
