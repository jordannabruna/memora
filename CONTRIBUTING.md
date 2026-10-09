# Contributing to Memora

This document covers the day-to-day workflow: how a story turns into a merged, deployed change. For product decisions, stack, and architecture, see [`CLAUDE.md`](CLAUDE.md) and `docs/kickoff.md`. For local setup and running the app, see [`README.md`](README.md).

## Workflow

Work happens one Shortcut story at a time, each a vertical slice with its acceptance criteria written as tasks. A story only moves to Done once every task is checked and the behavior has been confirmed working in production.

- **One branch per story**, named `sc-N/slug` (e.g. `sc-81/login-com-google`) — the story id plus a short slug, no username prefix even though Shortcut's own suggested branch name includes one.
- **No feature flags.** A story ships complete or it doesn't ship.
- **No long-lived branches.** A branch lives as long as its story is in progress.
- **Parallel work** on independent stories runs in separate branches, preferably via separate `git worktree` checkouts, rather than switching branches in place.
- **On finishing a story**, update its status in Shortcut and in `docs/sprints.md` (once that file exists — it's referenced by the workflow but not yet created in this repo).

## Commits

[Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/), written in English, with the Shortcut story id at the end:

```
feat(auth): create user on first google login [sc-81]
```

- Allowed types come from `@commitlint/config-conventional`: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert`.
- Scope is free text (e.g. `auth`, `config`, `assets`, `lint`, `commits`) — there's no fixed scope list.
- The `[sc-N]` suffix is this project's own convention on top of Conventional Commits, not something commitlint enforces by itself.
- Validation happens locally, at commit time, via a Husky `commit-msg` hook that runs commitlint — not just in CI. `bin/setup` installs the hook automatically (it runs `npm install`, which triggers Husky's `prepare` script).

The enforced format lives in `commitlint.config.js`; this file is the narrative version of the same rule.

## `main` is protected

Merging requires a pull request with four green GitHub Actions checks (`.github/workflows/ci.yml`), and the rule applies to admins too:

- `lint` — RuboCop, erb_lint, bundler-audit, importmap's vulnerability audit, Brakeman
- `test` — the RSpec suite, against PostgreSQL
- `docker` — the production `Dockerfile` builds (nothing is pushed)
- `commitlint` — every commit in the PR follows Conventional Commits

`bin/ci` is the local equivalent of `lint` + `test`; run it before pushing. Every merge to `main` deploys to production on Render — there's no staging gate.

## Deploying (Render)

One-time setup, entirely in the Render dashboard — nothing here is versioned as a `render.yaml` (see `docs/kickoff.md` §12: free tier by default, minimal moving parts):

1. **Postgres**, free plan, default region. The Solid Stack needs four physical databases (`primary`, `cache`, `queue`, `cable` — see `config/database.yml`), but the free plan gives you one instance. Open the `psql` session Render's dashboard offers and create the other three inside it:
   ```sql
   CREATE DATABASE memora_production_cache;
   CREATE DATABASE memora_production_queue;
   CREATE DATABASE memora_production_cable;
   ```
2. **Web service**, Git-backed, Docker runtime, pointing at this repo's `main`. Same region as the Postgres instance (the Internal Database URL only works within a region).
3. **Environment variables**, taken from the Postgres instance's Internal Database URL (swap only the database name at the end of each):
   - `SECRET_KEY_BASE` — generate with `bin/rails secret`
   - `DATABASE_URL`, `CACHE_DATABASE_URL`, `QUEUE_DATABASE_URL`, `CABLE_DATABASE_URL` — one per database created in step 1. A full connection URL overrides every field it specifies (see `.env.example`), so `MEMORA_DATABASE_PASSWORD` isn't needed on Render. The four must end in different database names: pointed at the same database, `db:prepare` finds it already initialized and never loads the Solid Stack tables, and the first enqueued job fails with `relation "solid_queue_jobs" does not exist`.
   - `SOLID_QUEUE_IN_PUMA=1` — runs the Solid Queue supervisor inside Puma (`config/puma.rb`), since the free plan has no separate worker service. Without it jobs are enqueued and never run: no file analysis, no purge of deleted files from the bucket.
   - `RAILS_LOG_LEVEL` (optional, defaults to `info`)
   - No `RAILS_MASTER_KEY` — this project doesn't use Rails credentials.
4. **Health check path**: `/up` (Settings → Health Checks). It touches the database, not just the boot state.
5. **Auto-deploy**: On Commit. Migrations run at boot (`bin/docker-entrypoint`, unchanged) rather than in a pre-deploy command, because pre-deploy commands require a paid plan.

Two free-plan realities to plan around, not bugs: the web service spins down after 15 minutes idle (first request after that is slow), and the free Postgres instance expires 30 days after creation (14-day grace period) — recreate it before then, migrating data first if anything worth keeping has accumulated.

## Mobile-first

Every screen is built and reviewed at 375px width first; every epic's success criterion is validated on a phone. Touch targets should be visibly larger than the element itself, especially for stickers.

## Component convention

UI that repeats (a memory card, a photo thumbnail, a category chip, an empty state) is a ViewComponent, not a partial with loose local variables. The shape, set by `CardComponent` (sc-23) and followed by every component after it:

- Component code in `app/components`, class name suffixed `Component` (e.g. `MemoryCardComponent`).
- A matching Lookbook preview, so the component can be built and reviewed isolated from the page it lives on, including at mobile viewport. Lookbook is available in development; it's meant to also run in production restricted to internal users once auth exists (Epic 66) — not implemented yet (`docs/kickoff.md` §16).
- A spec alongside the component, in `spec/components`.

## Spec structure

Tests follow a pyramid, per `docs/kickoff.md` §14:

- **Base:** model, PORO, and component specs — the bulk of the suite.
- **Middle:** request specs.
- **Top:** system specs, reserved for the flows each epic's success criterion actually describes — not a system spec per feature.

Across the suite as a whole, cover the happy path, user error (missing field, file over 15MB, more than 10 photos, non-image file), and application error (S3 failure, vips failure, invalid OAuth callback) — each at whichever layer actually exercises it, not duplicated at every layer. Every resource needs a cross-user isolation test — accessing another user's resource returns 404. Every deletion needs a zero-residue test — no orphaned blob or row left behind. OAuth is tested against OmniAuth's mock, never a real Google call. There's no numeric coverage target.
