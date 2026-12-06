-- Celles D1 schema (gemigreerd van Supabase, december 2026)
-- Toepassen: npx wrangler d1 execute celles --remote --file schema.sql

CREATE TABLE IF NOT EXISTS planning (
  id        INTEGER PRIMARY KEY,
  jaar      INTEGER NOT NULL,
  week      INTEGER NOT NULL,
  wie       TEXT DEFAULT '',
  status    TEXT DEFAULT '',
  bijz      TEXT DEFAULT '',
  opmerking TEXT DEFAULT '',
  UNIQUE (jaar, week)
);

CREATE TABLE IF NOT EXISTS planning_historie (
  id              INTEGER PRIMARY KEY,
  gewijzigd_op    TEXT DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
  gewijzigd_door  TEXT DEFAULT '',
  jaar            INTEGER,
  week            INTEGER,
  wie_oud         TEXT,
  wie_nieuw       TEXT,
  status_oud      TEXT,
  status_nieuw    TEXT,
  bijz_oud        TEXT,
  bijz_nieuw      TEXT,
  opmerking_oud   TEXT,
  opmerking_nieuw TEXT
);

CREATE INDEX IF NOT EXISTS idx_historie_op ON planning_historie (gewijzigd_op);
