# Celles — project context

Personal/family vacation-planner at **www.celles.nl** for three couples — Fons & Simone, Paul & Merlijn, Wouter & Rinske — sharing a holiday house in Celles. Low-stakes, ~3 active users, intentionally simple.

**Not PKW.** Cloudflare account is `woutervandenacker@proton.me` (account ID `c7c4ce83d5375f757050952093be5ba6`). Do NOT use the `wouter@pkw.nl` Cloudflare or any PKW Supabase project for celles work.

## The year-cycle workflow (drives every UX decision)

This is **non-obvious** from reading the code:

1. **End of each year**: Wouter manually pre-assigns every week of the next year to one of the three couples. After this, every week has a `wie` filled in.
2. **During the year**: each couple sets status per week:
   - `ZEKER` = we will use it
   - `MISSCHIEN` = maybe
   - `GEEN GEBRUIK` = we won't go → **releases the week for someone else**
   - (empty) = still undecided

So the question "is the house free?" really means **"which weeks are released or unassigned?"** — NOT "which weeks have no `wie`". The whole UX is built around that.

## "Beschikbaar" — the load-bearing concept

A week is **Beschikbaar** iff: not in the past AND (`status === 'GEEN GEBRUIK'` OR `!wie`).

- `isAvail(w)` in `index.html` is the single source of truth.
- Stats card, filter chip, banner, and row styling all derive from this.
- DB value stays `GEEN GEBRUIK`. Display label was renamed to "Beschikbaar" (calendar pill, legenda, edit modal). Data unchanged.

## UX decisions worth remembering

The users are older couples: **large text (≥12px everywhere, day numbers 19px), 48px buttons with words, status always spelled out in words** — never rely on colour alone. Redesigned December 2026.

- **One visual channel per meaning** (the core of the design):
  - **Colour = wie** (the week's bar): oranje F&S, blauw P&M, groen W&R. Tokens `--f/--p/--w` (+ `-tint`, `-soft`, `-ink`).
  - **Fill = hoe zeker**: solid = ZEKER, diagonal stripes = MISSCHIEN, light tint = no status yet.
  - **Vrij** has its own colour (paars, dashed border, `--vrij*`) so a free week never looks like a couple's.
  - **Schoolvakantie** = strips *above* the days (per day, not per week), **one per region**: amber = midden (W&R), teal = zuid. Name under the week number, with "midden"/"zuid" when the regions differ that week. Data: `SCHOOLVAKANTIES[regio][jaar]`. **Feestdag** = red circle on the day. **Vandaag** = ring + black week number.
- **"Wij willen deze week"** on free weeks opens the edit modal pre-filled with the logged-in couple + ZEKER; the user still confirms with Opslaan.
- **Past weeks hidden** in the current year, but **fully shown** for past years. Driven by `isPast(w)` which respects `YEAR`. `YEAR` defaults to the current year.
- **Holiday/vacation lookups use the day's own year** (`feestdag(d)`, `vacatieOpDag(d)`), so week 53 / week 1 across New Year show correctly. Add next year's `FEESTDAGEN` / `SCHOOLVAKANTIES` (midden + zuid, rijksoverheid.nl) each autumn.
- **`bijz` filtered against feestdagen**: a typed "HEMELVAARTSDAG" that is already shown per-day is suppressed. Data unchanged; display only.
- **Stat cards at the bottom** (vrij + per couple), clickable to filter. Family filter/count excludes weeks that couple released.
- Design mock-up: claude.ai artifact "Celles planning — kleurvoorstel".

## Scoping rules

- Default to **low rigor** — over-engineering this app is wasted effort. 3 users, no compliance, no SLAs.
- Single static `index.html` + a thin Cloudflare Worker. **Don't propose framework rewrites** (React, Nuxt, etc.) — the simplicity is the point.

## Infra

- **Frontend**: GitHub repo `Storm-Splitter/celles`, GitHub Pages with CNAME `www.celles.nl`. Single-file `index.html`.
- **API**: Cloudflare Worker `celles-api` at `https://celles-api.vandenacker.workers.dev`. Source in `worker/`. Workers.dev subdomain: `vandenacker`.
- **Database**: Cloudflare **D1** database `celles` (id `90088f58-1225-4a75-a73e-69d602b50144`, region WEUR), binding `DB`. Tables `planning` (unique `jaar,week`) and `planning_historie`; schema in `worker/schema.sql`. Only the worker can reach it.
  - Migrated from Supabase on 2026-12-06 because the free tier paused after ~7 days of inactivity and the GitHub heartbeat kept getting disabled. D1 doesn't pause: **no heartbeat needed**, don't add one back.
  - Old Supabase project `jnnbawgcztqafrwfvpsm` kept for a few weeks as a read-only backup, then to be deleted by Wouter.
- **Wrangler login**: must be the proton account (`npx wrangler whoami`). The same machine is also used for PKW (`wouter@pkw.nl`), so check before every deploy.

### Worker secrets (Wrangler)
- `APP_PASSWORD_HASH` — PBKDF2-100k. **Workers cap iterations at 100k; do NOT raise.** Format `iter:saltB64:hashB64`.
- `SESSION_SECRET` — HMAC-SHA256 key, 32 random bytes base64.

### Worker env vars (`wrangler.toml [vars]`)
- `ALLOWED_ORIGINS` — includes `localhost:8000` for local previews; harmless in prod.
- `SESSION_TTL_DAYS=30`.

### Endpoints
- `POST /api/login` — `{name, password}` → `{token, name, exp}`
- `GET /api/planning?jaar=YYYY` — bearer-gated
- `POST /api/planning` — bearer-gated; body `{jaar, week, current, next}`; atomically writes historie + upserts planning
- `GET /api/historie` — bearer-gated
- `GET /api/health` — public

### Common commands
```powershell
cd "C:\Claude\Repos Prive\celles\worker"
npx wrangler deploy
npx wrangler secret put NAME            # interactive
node scripts/hash-password.mjs '<pwd>'  # produces APP_PASSWORD_HASH
node scripts/gen-secret.mjs             # produces SESSION_SECRET
npx wrangler d1 execute celles --remote --command "select ..."   # query/patch data directly
npx wrangler d1 export celles --remote --output backup.sql        # backup
```

Bulk data changes (e.g. the yearly pre-assignment) can go straight into D1 with SQL, but then they don't show in the app's Geschiedenis. Add matching `planning_historie` rows if that matters.

Local preview: `python -m http.server 8000` in repo root → `http://localhost:8000/`.

GitHub repo is owned by the `Storm-Splitter` gh account; `gh` usually runs as `Wouter-PKW` (read-only here), so switch accounts for admin actions.

## Working with Wouter

When SaaS setup gets multi-step (Supabase, Cloudflare, etc.) and per-click instructions start piling up, **offer to do it via Management API with a Personal Access Token** rather than walking him through dashboard clicks. He chose this path explicitly when first offered. Tell him upfront he can revoke the token after — that lowers the ask.
