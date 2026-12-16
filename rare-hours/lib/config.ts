// Shop settings the owners tune. Money is in euro cents.
export const SHOP = {
  name: "Rare Hours",
  currency: "EUR",
  timeZone: "Europe/Amsterdam",
  // TO CONFIRM BY RARE HOURS: what a buyer pays for tracked shipping inside the Netherlands.
  shippingChargeCents: 695,
  // How long a piece stays locked for one buyer once they start paying. Longer than an iDEAL session (15 min).
  checkoutHoldMinutes: 20,
  // A spin needs at least this many usable angles. Below it the piece gets a normal gallery.
  minSpinAngles: 8,
  recommendedSpinAngles: 24,
};

export const CATEGORIES = ["jacket", "knit", "tee", "trousers", "shoes", "accessory"] as const;
export const SEASONS = ["winter", "spring", "summer", "autumn", "all"] as const;
export const GRADES = ["New with tags", "Excellent", "Very good", "Good", "Worn"] as const;

export function euro(cents: number): string {
  return new Intl.NumberFormat("en-NL", { style: "currency", currency: "EUR", minimumFractionDigits: cents % 100 ? 2 : 0 }).format(cents / 100);
}

export function doorTime(d: Date): string {
  return new Intl.DateTimeFormat("en-GB", { timeZone: SHOP.timeZone, weekday: "long", day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" }).format(d);
}

export function siteUrl(): string {
  if (process.env.SITE_URL) return process.env.SITE_URL.replace(/\/$/, "");
  if (process.env.VERCEL_URL) return `https://${process.env.VERCEL_URL}`;
  return "http://localhost:3000";
}
