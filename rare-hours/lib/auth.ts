import crypto from "node:crypto";
import { cookies } from "next/headers";

const COOKIE = "rh_admin";

// One shared admin password from the environment. Locally (no Vercel) it defaults to "rarehours".
function password(): string | null {
  if (process.env.ADMIN_PASSWORD) return process.env.ADMIN_PASSWORD;
  return process.env.VERCEL ? null : "rarehours";
}
function secret(): string {
  return process.env.SESSION_SECRET || `rh:${password() ?? "locked"}`;
}
function sign(value: string): string {
  return crypto.createHmac("sha256", secret()).update(value).digest("hex");
}
export function adminConfigured(): boolean { return password() !== null; }

export async function isAdmin(): Promise<boolean> {
  const c = (await cookies()).get(COOKIE)?.value;
  if (!c || !adminConfigured()) return false;
  const [exp, sig] = c.split(".");
  if (!exp || !sig || Number(exp) < Date.now()) return false;
  const good = sign(exp);
  return sig.length === good.length && crypto.timingSafeEqual(Buffer.from(sig), Buffer.from(good));
}

export async function requireAdmin(): Promise<void> {
  if (!(await isAdmin())) throw new Error("Not signed in");
}

export async function login(attempt: string): Promise<boolean> {
  const pw = password();
  if (!pw) return false;
  const a = crypto.createHash("sha256").update(attempt).digest(), b = crypto.createHash("sha256").update(pw).digest();
  if (!crypto.timingSafeEqual(a, b)) return false;
  const exp = String(Date.now() + 14 * 24 * 3600 * 1000);
  (await cookies()).set(COOKIE, `${exp}.${sign(exp)}`, { httpOnly: true, sameSite: "lax", secure: !!process.env.VERCEL, path: "/", maxAge: 14 * 24 * 3600 });
  return true;
}

export async function logout(): Promise<void> { (await cookies()).delete(COOKIE); }
