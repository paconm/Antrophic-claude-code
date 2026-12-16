import { q, one } from "./db";
import { putFile, readFile } from "./storage";
import { processSpin } from "./spin/pipeline";
import type { Product } from "./types";

// Background job: turns uploaded photos into a spin (or a gallery, when there are too few angles).
// It is started after the upload response is sent, and the daily cron picks up anything left behind.
export async function runJob(id: number): Promise<void> {
  const job = await one<{ id: number; product_id: number; input: { name: string; url: string }[] }>(
    "UPDATE jobs SET status='running', updated_at=now() WHERE id=$1 AND (status='queued' OR (status='running' AND updated_at < now() - interval '10 minutes')) RETURNING *", [id]);
  if (!job) return;
  try {
    const photos = [];
    for (const f of job.input) photos.push({ name: f.name, data: await readFile(f.url) });
    const result = await processSpin(photos);
    const base = `products/${job.product_id}/spin-${job.id}`;
    const product = (await one<Product>("SELECT * FROM products WHERE id=$1", [job.product_id]))!;
    const kept = product.photos.filter((u) => !u.includes("/spin-")); // drop stills from earlier runs
    if (result.report.ok) {
      const frames: string[] = [];
      for (let i = 0; i < result.frames.length; i++) frames.push(await putFile(`${base}/${String(i + 1).padStart(2, "0")}.webp`, result.frames[i], "image/webp"));
      const poster = await putFile(`${base}/poster.webp`, result.poster!, "image/webp");
      // Not shown to buyers until one of you approves it in the admin.
      await q("UPDATE products SET spin=$1::jsonb, spin_report=$2::jsonb, photos=$3::jsonb WHERE id=$4",
        [JSON.stringify({ frames, poster, approved: false }), JSON.stringify(result.report), JSON.stringify(kept.length ? kept : [poster]), job.product_id]);
    } else {
      const stills: string[] = [];
      for (let i = 0; i < result.stills.length; i++) stills.push(await putFile(`${base}/still-${String(i + 1).padStart(2, "0")}.webp`, result.stills[i], "image/webp"));
      await q("UPDATE products SET spin=NULL, spin_report=$1::jsonb, photos=$2::jsonb WHERE id=$3",
        [JSON.stringify(result.report), JSON.stringify([...kept, ...stills]), job.product_id]);
    }
    await q("UPDATE jobs SET status='done', report=$1::jsonb, updated_at=now() WHERE id=$2", [JSON.stringify(result.report), job.id]);
  } catch (e) {
    console.error("Spin job failed", e);
    await q("UPDATE jobs SET status='failed', error=$1, updated_at=now() WHERE id=$2", [String((e as Error).message ?? e), job.id]);
  }
}

export async function runPendingJobs(): Promise<number> {
  const rows = await q<{ id: number }>("SELECT id FROM jobs WHERE status='queued' OR (status='running' AND updated_at < now() - interval '10 minutes') ORDER BY id LIMIT 3");
  for (const r of rows) await runJob(r.id);
  return rows.length;
}
