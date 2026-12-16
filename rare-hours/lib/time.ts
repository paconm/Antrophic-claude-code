import { SHOP } from "./config";

// Admin date fields are typed and shown in Amsterdam time, stored as exact instants.
export function toInput(d: Date): string {
  return new Intl.DateTimeFormat("sv-SE", { timeZone: SHOP.timeZone, year: "numeric", month: "2-digit", day: "2-digit", hour: "2-digit", minute: "2-digit" }).format(d).replace(" ", "T");
}
export function fromInput(v: string): Date | null {
  if (!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}/.test(v)) return null;
  const asUtc = new Date(v.slice(0, 16) + ":00Z");
  // Find the instant whose Amsterdam wall-clock reading equals the typed value (handles summer time).
  let t = asUtc.getTime();
  for (let i = 0; i < 3; i++) t -= new Date(toInput(new Date(t)) + ":00Z").getTime() - asUtc.getTime();
  return new Date(t);
}
