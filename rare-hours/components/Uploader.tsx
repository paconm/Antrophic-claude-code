"use client";
import { useRef, useState } from "react";
import { useRouter } from "next/navigation";

// Shrinks a large phone photo in the browser (longest side 2400 px) so each upload stays small and fast.
// The pixels are the photo's own; nothing is generated.
async function shrink(file: File): Promise<File> {
  if (file.size < 3_500_000) return file;
  const bmp = await createImageBitmap(file, { imageOrientation: "from-image" });
  const k = Math.min(1, 2400 / Math.max(bmp.width, bmp.height));
  const c = document.createElement("canvas"); c.width = Math.round(bmp.width * k); c.height = Math.round(bmp.height * k);
  c.getContext("2d")!.drawImage(bmp, 0, 0, c.width, c.height);
  const blob: Blob = await new Promise((res) => c.toBlob((b) => res(b!), "image/jpeg", 0.9));
  return new File([blob], file.name.replace(/\.[^.]+$/, "") + ".jpg", { type: "image/jpeg" });
}

async function send(file: File, productId: number, kind: string, extra: Record<string, string> = {}) {
  const fd = new FormData();
  fd.set("file", await shrink(file)); fd.set("productId", String(productId)); fd.set("kind", kind);
  for (const [k, v] of Object.entries(extra)) fd.set(k, v);
  const r = await fetch("/api/admin/upload", { method: "POST", body: fd });
  if (!r.ok) throw new Error(`${file.name}: ${await r.text()}`);
  return (await r.json()) as { url: string; name: string };
}

export function PhotoUploader({ productId, kind }: { productId: number; kind: "photo" | "flaw" }) {
  const router = useRouter(), input = useRef<HTMLInputElement>(null);
  const [name, setName] = useState(""), [msg, setMsg] = useState("");
  async function go() {
    const files = [...(input.current?.files ?? [])];
    if (!files.length) return setMsg("Choose a photo first.");
    if (kind === "flaw" && !name.trim()) return setMsg("Name the flaw, for example: small mark on left cuff.");
    setMsg("Uploading...");
    try { for (const f of files) await send(f, productId, kind, { name }); setMsg(""); setName(""); input.current!.value = ""; router.refresh(); }
    catch (e) { setMsg(String((e as Error).message)); }
  }
  return (
    <div className="rowf">
      {kind === "flaw" && <div><label htmlFor="flawname">What and where</label><input id="flawname" value={name} onChange={(e) => setName(e.target.value)} placeholder="Small mark on left cuff" /></div>}
      <div><label htmlFor={`file-${kind}`}>{kind === "flaw" ? "Close-up photo" : "Photos"}</label><input id={`file-${kind}`} ref={input} type="file" accept="image/jpeg,image/png,image/webp" multiple={kind === "photo"} /></div>
      <button type="button" onClick={go}>Upload</button>
      {msg && <p role="status" style={{ flexBasis: "100%" }}>{msg}</p>}
    </div>
  );
}

// The 360 drop zone: upload every photo, start the background job, poll until it reports back.
export function SpinUploader({ productId }: { productId: number }) {
  const router = useRouter(), input = useRef<HTMLInputElement>(null);
  const [msg, setMsg] = useState(""), [busy, setBusy] = useState(false);
  async function go(list: FileList | null) {
    const files = [...(list ?? [])].filter((f) => f.type.startsWith("image/"));
    if (!files.length) return;
    setBusy(true);
    try {
      const batch = Date.now().toString(36), sent = [];
      for (let i = 0; i < files.length; i++) { setMsg(`Uploading ${i + 1} of ${files.length}...`); const r = await send(files[i], productId, "raw", { batch }); sent.push({ name: files[i].name, url: r.url }); }
      setMsg("Processing: sorting, cutting out, centring, evening the light...");
      const { jobId } = await (await fetch("/api/admin/spin", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ productId, files: sent }) })).json();
      for (;;) {
        await new Promise((r) => setTimeout(r, 2500));
        const j = await (await fetch(`/api/admin/spin?job=${jobId}`)).json();
        if (j.status === "done") { setMsg(j.report.message); break; }
        if (j.status === "failed") { setMsg(`Processing failed: ${j.error}`); break; }
      }
      router.refresh();
    } catch (e) { setMsg(String((e as Error).message)); }
    setBusy(false);
  }
  return (
    <div onDragOver={(e) => e.preventDefault()} onDrop={(e) => { e.preventDefault(); if (!busy) go(e.dataTransfer.files); }}
      style={{ border: "1px dashed #55524d", padding: 22, marginTop: 10 }}>
      <label htmlFor="spinfiles">Drop all photos of this piece here, or choose them</label>
      <input id="spinfiles" ref={input} type="file" accept="image/jpeg,image/png,image/webp" multiple disabled={busy} onChange={(e) => go(e.target.files)} />
      {msg && <p role="status" style={{ marginTop: 10 }}>{msg}</p>}
    </div>
  );
}
