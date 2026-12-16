import fs from "node:fs/promises";
import { localPath } from "@/lib/storage";

// Serves locally stored uploads (.data/media). On Vercel, files live in Blob storage and this is unused.
const TYPES: Record<string, string> = { webp: "image/webp", jpg: "image/jpeg", jpeg: "image/jpeg", png: "image/png" };
export async function GET(_: Request, ctx: { params: Promise<{ path: string[] }> }) {
  const key = (await ctx.params).path.join("/");
  try {
    const data = await fs.readFile(localPath(key));
    return new Response(new Uint8Array(data), { headers: { "Content-Type": TYPES[key.split(".").pop()!.toLowerCase()] ?? "application/octet-stream", "Cache-Control": "public, max-age=31536000, immutable" } });
  } catch { return new Response("Not found", { status: 404 }); }
}
