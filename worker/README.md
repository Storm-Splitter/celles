# celles-api

Cloudflare Worker for the Celles vacation planner. Stores the planning in **Cloudflare D1** (database `celles`, binding `DB`) and guards it with a shared-password login that returns an HMAC-signed bearer token.

Migrated from Supabase in December 2026: the Supabase free tier paused the project after a week of inactivity and needed a heartbeat. D1 has no such pause.

## Endpoints

| Method | Path | Auth | Purpose |
|---|---|---|---|
| `POST` | `/api/login` | – | Validates name + shared password, returns bearer token. |
| `GET`  | `/api/planning?jaar=YYYY` | Bearer | List planning rows for a year. |
| `POST` | `/api/planning` | Bearer | Writes a `planning_historie` row and upserts `planning` in one D1 batch (transaction). |
| `GET`  | `/api/historie` | Bearer | Last 60 history rows. |
| `GET`  | `/api/health` | – | Liveness probe (does not touch the DB). |

Body for `POST /api/planning`:
```json
{ "jaar": 2026, "week": 17, "current": {wie,status,bijz,opmerking}, "next": {wie,status,bijz,opmerking} }
```

## Setup

Wrangler must be logged in to the **proton** Cloudflare account (`npx wrangler whoami`), not PKW.

```powershell
cd "C:\Claude\Repos Prive\celles\worker"
npx wrangler deploy
```

Schema lives in `schema.sql`; apply to a fresh database with
`npx wrangler d1 execute celles --remote --file schema.sql`.

### Secrets

```powershell
node scripts/hash-password.mjs 'wachtwoord'   # → npx wrangler secret put APP_PASSWORD_HASH
node scripts/gen-secret.mjs                   # → npx wrangler secret put SESSION_SECRET
```

`APP_PASSWORD_HASH` is PBKDF2 with 100k iterations — Workers cap PBKDF2 at 100k, don't raise it.

### Querying the data

```powershell
npx wrangler d1 execute celles --remote --command "select * from planning where jaar = 2027"
npx wrangler d1 export celles --remote --output backup.sql   # full backup
```

## Local dev

Create `worker/.dev.vars` (gitignored) with `APP_PASSWORD_HASH` and `SESSION_SECRET`, fill a local DB with `--local --file schema.sql`, then `npx wrangler dev`.
