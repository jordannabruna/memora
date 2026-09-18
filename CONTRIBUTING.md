# Contributing to Memora

This document covers the day-to-day workflow: how a story turns into a merged, deployed change. For product decisions, stack, and architecture, see [`CLAUDE.md`](CLAUDE.md) and `docs/kickoff.md`. For local setup and running the app, see [`README.md`](README.md).

## Workflow

Work happens one Shortcut story at a time, each a vertical slice with its acceptance criteria written as tasks. A story only moves to Done once every task is checked and the behavior has been confirmed working in production.

- **One branch per story**, named from the story id (Shortcut generates the branch name).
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
