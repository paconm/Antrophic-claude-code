import crypto from "node:crypto";
import { isAdmin } from "@/lib/auth";
import { q } from "@/lib/db";
import { putFile } from "@/lib/storage";

// One file per request (the browser shrinks large photos first, see components/Uploader.tsx).
// kind: "raw" = a spin source photo, "photo" = gallery photo, "flaw" = named flaw photo.
export async function POST(req: Request) {
  if (!(await isAdmin())) return new Response("Unauthorized", { status: 401 });
  const form = await req.formData();
  const file = form.get("file"), productId = Number(form.get("productId")), kind = String(form.get("kind"));
  if (!(file instanceof File) || !productId || !["raw", "photo", "flaw"].includes(kind)) return new Response("Bad request", { status: 400 });
  if (!/^image\/(jpeg|png|webp)$/.test(file.type)) return new Response("Only JPEG, PNG or WebP photos", { status: 415 });
  const ext = file.type.split("/")[1].replace("jpeg", "jpg");
  const id = crypto.randomBytes(6).toString("hex");
  const batch = String(form.get("batch") ?? "x").replace(/[^a-z0-9]/gi, "").slice(0, 16);
  const key = kind === "raw" ? `products/${productId}/raw-${batch}/${id}-${file.name}` : `products/${productId}/${kind}-${id}.${ext}`;
  const url = await putFile(key, Buffer.from(await file.arrayBuffer()), file.type);
  if (kind === "photo") await q("UPDATE products SET photos = photos || $1::jsonb WHERE id=$2", [JSON.stringify([url]), productId]);
  if (kind === "flaw") await q("UPDATE products SET flaws = flaws || $1::jsonb WHERE id=$2", [JSON.stringify([{ name: String(form.get("name") ?? "").slice(0, 140) || "Unnamed flaw", url }]), productId]);
  return Response.json({ url, name: file.name });
}
