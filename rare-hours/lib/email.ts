import { q } from "./db";

// Every email is written to the outbox table (visible in the admin). It is also sent through Resend
// when RESEND_API_KEY and EMAIL_FROM are set.
export async function sendEmail(to: string, subject: string, body: string): Promise<boolean> {
  let sent = false;
  const key = process.env.RESEND_API_KEY, from = process.env.EMAIL_FROM;
  if (key && from) {
    try {
      const r = await fetch("https://api.resend.com/emails", {
        method: "POST", headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
        body: JSON.stringify({ from, to: [to], subject, text: body }),
      });
      sent = r.ok;
      if (!r.ok) console.error("Email not sent:", r.status, await r.text());
    } catch (e) { console.error("Email not sent:", e); }
  }
  await q("INSERT INTO emails (recipient, subject, body, sent) VALUES ($1,$2,$3,$4)", [to, subject, body, sent]);
  return sent;
}
