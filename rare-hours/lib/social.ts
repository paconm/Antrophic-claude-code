import { q } from "./db";

// The shop's own TikTok and Instagram accounts. Set in the admin; nothing is shown until a handle is saved.
export type Social = { instagram: string; tiktok: string };
const clean = (v: string) => { const m = v.trim().replace(/^https?:\/\/(www\.)?(instagram|tiktok)\.com\//i, "").replace(/^@/, "").replace(/[/?#].*$/, ""); return /^[A-Za-z0-9._]{1,30}$/.test(m) ? m : ""; };

export async function getSocial(): Promise<Social> {
  const rows = await q<{ key: string; value: string }>("SELECT key, value FROM settings WHERE key IN ('instagram','tiktok')");
  const v = (k: string) => clean(rows.find((r) => r.key === k)?.value ?? "");
  return { instagram: v("instagram"), tiktok: v("tiktok") };
}
export async function saveSocial(s: Social): Promise<void> {
  for (const [k, val] of [["instagram", clean(s.instagram)], ["tiktok", clean(s.tiktok)]])
    await q("INSERT INTO settings (key, value) VALUES ($1,$2) ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value", [k, val]);
}
export const socialLinks = (s: Social) => [
  ...(s.instagram ? [{ name: "Instagram", url: `https://www.instagram.com/${s.instagram}/` }] : []),
  ...(s.tiktok ? [{ name: "TikTok", url: `https://www.tiktok.com/@${s.tiktok}` }] : []),
];
