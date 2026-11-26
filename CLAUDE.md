# CLAUDE.md

Operational summary for Claude Code sessions working on Memora. This is a derived, condensed view — `docs/kickoff.md` (in Portuguese) is the source of truth for anything not covered here, including the full product roadmap, the domain model, and the reasoning behind each decision below.

## What Memora is

A web app for storing and curating personal memories as photo albums: title, date, location, category, photos, and a visual presentation (grid, adjustments, stickers). Full context: `docs/kickoff.md`.

## Source precedence

When something is unclear or two sources disagree, resolve in this order:

1. Stories and epics in Shortcut (workspace `memora`) — the detail of each delivery
2. `docs/kickoff.md` — decisions that cut across the whole product
3. `docs/diagrama-classes.svg` — the current domain model
4. The originating TCC (*Memora: Software para Armazenamento e Gerenciamento de Memórias Pessoais*, Jordanna Bruna Gonçalves Ribeiro, IFG Câmpus Jataí, 2026) — conscious divergences are recorded in kickoff.md §13

If a kickoff decision needs to change, edit the kickoff — don't accumulate an exception inside a story.

## Language

Conversation is in Portuguese. Everything that is code — classes, methods, variables, tables, routes, commits, comments — is in English.

## Stack

| Layer | Choice |
|---|---|
| Language / framework | Ruby and Rails, latest stable, pinned in `.ruby-version` and `Gemfile.lock` |
| Database | PostgreSQL |
| Jobs, cache, cable | Solid Queue (including recurring tasks), Solid Cache, Solid Cable |
| Views | Rails views + Hotwire (Turbo and Stimulus) |
| Components | ViewComponent, cataloged in Lookbook |
| CSS | Tailwind via `tailwindcss-rails` (standalone binary) + daisyUI via local `daisyui.mjs`/`daisyui-theme.mjs` referenced with `@plugin` — no npm involved |
| JavaScript | importmap, no bundler. The app's build and runtime don't depend on Node at all — `package.json` exists only for commit tooling (commitlint, Husky), installed by `bin/setup` |
| Auth | `omniauth-google-oauth2` + `omniauth-rails_csrf_protection` |
| Storage | Active Storage with Amazon S3, direct upload |
| Images | libvips via `image_processing` |
| Tests | RSpec with factories |
| Quality | `rubocop-rails-omakase`, erb_lint, Brakeman, bundler-audit |
| Commits | Conventional Commits, enforced by commitlint + Husky |
| CI | GitHub Actions |
| Deploy | Render, from a multi-stage Dockerfile |

Minimal dependencies: reach for a new gem only when Rails doesn't already solve the problem.

## Architecture and patterns

- **Full Rails Way.** MVC, concerns, POROs. No service object "just because."
- **Domain logic lives in the model**, extracted to a concern or PORO only when the model gets heavy (e.g. a timeline filter object, or the export package builder called from a job).
- **Jobs are thin**: the job orchestrates, the domain decides.
- **Controllers are REST.** An action outside CRUD becomes a nested resource (`resource :favorite`, `resource :cover`), Basecamp-style — not a custom action.
- **Interactivity** via Turbo Frames, Turbo Streams, and Stimulus. No React/Vue.
- **Filters are reflected in the URL**, so results are reloadable and back works.

References: Basecamp/37signals conventions, *Layered Design for Ruby on Rails Applications* (Vladimir Dementyev), *Practical Object-Oriented Design in Ruby* (Sandi Metz).

## Code comments

Every new class and public method gets a short doc comment above it, in English, saying what it does and why it exists — this project intentionally diverges from Claude Code's own default of "no comments unless the why is non-obvious." Memora is documented as part of a TCC; the comments are part of that documentation.

Don't cite a story id (`sc-N`) inside a code comment unless the comment records an explicit product/architecture decision made in that story, or explicitly defers something to a specific later story (e.g. "route protection is sc-90"). A comment that would exist regardless of which story wrote it doesn't get one. Commit messages still end with `[sc-N]` per `CONTRIBUTING.md` — that convention is separate and unaffected.

## Cross-cutting rules every change has to respect

- **`Current.user` is the single point of access** for who's logged in. Every query starts from it (`Current.user.memories.find(params[:id])`).
- **Another user's resource responds 404, never 403.** A 403 confirms the resource exists.
- **Images only**, 15MB per file and 10 per upload, validated on both client and server. Direct upload means the file reaches the bucket before any server code runs — client-side validation is what stops a 40MB file from being uploaded just to be rejected afterward. PNG is also capped at 25 megapixels (`Media::MAX_PNG_PIXELS`): unlike JPEG and WebP it is never decoded already shrunk, so its size in pixels, not bytes, is what costs memory.
- **The original file is never modified.** Adjustments and stickers are layers. A filter is applied in the vips pipeline when generating a derivative, never in CSS. A sticker is a separate record composited at render time; removing it returns the photo untouched.
- **`happened_on` orders and filters, `created_at` does not.** `created_at` never participates in a product query.
- **No orphaned billed files in the bucket.** Deleting a photo, memory, or account purges its files. Any cascade that reaches an attachment uses `dependent: :destroy`, never `delete_all` — skipping callbacks leaves the file in S3.
- **One code path to delete an account.** "Delete now" and the regret-window job use the same code; two routines means one of them silently drifts and leaves residue.
- **Privacy**: grid and lightbox always serve the variant, never the original (the original carries EXIF geolocation); EXIF orientation is respected but geolocation is never stored; third parties (PostHog, Sentry) identify users only by internal id, never email or name.
- **Configuration is exclusively via environment variables.** No Rails credentials — `config/master.key` and `config/credentials.yml.enc` don't exist in this project, and nothing depends on `RAILS_MASTER_KEY`.

## Non-functional requirements

- Mobile-first from 375px. Every epic's success criterion is validated on a phone.
- Touch targets larger than their visual size, especially stickers.
- PWA-installable from the start (manifest, icons, service worker), no full offline support.
- Heavy work always runs in the background: variants, reprocessing, export zips, permanent deletion. None of it runs in the request cycle.
- No N+1 in the timeline: the cover is the first image the product renders, so eager-load covers and variants.

## Known Rails gotchas in this domain

- **`media` inflection.** ActiveSupport singularizes `media` to `medium` by default, so `has_many :media` would look for a `Medium` class. Declare `inflect.uncountable "media"` in `config/initializers/inflections.rb` before generating the model.
- **`enum` with a `none` value.** An enum value named `none` generates an `Album.none` scope that collides with Active Record's own method and raises on class load. Use `prefix: true` on that enum, or rename the value.
- **Cascading file purges.** Any chain that reaches an attachment must use `dependent: :destroy`, never `delete_all`.

## What not to do

Conscious cuts (see `docs/kickoff.md` §5) — don't build these "for free" alongside a related story:

- No free-form positioning canvas (drag/resize/rotate). Grid layouts with reordering are the whole MVP.
- No draggable stickers — fixed slots only, no drag, scale, rotation, or stacking.
- No per-photo adjustments — brightness/contrast/saturation/filter are album-level, not photo-level.
- No rendered export — the export is a zip of originals plus an index (index.json and index.pdf, whose thumbnails come from the originals), not photos with filters/stickers baked in.
- No accent-insensitive search — plain `ILIKE`.
- No email delivery — export-ready notices arrive in the UI via Turbo.

Also:

- No new gem when Rails already solves it.
- No Rails credentials — see the configuration rule above.

## References

- *Layered Design for Ruby on Rails Applications* — Vladimir Dementyev
- *Practical Object-Oriented Design in Ruby* — Sandi Metz
- Basecamp/37signals conventions — https://37signals.com/dev/
- Full detail, roadmap, and domain model: `docs/kickoff.md`
