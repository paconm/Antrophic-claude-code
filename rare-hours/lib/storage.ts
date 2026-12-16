import fs from "node:fs/promises";
import path from "node:path";

// Files go to Vercel Blob when its token is present, otherwise to .data/media (served by /media/...).
const LOCAL_DIR = path.join(process.cwd(), ".data", "media");

export async function putFile(key: string, data: Buffer, contentType: string): Promise<string> {
  const clean = key.replace(/[^a-zA-Z0-9._/-]/g, "_").replace(/\.\.+/g, ".");
  if (process.env.BLOB_READ_WRITE_TOKEN) {
    const { put } = await import("@vercel/blob");
    const r = await put(clean, data, { access: "public", contentType, addRandomSuffix: false, allowOverwrite: true });
    return r.url;
  }
  if (process.env.VERCEL) throw new Error("BLOB_READ_WRITE_TOKEN is not set. Create a Blob store in the Vercel Storage tab.");
  const file = path.join(LOCAL_DIR, clean);
  await fs.mkdir(path.dirname(file), { recursive: true });
  await fs.writeFile(file, data);
  return `/media/${clean}`;
}

export async function readFile(url: string): Promise<Buffer> {
  if (url.startsWith("/media/")) return fs.readFile(localPath(url.slice("/media/".length)));
  if (url.startsWith("/")) return fs.readFile(path.join(process.cwd(), "public", path.normalize(url)));
  const r = await fetch(url);
  if (!r.ok) throw new Error(`Could not read ${url}: ${r.status}`);
  return Buffer.from(await r.arrayBuffer());
}

export function localPath(key: string): string {
  const file = path.normalize(path.join(LOCAL_DIR, key));
  if (!file.startsWith(LOCAL_DIR)) throw new Error("Bad path");
  return file;
}
