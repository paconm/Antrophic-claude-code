import { after } from "next/server";
import { isAdmin } from "@/lib/auth";
import { one } from "@/lib/db";
import { runJob } from "@/lib/jobs";

export const maxDuration = 300;

// Queues the 360 job and answers at once; the processing runs after the response has been sent.
export async function POST(req: Request) {
  if (!(await isAdmin())) return new Response("Unauthorized", { status: 401 });
  const { productId, files } = await req.json();
  if (!productId || !Array.isArray(files) || !files.length || files.length > 72) return new Response("Bad request", { status: 400 });
  const input = files.map((f: any) => ({ name: String(f.name), url: String(f.url) }));
  const job = (await one<{ id: number }>("INSERT INTO jobs (product_id, input) VALUES ($1, $2::jsonb) RETURNING id", [productId, JSON.stringify(input)]))!;
  after(() => runJob(job.id));
  return Response.json({ jobId: job.id });
}

export async function GET(req: Request) {
  if (!(await isAdmin())) return new Response("Unauthorized", { status: 401 });
  const id = Number(new URL(req.url).searchParams.get("job"));
  const job = await one("SELECT id, status, report, error FROM jobs WHERE id=$1", [id]);
  return job ? Response.json(job) : new Response("Not found", { status: 404 });
}
