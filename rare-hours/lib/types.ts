export type Measurement = { label: string; value: string };
export type Flaw = { name: string; url: string };
export type Spin = { frames: string[]; poster: string; approved: boolean };
export type FrameReport = { name: string; usable: boolean; reason?: string; order?: number };
export type SpinReport = {
  ok: boolean; usable: number; needed: number; total: number;
  sortedBy: "filename" | "visual"; cutout: "plain-background" | "model" | "mixed";
  frames: FrameReport[]; message: string;
};
export type Product = {
  id: number; slug: string; name: string; brand: string; category: string; colour: string; season: string;
  style: string; size: string; measurements: Measurement[]; grade: string; description: string; checks: string[];
  price_cents: number; buy_cost_cents: number; drop_id: number | null; status: "draft" | "available" | "reserved" | "sold";
  reserved_until: Date | null; reserved_order: number | null; photos: string[]; flaws: Flaw[];
  spin: Spin | null; spin_report: SpinReport | null; created_at: Date;
};
export type Drop = { id: number; name: string; opens_at: Date; closes_at: Date };
export type Order = {
  id: number; token: string; product_id: number; email: string; name: string; address: string; postcode: string;
  city: string; country: string; price_cents: number; shipping_charge_cents: number; shipping_cost_cents: number | null;
  fee_cents: number | null; status: "pending" | "paid" | "failed" | "expired" | "refunded"; mollie_id: string | null;
  test: boolean; created_at: Date; paid_at: Date | null; extra_product_id: number | null; discount_cents: number; discount_label: string;
};
