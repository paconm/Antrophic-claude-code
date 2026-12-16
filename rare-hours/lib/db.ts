import { SCHEMA } from "./schema";
import { seedIfEmpty } from "./seed";

// One tiny query function over two engines:
// - DATABASE_URL set: hosted Postgres (Neon) through node-postgres.
// - not set: PGlite, a Postgres that runs in-process and stores to .data/, for local work.
type Runner = { query: (text: string, params?: unknown[]) => Promise<{ rows: any[] }>; exec: (text: string) => Promise<unknown> };

const g = globalThis as unknown as { __rhDb?: Promise<Runner> };

async function connect(): Promise<Runner> {
  let runner: Runner;
  const url = process.env.DATABASE_URL || process.env.POSTGRES_URL;
  if (url) {
    const { Pool } = await import("pg");
    const pool = new Pool({ connectionString: url, max: 3, ssl: /localhost|127\.0\.0\.1/.test(url) ? undefined : { rejectUnauthorized: true } });
    runner = { query: (t, p) => pool.query(t, p as any[]), exec: (t) => pool.query(t) };
  } else {
    if (process.env.VERCEL) throw new Error("DATABASE_URL is not set. Connect Neon in the Vercel Storage tab.");
    const { PGlite } = await import("@electric-sql/pglite");
    const fs = await import("node:fs");
    fs.mkdirSync(".data", { recursive: true });
    const db = new PGlite(process.env.RH_PGLITE_DIR || ".data/pg");
    runner = { query: (t, p) => db.query(t, p as any[]), exec: (t) => db.exec(t) };
  }
  await runner.exec(SCHEMA);
  await seedIfEmpty((t, p) => runner.query(t, p).then((r) => r.rows));
  return runner;
}

export async function q<T = any>(text: string, params: unknown[] = []): Promise<T[]> {
  if (!g.__rhDb) g.__rhDb = connect().catch((e) => { g.__rhDb = undefined; throw e; });
  const db = await g.__rhDb;
  return (await db.query(text, params)).rows as T[];
}

export async function one<T = any>(text: string, params: unknown[] = []): Promise<T | null> {
  return (await q<T>(text, params))[0] ?? null;
}
