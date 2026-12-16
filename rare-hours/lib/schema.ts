// Idempotent schema. Runs once per server start (see db.ts), so a fresh Neon database needs no manual step.
export const SCHEMA = `
CREATE TABLE IF NOT EXISTS drops (
  id SERIAL PRIMARY KEY,
  name TEXT NOT NULL,
  opens_at TIMESTAMPTZ NOT NULL,
  closes_at TIMESTAMPTZ NOT NULL
);
CREATE TABLE IF NOT EXISTS products (
  id SERIAL PRIMARY KEY,
  slug TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  brand TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL DEFAULT 'jacket',
  colour TEXT NOT NULL DEFAULT '',
  season TEXT NOT NULL DEFAULT 'all',
  style TEXT NOT NULL DEFAULT '',
  size TEXT NOT NULL DEFAULT '',
  measurements JSONB NOT NULL DEFAULT '[]',
  grade TEXT NOT NULL DEFAULT '',
  description TEXT NOT NULL DEFAULT '',
  checks JSONB NOT NULL DEFAULT '[]',
  price_cents INTEGER NOT NULL DEFAULT 0,
  buy_cost_cents INTEGER NOT NULL DEFAULT 0,
  drop_id INTEGER,
  status TEXT NOT NULL DEFAULT 'draft',
  reserved_until TIMESTAMPTZ,
  reserved_order INTEGER,
  photos JSONB NOT NULL DEFAULT '[]',
  flaws JSONB NOT NULL DEFAULT '[]',
  spin JSONB,
  spin_report JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS orders (
  id SERIAL PRIMARY KEY,
  token TEXT UNIQUE NOT NULL,
  product_id INTEGER NOT NULL,
  email TEXT NOT NULL,
  name TEXT NOT NULL,
  address TEXT NOT NULL,
  postcode TEXT NOT NULL,
  city TEXT NOT NULL,
  country TEXT NOT NULL DEFAULT 'NL',
  price_cents INTEGER NOT NULL,
  shipping_charge_cents INTEGER NOT NULL DEFAULT 0,
  shipping_cost_cents INTEGER,
  fee_cents INTEGER,
  status TEXT NOT NULL DEFAULT 'pending',
  mollie_id TEXT,
  test BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  paid_at TIMESTAMPTZ
);
CREATE TABLE IF NOT EXISTS holds (
  id SERIAL PRIMARY KEY,
  contact TEXT NOT NULL,
  kind TEXT NOT NULL,
  product_id INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  notified_at TIMESTAMPTZ,
  UNIQUE (contact, product_id)
);
CREATE TABLE IF NOT EXISTS jobs (
  id SERIAL PRIMARY KEY,
  product_id INTEGER NOT NULL,
  status TEXT NOT NULL DEFAULT 'queued',
  input JSONB NOT NULL,
  report JSONB,
  error TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
ALTER TABLE orders ADD COLUMN IF NOT EXISTS extra_product_id INTEGER;
ALTER TABLE orders ADD COLUMN IF NOT EXISTS discount_cents INTEGER NOT NULL DEFAULT 0;
ALTER TABLE orders ADD COLUMN IF NOT EXISTS discount_label TEXT NOT NULL DEFAULT '';
CREATE TABLE IF NOT EXISTS settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS events (
  id SERIAL PRIMARY KEY,
  name TEXT NOT NULL,
  slug TEXT NOT NULL DEFAULT '',
  at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS events_at ON events (at);
ALTER TABLE events ADD COLUMN IF NOT EXISTS src TEXT NOT NULL DEFAULT '';
CREATE TABLE IF NOT EXISTS emails (
  id SERIAL PRIMARY KEY,
  recipient TEXT NOT NULL,
  subject TEXT NOT NULL,
  body TEXT NOT NULL,
  sent BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
`;
