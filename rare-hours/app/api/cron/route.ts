import { q } from "@/lib/db";
import { runPendingJobs } from "@/lib/jobs";
import { sendDropReminders } from "@/lib/holds";
import { settle, syncPayment } from "@/lib/checkout";
import { SHOP } from "@/lib/config";
import { isAdmin } from "@/lib/auth";

export const maxDuration = 300;

// Daily housekeeping (see vercel.json): unfinished photo jobs, drop reminders, stale checkouts.
export async function GET(req: Request) {
  const secret = process.env.CRON_SECRET;
  const allowed = secret ? req.headers.get("authorization") === `Bearer ${secret}` : !process.env.VERCEL;
  if (!allowed && !(await isAdmin())) return new Response("Unauthorized", { status: 401 });
  const stale = await q<{ token: string; mollie_id: string | null }>(`SELECT token, mollie_id FROM orders WHERE status='pending' AND created_at < now() - ($1 || ' minutes')::interval`, [String(SHOP.checkoutHoldMinutes + 5)]);
  for (const o of stale) {
    try { if (o.mollie_id) await syncPayment(o.mollie_id); else await settle(o.token, "expired"); } catch (e) { console.error(e); }
  }
  return Response.json({ jobs: await runPendingJobs(), reminders: await sendDropReminders(), staleCheckouts: stale.length });
}
