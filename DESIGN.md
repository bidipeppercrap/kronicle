# Kronicle — Design Document

> Written 2026-06-09. Updated 2026-06-10: renamed to Kronicle, design review fixes (immutable IDs, status column, auth proxy, quick capture, build phases); added Web UI Design (typography + warm editorial theme); added writing-tool features (backlinks, editor spec, backups, AI ground rules, revisions, era validation, server-side slug rename); added AI chat (per-entity tool-calling chat, approval-gated writes); added Mobile UI Design (Material 3 warm theme + bundled OFL fonts); added Cloudflare Access in front of the web app + implementation defaults (monorepo layout, server-side slug generation, partial PUT, list envelope, revision endpoints); built the Phase 1 web app (`web/`) — component layer is Bits UI directly + hand-styled Tailwind rather than shadcn-svelte (decision 27); built per-entity AI chat from Phase 3 — Worker `POST /api/ai/chat` (DeepSeek tool loop, SSE, read tools capped at 8/turn, write tools intercepted as proposals) + web `AiChatPanel` on detail/edit views (diff and change-card proposals with Apply/Discard; in the editor, applied edits merge into the open buffer and ride autosave). Updated 2026-06-11: considered and rejected an app-level login (first-run root user + TOTP QR) — Cloudflare Access stays the sole web gate; added its setup runbook to the Auth section. Editor gains a Write/Peek toggle (Ctrl+E) that swaps the editing surface with rendered Markdown in place — a side-by-side preview pane was rejected for screen cost. Built revision history from Phase 3: `entity_revisions` table, snapshots coalesced to a 10-minute window, list/restore endpoints, History section in the editor sidebar. Added free-form tags (`metadata.tags` + `?tag=` filter + chips in editor/detail/list), per-type content templates (full create form + blank-editor affordance; stubs stay bare), family relationship types (`parent_of`, `sibling_of`, `married_to`), and a vault-health report (`GET /api/diagnostics` + web `/health`: broken wikilinks, orphans, stale stubs — computed at read time like backlinks). Moved the AI provider key into a D1 `settings` table editable from a new web Settings page (`GET/PUT /api/settings/ai`, masked hint only, env secret stays as fallback — decision 31); fixed chat self-applying its own proposals by blocking same-turn `apply_proposal` on both Worker and client (decision 32); documented that the AI provider is any OpenAI-compatible chat-completions endpoint (OpenAI, OpenRouter, Claude compat, Gemini compat, Ollama) configured entirely from Settings — DeepSeek is only the default. Updated 2026-06-13: hardened per-entity chat against the model narrating a change instead of calling a write tool — the system prompt now states that only a tool call renders a proposal card and that the `[Proposed …]` history lines are app records it must never type itself (the failure surfaced as a bare `[Proposed — awaiting approval]` message with no Apply button). Replaced the per-entity (Phase 3) + planned vault-wide (Phase 4) chats with one **route-aware chat** — a single shell-mounted panel whose context auto-follows the route (the entity you're viewing → a timeline era → the whole vault), `entity_id` auto-set each turn with a flattened `[Context: …]` marker when focus changes, the vault index always in the system prompt, and proposals applied via REST + refetch (merging into the open editor buffer only when they target the entity being edited); the worker dropped its `entity_id`-required guard and the web `AiChatPanel` moved out of the detail/editor pages into the shell (toggle + `⌘/Ctrl-J`) — decision 33. Built the **Timeline** (worker `GET /api/timeline?era=&status=` → events sorted by `metadata.order_index` ascending, position-less ones last, plus the era `lore` entities for band labels; web `/timeline` route + sidebar nav, a chronological feed that draws era headers over the stream and falls back to a flat stream when no eras exist). Clarified that `era` is **optional** — the timeline is chronological-first and eras are opt-in grouping bands, not a required section (the validator already passes an absent/null `era`); the AI chat system prompt now carries the event/timeline metadata conventions (`order_index`/`date`/`precision`/optional `era`, plus tags and per-type fields) so it proposes fields that fit instead of inventing them. Built **Export/Import** from Phase 3: `GET /api/export` streams a zip (`<type>/<slug>.md` per entity with YAML frontmatter, a lossless `kronicle.json` manifest, and every media file from R2; the AI key is never included), `POST /api/import` restores it (driven solely by `kronicle.json`, so no YAML parser) — guarded against clobbering by refusing a non-empty vault unless `?replace=true`, which wipes D1 + R2 first; web `/export` page ("Backup" nav) with a download link and a replace-aware import form. Uses `fflate` for zip in the Worker; the weekly cron-to-R2 backup remains unbuilt. Revised the **mobile AI chat** presentation (Phase 4, unbuilt): replaced the planned modal bottom sheet with an app-wide **draggable chat bubble** launcher (coexists with the quick-capture FAB on Home) opening a **non-modal, resizable half-height floating panel** with no scrim, so the screen behind stays scrollable while chatting — the touch idiom for web's route-aware shell panel (decision 33), recorded as decision 34. Same `POST /api/ai/chat` contract and context-follows-route behavior; presentation only. Adopted a **mostly-flat, low-shadow visual language** for both clients (decision 35): stock Material's drop shadows are suppressed on static surfaces — separation comes from hairline borders + tonal surface tints (Flutter: component `elevation: 0` + Material 3 tonal elevation / `outlineVariant`; web: borders + container-tone via CSS variables) — with a subtle shadow reserved only for floating transient overlays (dialogs, menus, ⌘K palette, AI panel/bubble). Built the **Flutter Android client** (`mobile/`) covering **Phase 2 and Phase 4** in one pass: quick capture (one-step name + optional note → `stub`), the four browse tabs (Home dashboard with stubs/recent/stats, entity List with type tabs + status filter + inline search, chronological Timeline with era bands drawn over the stream, full-text Search grouped by type), entity Detail (metadata, Markdown with tappable `[[wikilink]]` navigation, media gallery via auth-headered `Image.network`, relationships both directions, children, backlinks, inline status promotion + delete), and a basic Editor (name/type/status/summary/Markdown field in Quattro, tags, parent + relationship pickers). Online-first with the in-memory URL-keyed response cache from the caching table (write clears all). The route-aware chat (decision 33) is realized as the shell overlay from decision 34 — an app-wide draggable bubble opening a non-modal, resizable floating panel with no scrim, mounted above every route via `MaterialApp.builder`; context follows a focus stack (detail/editor push their entity, popping restores), SSE `text`/`reading`/`proposal` events render the same diff/change cards, Apply dispatches through the REST endpoints (or merges into the open editor buffer via an editor bridge) and bumps a refresh bus so on-screen views refetch — the same `{entity_id?, messages}` contract and `[Context: …]`/`[Proposed …]` flattened history as web. The three fonts (Literata, Inter, iA Writer Quattro) are bundled APK assets, not `google_fonts` (decision-consistent: no Google requests); prose renders via `flutter_markdown`. The APK embeds the bearer token (accepted per Auth); URL + token come from `--dart-define` (defaults: emulator `10.0.2.2:8787`, `dev-token`). Mobile **Graph** and **Export** screens remain unbuilt (Phase 3 scope, not Phase 2/4). Updated 2026-06-14: added a ninth entity type, **`creature`** (flora & fauna — plants, animals, beasts), promoting creatures out of `lore` into a first-class type with its own icon (PawPrint), metadata convention (`category` flora/fauna, `habitat`, `diet`, `danger`), and content template; additive across worker/web/mobile type lists — no migration, since `type` has no SQL CHECK (decision 36). Added a **Clear** control to the route-aware chat header on both clients (web `AiChatPanel` eraser button, Flutter `ChatPanel` sweep button, each shown only once the transcript has turns and disabled mid-stream): the chat persists across open/close (web component stays shell-mounted; Flutter `ChatController` is a singleton), so Clear is the one-tap reset that wipes the transcript, context markers, fetched baselines, and any manual whole-vault detach back to a blank slate — purely client state, nothing written server-side. Backstopped the chat against the model faking a proposal in prose (the 2026-06-13 prompt rule alone still let a literal `[Proposed p_xxx: … — applied]` line slip through as text every so often, leaving the writer a fake "applied" with no Apply button): both clients now deterministically strip the app-record markers (`[Proposed …]`, `[Context: …]`) from assistant text — in the rendered bubble **and** in the history sent back next turn (so the hallucination can't reinforce itself). Real proposals are unaffected since they arrive as `proposal` SSE events and render as cards, never as text; the `[Context: …]` prefix on user turns is untouched. Replaced the default Flutter launcher icon with the crystal-ball brand mark (gold on espresso, rendered from the web favicon to the five mipmap densities). Reworked **mobile auth** so the APK can be distributed: the Flutter client no longer embeds the bearer token — server URL + token are entered in-app (a new Settings screen, also shown as first-run onboarding when unconfigured) and held in `flutter_secure_storage` (encrypted at rest, Android Keystore-backed; `minSdk` raised to 23); `--dart-define` URL/token survive only as dev seeds that pre-fill an unconfigured install, and Settings save verifies the credentials against the Worker before letting a first-run user through (decision 37, supersedes the embed-the-token note in the Auth section). Gave the mobile chat bubble **Messenger-style edge anchoring** — free-drag while held (fixed a lag where fast drags trailed the finger because move deltas were accumulated onto a stale build-time offset), then an eased fly-to-the-nearer-side-edge snap on release (decision 34); and let the two genuinely-floating controls cast a soft shadow — the FAB now carries a real `elevation` and the bubble a deeper `boxShadow` — refining decision 35's flat language to reserve shadow for things that actually hover over content. Also added the `INTERNET` permission to the release Android manifest (Flutter only injects it into the debug manifest), which had left distributed/release APKs unable to reach the Worker (`Failed host lookup`).
> Updated 2026-12-17. Refreshed the web and Android clients with Public Sans and Source Serif 4, solid entity icons and a fading mountain drawing in Quick capture. Added links to counts and responsive navigation. Improved editor recovery, protected destructive actions and changed restore to validate and stage files before switching database rows. Decisions 38–40 describe these changes.
> This is the reference for building the app.
> When building, read this first. When the design changes, update this.

---

## Overview

Kronicle is a personal **storybuilding ideas vault**: capture ideas the moment they strike as stubs, develop them into drafts, then promote them to canon or reject them. Two apps, one backend. A **SvelteKit web app** and a **Flutter Android app** — both talking to the same **Cloudflare Workers API** backed by **D1 (SQLite)**. Both platforms do full read and write. The convenience split is natural (keyboard on desktop, pocket on phone) but neither platform is restricted. AI writing assistance via the same API. Export to portable Markdown from either platform.

```
┌─────────────────────┐     ┌─────────────────────┐
│  SvelteKit (Web)    │     │  Flutter (Android)   │
│  Cloudflare Workers │     │  APK on device       │
└────────┬────────────┘     └────────┬────────────┘
         │  REST API                 │  REST API
         │  (via SvelteKit server    │  (token in app)
         │   routes — token stays    │
         │   server-side)            │
         └───────────┬───────────────┘
                     │
         ┌───────────▼───────────────┐
         │  Cloudflare Workers API   │
         │  /api/entities            │
         │  /api/relationships       │
         │  /api/ai/*                │
         │  /api/export, /api/import │
         └───────────┬───────────────┘
                     │
         ┌───────────▼───────────────┐
         │  Cloudflare D1 (SQLite)   │
         │  entities                 │
         │  relationships            │
         │  media                    │
         └───────────────────────────┘
```

---

## Data Model — Unified Graph on Relational Tables

### Why unified

A location, a character, and a faction all share the same core shape: an id, a name, a type, some prose content, and relationships to other entities. One entity table + one relationship table is simpler than separate tables per type and more flexible — any entity can relate to any other without schema changes. A `parent_id` column enables nesting (chapters under stories, buildings under cities, sub-factions).

### Entity types

| Type | Purpose |
|------|---------|
| `character` | Named individuals with unique abilities |
| `creature` | Flora and fauna — plants, animals, beasts (a `category` field splits flora vs fauna) |
| `location` | Towns, cities, forests, regions, buildings |
| `faction` | Groups, guilds, covens, families |
| `lore` | Magic systems, history, religions, artifacts |
| `story` | Narrative arcs — a collection of chapters |
| `chapter` | A single chapter/scene within a story (nested under parent story) |
| `event` | A point on the timeline — character births, battles, discoveries |
| `ability` | A unique power — rooted in a principle, wielded by characters |

### Tables

#### entities

| Column | Type | Purpose |
|--------|------|---------|
| `id` | TEXT PK | Opaque immutable ID (nanoid). Never changes, so renames never break foreign keys |
| `slug` | TEXT UNIQUE | Human-readable handle, e.g. `guli`, `bangsur-town`. Used in URLs and `[[wikilinks]]`. Renameable |
| `type` | TEXT | `character`, `creature`, `location`, `faction`, `lore`, `story`, `chapter`, `event`, `ability` |
| `parent_id` | TEXT FK → entities.id | For nesting: chapter → story, building → city, sub-faction → faction. Null for top-level |
| `name` | TEXT | Display name |
| `status` | TEXT CHECK | `canon` / `draft` / `rejected` / `stub`. Real column with a CHECK constraint — it's the most-filtered field, so it gets validation and an index, not a JSON blob |
| `summary` | TEXT | Short blurb (1–2 sentences), used in list views and cards |
| `content` | TEXT | Full Markdown prose — backstory, description, story text |
| `metadata` | JSON | Type-specific fields, extra attributes (see below) |
| `created_at` | TEXT | ISO timestamp |
| `updated_at` | TEXT | ISO timestamp |

Indexes: `(type, status)`, `slug`, `parent_id`. Fields inside `metadata` that ever need fast filtering can get a `json_extract` expression index — but at personal scale this is unlikely to matter.

#### relationships

| Column | Type | Purpose |
|--------|------|---------|
| `id` | TEXT PK | UUID |
| `source_id` | TEXT FK → entities.id | The entity declaring the relationship |
| `target_id` | TEXT FK → entities.id | The entity being pointed to |
| `type` | TEXT | Relationship verb (see table below) |
| `label` | TEXT | Human-readable edge label, e.g. "childhood friend" |
| `metadata` | JSON | Extra context, e.g. `{"joined_year": 342, "left_year": 350}` |
| `created_at` | TEXT | ISO timestamp |

Unique index on `(source_id, target_id, type)` — prevents duplicate edges.

**Direction rule:** relationships are single-source. You declare "Guli was born in Bangsur Town" once as `source: guli, target: bangsur-town, type: born_in`. The API returns relationships from both directions when querying.

#### Relationship types

| Type | From → To | Meaning |
|------|-----------|---------|
| `born_in` | character → location | Birthplace |
| `resides_in` | character → location | Current residence |
| `member_of` | character → faction | Faction membership |
| `leader_of` | character → faction | Leads the faction |
| `possesses` | character → ability | Character wields this ability |
| `friend_of` | character → character | Friendship |
| `rival_of` | character → character | Rivalry / enmity |
| `parent_of` | character → character | Parent (reads "child of" from the target side) |
| `sibling_of` | character → character | Siblings |
| `married_to` | character → character | Spouses |
| `related_to` | any → any | Generic connection (catch-all) |
| `appears_in` | character → chapter | Character appears in this chapter |
| `setting_of` | location → chapter | Chapter takes place here |
| `occurs_at` | event → location | Event happened here |
| `involves` | event → character | Character participated in event |
| `depicts` | story/chapter → event | Story depicts this timeline event |
| `causes` | event → event | Causal chain: this event caused that event |
| `based_in` | faction → location | Faction is headquartered here |

#### media

| Column | Type | Purpose |
|--------|------|---------|
| `id` | TEXT PK | UUID |
| `entity_id` | TEXT FK → entities.id | Owning entity |
| `r2_key` | TEXT | Object key in R2. All media lives in R2 — no base64 in the database |
| `media_type` | TEXT | `portrait`, `illustration`, `reference`, `logo` |
| `alt_text` | TEXT | Accessibility / caption |
| `created_at` | TEXT | ISO timestamp |

Media files are served through the Worker (`GET /api/media/:id/file` streams from R2) — the bucket stays private, auth applies. Deleting a media row (or its owning entity) also deletes the R2 object, so storage never leaks.

#### entity_revisions (Phase 3)

| Column | Type | Purpose |
|--------|------|---------|
| `id` | TEXT PK | UUID |
| `entity_id` | TEXT FK → entities.id | Entity this snapshot belongs to |
| `content` | TEXT | The Markdown prose as it was before the save |
| `created_at` | TEXT | ISO timestamp |

Snapshot taken on every content-changing save; keep the last 20 per entity. Insurance against bad rewrites, overeager AI accepts, and approved chat edits. Server-only — excluded from sync and export. Saves within 10 minutes of the newest snapshot coalesce into it (the editor autosaves every ~2s pause; without the window, one writing burst would flush all 20 slots) — the first save of a burst captures the pre-burst prose. Restore always snapshots the current content first, window ignored. Mechanical wikilink rewrites from slug renames don't snapshot.

---

### Status system — the core loop

Every entity has a `status` column. This is the heart of the ideas vault:

| Status | Meaning |
|--------|---------|
| `stub` | Placeholder — an idea was captured. Name and maybe a note, no prose yet. Needs triage |
| `draft` | Under development. May or may not become canon |
| `canon` | Confirmed part of the main story. Fully integrated |
| `rejected` | Explicitly not canon. Alternate idea, abandoned concept — kept, not deleted |

The flow: **capture → stub → draft → canon (or rejected)**. The dashboard surfaces stubs waiting for triage.

---

### Metadata conventions (JSON column)

Type-specific fields live in `metadata`. Adding a field is a UI change, not a migration. (`status` is a real column, not metadata.)

**Character:**
```json
{ "gender": "male", "species": "human", "age": 22, "is_npc": false }
```

**Creature (flora & fauna):**
```json
{ "category": "fauna", "habitat": "deep forest", "diet": "carnivore", "danger": "high" }
```

**Location:**
```json
{ "location_type": "town", "climate": "temperate", "population": 500 }
```

**Faction:**
```json
{ "category": "godlike-coven", "member_count": 4 }
```

**Lore:**
```json
{ "category": "magic-system", "era": "age-of-awakening" }
```

**Story:**
```json
{ "chapter_count": 2, "is_complete": false }
```

**Chapter:**
```json
{ "order": 100 }
```

**Event (timeline):**
```json
{ "date": "Year 342, 3rd Moon, 15th Day", "era": "age-of-conflict", "order_index": 4200, "precision": "exact" }
```

**Ability:**
```json
{ "principle": "destruction", "category": "palm-based", "range": "contact" }
```

**Tags (any type):**
```json
{ "tags": ["villain", "book-2", "fire-motif"] }
```

Free-form labels — the fourth filter axis next to type, status, and era, and the only one that cuts across types ("everything in the book-2 arc" is neither a type nor a status). Trimmed and deduped on write; `GET /api/entities?tag=` filters by exact match via SQLite's `json_each` — no tag table, no management screen. A tag exists because some entity carries it.

**Ordering convention:** `order` (chapters) and `order_index` (events) use sparse integers in steps of 100 (100, 200, 300…). Inserting between two items takes the midpoint — no renumbering.

---

### Linking convention — wikilinks

Mentions in Markdown `content` use `[[slug]]` (optionally `[[slug|display text]]`). Both clients render these as links to the entity detail view. Wikilinks are **render-only** — they do not create relationship rows; explicit relationships stay in the `relationships` table.

**Backlinks ("Mentioned in"):** every entity detail view shows the reverse lookup — all entities whose `content` contains `[[this-slug]]`. Computed at read time (`LIKE '%[[slug%'` — fine at personal scale), no rows stored. This is how forgotten connections resurface.

**Slug renames are server-side and atomic:** when a `PUT /api/entities/:id` changes the `slug`, the Worker rewrites `[[old-slug]]` and `[[old-slug|...]]` across all entities' `content` in the same D1 batch as the rename. Clients never do this themselves — links can't dangle.

---

### NPCs vs. Characters

A town may have 500 residents. Only named, story-relevant characters become entities. The 500 is just `metadata.population`.

---

### Abilities — first-class entities

Every character has a unique ability rooted in a "principle." Abilities are their own entity type (`character → possesses → ability`). They have full Markdown `content` for mechanics, origin, and limitations.

The principle behind all abilities (the "principle of power") is described once in a `lore` entity — not repeated per ability. Each ability's metadata tags which principle it stems from (e.g. `"principle": "destruction"`), linking back to that lore entry conceptually.

---

### Nesting via `parent_id`

- `chapter` entities nest under their parent `story`
- Sub-locations (buildings) nest under parent locations (cities)
- Sub-factions nest under parent factions

Deleting an entity that has children is **blocked** by the API — reassign or delete the children first. Safer than silently cascading prose.

---

### Timeline — chronological precision

Events (`type: event`) are the backbone of the timeline:
- Character births, deaths, major life moments
- Battles, discoveries, faction foundings
- Story chapter occurrences

Relationships: `occurs_at` (location), `involves` (character), `causes` (event → event), `depicts` (story → event).

The Timeline view renders all `canon` events sorted by `metadata.order_index` — one chronological stream, which is the whole point of a tool named Kronicle. An `era` is an optional grouping band, not a section the timeline requires: events that carry one collapse under that era's header as the stream reaches it, and events without one simply flow in the stream. Eras are opt-in — the timeline works with none and grows bands only as you name your world's ages.

**Eras are entities, not free strings.** Each era is a `lore` entity with `metadata.category: "era"`. `metadata.era` is *optional* on any event or lore entry; when present it must match an existing era entity's slug — the API validates this on write (an absent or null `era` always passes). So you can build the whole timeline on `order_index` alone and name your ages later — but the moment you reference one, a typo can't silently split the timeline grouping.

---

## Tech Stack

| Layer | Choice | Rationale |
|-------|--------|-----------|
| **Database** | Cloudflare D1 (SQLite at edge) | Free: 5 GB, 5M reads/day. Single source of truth for both clients |
| **Backend API** | Cloudflare Workers + Hono | Routing, validation, CORS middleware. Cron trigger for weekly backups. Free: 100K requests/day |
| **Web frontend** | SvelteKit → Cloudflare Workers (static assets) | Your existing stack. Cloudflare now steers new projects to Workers rather than Pages. Desktop-first editing experience |
| **Mobile app** | Flutter (Android) | Your existing stack. Phone-first reading experience |
| **ORM (Worker)** | Drizzle | Already used in `bidipeppercrap-api` |
| **HTTP (Flutter)** | `dio` | Interceptors for caching, retry, auth token injection |
| **State (Flutter)** | Riverpod | Modern. Swap if your projects use Provider/BLoC/GetX |
| **UI components (web)** | Bits UI + Tailwind CSS | Accessible headless primitives (dialogs, command palette), styled directly to the warm theme. shadcn-svelte is just copy-pasted Bits UI — going direct skips the indirection (decision 27) |
| **Editor (web)** | CodeMirror 6 | Markdown mode, `[[` wikilink autocomplete, the standard for in-browser editing |
| **Fonts** | Source Serif 4 / Public Sans / iA Writer Quattro | All SIL OFL, self-hosted via Fontsource. See Web UI Design |
| **Markdown (Flutter)** | `flutter_markdown` | Renders prose with custom link handling (wikilinks) |
| **AI** | Same Worker (`/api/ai/*`) → DeepSeek | One proxy, both clients share it |
| **Media** | Cloudflare R2 | Free: 10 GB. Portraits, illustrations, logos. Keeps DB lean |
| **Auth** | Static token, never exposed to the browser | Personal tool, not public. See Auth section |

### Why Cloudflare

- D1 + Workers + R2 are all under one free tier umbrella
- You already deploy to Cloudflare (`bidipeppercrap-api` has `wrangler.json`)
- Zero cold starts, global edge, generous limits for a solo tool

---

## API Design

The Worker serves a REST API. Both clients consume the same endpoints.

### Entities

```
GET    /api/entities?type=character&status=canon&tag=villain&search=guli&limit=50&offset=0
GET    /api/entities/:id                    → entity + relationships + media
POST   /api/entities                        → create (quick capture: just { name } → stub)
PUT    /api/entities/:id                    → update
DELETE /api/entities/:id                    → removes relationships, media rows, and R2 objects.
                                              409 if the entity has children (parent_id) — reassign or delete them first
```

`:id` accepts either the opaque id or the slug.

### Relationships

```
GET    /api/entities/:id/relationships      → all relationships for this entity (both directions)
GET    /api/entities/:id/backlinks          → entities whose content mentions [[this-slug]]
POST   /api/relationships                   → { source_id, target_id, type, label, metadata }
DELETE /api/relationships/:id
```

### Media

```
GET    /api/entities/:id/media
GET    /api/media/:id/file                  → streams the object from R2 (bucket stays private)
POST   /api/media                           → multipart upload → R2
DELETE /api/media/:id                       → deletes row + R2 object
```

### Revisions (Phase 3)

```
GET    /api/entities/:id/revisions          → last 20 content snapshots, newest first
POST   /api/entities/:id/revisions/:revId/restore
                                            → restores through the normal save path,
                                              so the current content is snapshotted first
```

### AI

```
POST   /api/ai/polish                       → { content, notes, entity_type, metadata }
POST   /api/ai/expand                       → { summary, entity_type, metadata }
POST   /api/ai/suggest-relationships        → { entity_id } → candidate targets + relationship types
POST   /api/ai/chat                         → { entity_id?, messages } → SSE: text + change proposals
GET    /api/settings/ai                     → provider config: masked key hint + source (settings/env), url, model
PUT    /api/settings/ai                     → save key/url/model from the web Settings page; empty string
                                              clears a field back to the Worker env fallback
```

The provider is **any OpenAI-compatible chat-completions endpoint** — DeepSeek is only the default. The Worker appends `/chat/completions` to the configured API URL, so most providers need their version prefix in the URL: `https://api.openai.com/v1`, `https://openrouter.ai/api/v1`, `https://api.anthropic.com/v1` (Anthropic's OpenAI-compat layer; streaming + tool calling supported), `https://generativelanguage.googleapis.com/v1beta/openai`, or a local `http://localhost:11434/v1` (Ollama). DeepSeek's bare `https://api.deepseek.com` works because it serves the route at root. Switching provider is a Settings change, not a code change.

**Ground rules:**

1. **Context injection** — every AI endpoint fetches the entity's relationships and the summaries of linked entities and includes them in the prompt. DeepSeek polishes and expands with canon awareness, not generically.
2. **AI never writes without explicit approval** — endpoints return suggestions and proposals, never database writes. Clients render them side-by-side, as diffs, or as change cards, and the writer explicitly applies or discards each one. Applied changes go through the normal REST save path (which also snapshots a revision). The AI itself has no write path to D1.
3. Long generations may stream via SSE — implementation choice, not a contract. The chat endpoint always streams.

#### AI Chat

A conversational layer over the same proxy. **One route-aware chat** — a single panel mounted in the app shell whose context follows wherever you are: the entity you're viewing, the timeline era you're filtering, or the whole vault. When you ask it to make a change, it proposes one — it never makes one.

**Stateless and ephemeral.** The client holds the conversation and sends the full message history every turn. The panel persists across open/close (it stays mounted in the shell), so a one-tap **Clear** control in the header is how you start over — it wipes the transcript, the context markers, fetched baselines, and any manual whole-vault detach. No chat tables in D1 — the durable artifacts are the entities themselves (and their revisions), not the chatter that produced them.

**Server-side tool loop.** The Worker builds a route-aware system prompt — a compact **vault index** (name/slug/type/status of every entity, so navigation is always one read tool away) plus, when the client sends an `entity_id`, the rich block for that entity (content, metadata, relationships, same as the other AI endpoints). It then runs DeepSeek with function calling:

- **Read tools** the Worker executes freely, feeding results back to the model (capped at 8 calls per turn — bounds latency and DeepSeek spend):

| Tool | Maps to |
|------|---------|
| `get_entity(id_or_slug)` | `GET /api/entities/:id` |
| `search_entities(q, type?)` | `GET /api/search` |
| `list_entities(type?, status?)` | `GET /api/entities` |

- **Write tools** are never executed. The Worker intercepts the call, emits it to the client as a **proposal**, and feeds the model a synthetic result (`"proposed, pending approval"`) so it can keep narrating and propose several changes in one reply:

| Tool | Proposal renders as | Apply calls |
|------|---------------------|-------------|
| `update_entity(id, fields)` | Diff against current content/summary/metadata | `PUT /api/entities/:id` |
| `create_entity(type, name, …)` | Change card. Always created as `draft` — the AI doesn't get to declare canon | `POST /api/entities` |
| `add_relationship(source, target, type, label)` | Change card | `POST /api/relationships` |
| `remove_relationship(id)` | Change card | `DELETE /api/relationships/:id` |

Deliberately **not** in the tool set: `delete_entity`, media operations, slug or status changes. Deletes are the one operation revisions can't undo; status promotion is a writer's judgment call. Relationship removal is allowed — edges carry no prose and are cheap to re-add.

**Proposal object:**

```json
{
  "id": "p_8f2k",
  "tool": "update_entity",
  "summary": "Rewrite Guli's backstory to reference the Bangsur fire",
  "args": { "id": "abc123", "content": "…full replacement Markdown…" }
}
```

`args` is the exact body for the corresponding REST call — Apply is a dumb dispatch through the normal save path (revision snapshot, era validation, all existing guards apply) and the affected view refetches. The one exception: an `update_entity` that targets the entity currently open in the editor merges into the live buffer (riding autosave) instead of PUTting around it — a global panel mustn't clobber unsaved prose. The diff is rendered against that buffer when it's the open entity, otherwise against the entity's saved content (fetched on demand for off-screen targets), so an edit that landed mid-conversation is visible before committing.

**SSE events:** `text` (assistant prose deltas), `reading` (read-tool activity, for a small "checking [[mira]]…" indicator), `proposal` (one complete proposal object), `done`.

**History convention:** the wire format is plain `{role, content}` messages. The client flattens proposals and their outcomes into the stored assistant turn — `[Proposed p_8f2k: update Guli's content — applied]` / `…discarded]` — so the model knows on the next turn what landed and what didn't, without the Worker remembering anything. The system prompt defines these `[Proposed …]` lines as app-written records and forbids the model from typing them (or any "pending approval" prose) itself: only a write-tool call renders a card, so a model that narrates a proposal instead of calling the tool leaves the writer with an inert `[Proposed …]` message and no Apply button.

A second app-written record rides the same channel: whenever the focus differs from the one last sent (including the conversation's first message), the client prepends a `[Context: now viewing Mira (character, draft)]` line to the user message. The `entity_id` on the request and the rich block in the system prompt already reflect the *current* focus; the marker is what keeps the transcript self-describing once the writer navigates, so "and her?" after moving from Guli to Mira resolves correctly instead of the model assuming earlier turns were about Mira too. Like `[Proposed …]`, the system prompt names these app records and forbids the model from typing them.

**Chat approval.** The Worker relays `apply_proposal(id)` for proposals from earlier turns only. Both clients require a direct click or tap on a proposal to remove a relationship or replace metadata. The Worker checks that a relationship exists and includes the endpoints in the removal card. For other earlier proposals, the existing conversational approval path remains available.

**Route-aware focus:** the contract stays `{ entity_id?, messages }`, but `entity_id` is now set by the *client* from the current route — the entity on a detail or editor page, absent on the timeline, graph, search, or dashboard — and may change between turns as the writer navigates. With it, the system prompt anchors to that entity (rich block); without it, the writer is browsing and the model leans on the always-present vault index and read tools. Either way the index is in the prompt, so a chat that starts on Guli can still reach across the whole vault. This supersedes the earlier split between a per-entity chat (Phase 3) and a separate vault-wide chat (Phase 4).

### Timeline, Search, Portability

```
GET    /api/timeline?era=age-of-conflict&status=canon
GET    /api/search?q=guli&type=character
GET    /api/diagnostics                     → vault health: broken [[wikilinks]], orphaned
                                              entities, stubs past the 14-day triage window.
                                              Computed at read time, nothing stored
GET    /api/export                          → zip of Markdown files + kronicle.json
POST   /api/import                          → zip upload, restores into D1 + R2 (the round-trip half of export)
```

Search is `LIKE '%q%'` over name/summary/content for v1 — fine at personal scale. Move to D1's FTS5 if it ever feels slow.

### Auth

All API requests include `Authorization: Bearer <static-token>`. The Worker validates it. No user accounts.

**The token must never reach the browser.** The SvelteKit app calls the Worker exclusively from its server routes (`+page.server.ts` / `+server.ts`), where the token lives in an environment variable. Shipping it in client-side JS on a public URL would hand out full write access plus the DeepSeek proxy (your API credits). The Flutter app does **not** embed the token: the server URL and token are entered in-app and held in `flutter_secure_storage` (encrypted at rest, Android Keystore), so the APK carries no secret and can be distributed. Each install holds its own token; a fresh install opens onto a connect screen. (`--dart-define` URL/token survive only as dev seeds that pre-fill an unconfigured install.)

**The web app itself sits behind Cloudflare Access** (Zero Trust free tier, email allowlist). The token-proxy keeps the secret out of the browser, but on its own it would attach that token for *any* visitor to the public URL — Access keeps strangers out of the proxy. Zero application code; configured on the SvelteKit Worker's route when the web app deploys. An in-app login (root user + TOTP) was considered and rejected: it would duplicate what Access provides for free, and localhost dev needs no gate.

**Access setup runbook** (one time, at web deploy):

1. Cloudflare dashboard → Zero Trust → Access → Applications → "Add an application" (type: self-hosted).
2. Application domain: the SvelteKit Worker's URL (`kronicle.<account>.workers.dev` or the custom domain).
3. Policy: Allow → Include → Emails → the owner's email.
4. Session duration: 30 days.
5. Login method: One-time PIN (email code) — enabled by default, no identity provider setup needed.
6. Verify: open the URL in a private window → Cloudflare lock screen → email PIN → app loads. A second visit skips the lock screen until the session expires.

---

## App Screens

### Web (SvelteKit)

| Route | Purpose |
|-------|---------|
| `/` | Dashboard — **quick capture box** (name + optional note → stub), stubs awaiting triage, recent entities, quick stats |
| `/entities` | List with type tabs, status filter, search, sort |
| `/entities/[slug]` | Detail — metadata sidebar, rendered Markdown with wikilinks, media gallery, relationships, children, mentioned-in (backlinks) |
| `/entities/[slug]/edit` | Editor — metadata form, Markdown editor, AI buttons, relationship picker |
| `/entities/new?type=character` | Create (full form) — content pre-filled from the type's heading template (stubs stay bare) |
| `/timeline` | Chronological feed grouped by era |
| `/graph` | Force-directed relationship graph |
| `/search` | Full-text across all entities |
| `/health` | Vault health — broken wikilinks, orphans, stale stubs; the dashboard links here when the report is non-empty |
| `/export` | Download zip / upload zip to import |
| _(shell overlay)_ | **Route-aware AI chat** — one panel toggled from any screen (sidebar/topbar, `⌘/Ctrl-J`); its context follows the current route (entity → era → whole vault). Not a route of its own |

### Mobile (Flutter)

| Screen | Purpose |
|--------|---------|
| **Home** | Dashboard — **quick capture** (one tap: name + note → stub), stubs to triage, recent, stats |
| **Entity List** | Type tabs, status filter, search |
| **Entity Detail** | Full read: metadata cards, Markdown with wikilinks, media, relationships, children, mentioned-in (backlinks) |
| **Entity Editor** | Form + Markdown field + AI buttons + relationship picker |
| **Timeline** | Vertical feed grouped by era, tap to detail |
| **Graph** | Interactive graph, pinch-zoom, tap to navigate |
| **Search** | Full-text grouped by type |
| **Export** | Generate → share sheet |
| _(shell overlay)_ | **Route-aware AI chat** — an app-wide draggable bubble opens a non-modal, resizable floating panel (no scrim, content stays scrollable behind it); its context follows the route (entity → era → whole vault) |

Quick capture is the core loop of an ideas vault: getting an idea in must be one step, not a form with a type picker. Type can default to `lore` and be corrected at triage.

On web, a global **⌘K command palette** is available from every route: type a name to jump to any entity, or capture a new idea inline (name + note → `stub`) without leaving the page.

---

## Web UI Design

Kronicle is a reading and writing tool — long-form prose is the main content, so typography *is* the UI.

### Typography

The web client serves all three typefaces locally through [Fontsource](https://fontsource.org) packages. Each uses the SIL Open Font License.

| Role | Font | Why |
|------|------|-----|
| Headings and rendered Markdown | **[Source Serif 4](https://github.com/adobe-fonts/source-serif)** | Optical sizing adapts the same family to large headings and long passages |
| UI chrome (nav, forms, cards, buttons, metadata) | **[Public Sans](https://github.com/uswds/public-sans)** | Distinct letter shapes keep small labels and controls legible |
| Editor + code/slugs | **iA Writer Quattro** | Writing-tuned near-monospace from iA Writer — made for distraction-free drafting. JetBrains Mono as fallback for true-mono contexts |

### Design language — warm editorial ("digital grimoire")

| Theme | Palette |
|-------|---------|
| Light ("paper") | Warm ivory paper, dark green ink, forest green controls and gold details |
| Dark ("candlelit study") | Deep green-gray, soft ivory text and pale mint controls |

Status colors, used consistently in badges, list rows, and the dashboard: `stub` amber, `draft` blue-gray, `canon` green-ink, `rejected` muted red.

**Elevation — mostly flat (shared across both clients).** Stock Material's drop shadows are deliberately suppressed: static surfaces (cards, list rows, app bar, nav, FAB) carry **no shadow**. Hierarchy comes from **hairline (1px) warm-toned borders** where a hard edge helps (inputs, cards, dividers) plus **subtle surface-tone shifts** (a slightly lighter/darker container fill) elsewhere. A soft shadow is kept *only* on genuinely floating, transient overlays — dialogs, dropdown menus, the ⌘K command palette, and the AI chat panel — so "above the page" still reads. This governs separation only; it never adds chrome around prose (see Reading layout rules — the detail page stays borderless and cardless).

### Navigation and capture

The desktop sidebar collapses to icons. Below 1024px, a drawer holds the full navigation and the top bar keeps Quick find and AI chat within reach. The dashboard separates recently updated manuscripts from stubs to review. Each count links to a filtered entity list. A vault with no developed entries offers the nine types as creation shortcuts.

Each entity type pairs a name with a solid, single-color icon. The web favicon and Android launcher use the same gold crystal ball on forest green. The web client shares one inline SVG component across lists, filters, forms and search. Android uses filled Material icons. Quick capture uses a single-color mountain drawing that fades toward the input. Both clients draw it with vector paths. The phone layout puts details below the article and switches between writing, preview and details in the editor. The editing buffer stays mounted throughout.

### Reading layout rules

- Prose measure ~68ch, line-height ~1.7
- Source Serif 4 uses automatic optical sizing for both headings and body text
- Chrome recedes in detail view: collapsible sidebar, no borders or cards around prose — the page should feel like a book page, not an admin panel

### Component layer

**Bits UI** (the headless layer shadcn-svelte wraps) + **Tailwind CSS**, styled to the warm palette via CSS variables. Provides the dialogs and the ⌘K command palette (quick capture + jump-to-entity) without building accessibility from scratch. The entity picker (relationships, parent) is a small hand-rolled async combobox — server-driven search didn't fit the static-list combobox primitive.

### Editor

The most-used surface in the app:

- **CodeMirror 6** with Markdown mode, set in iA Writer Quattro
- Typing `[[` opens entity autocomplete (searches names and slugs, inserts `[[slug]]`) — without this, wikilinks would mean memorizing slugs
- **Autosave**: debounced PUT after ~2s idle, plus a localStorage backup of the unsaved buffer. Losing prose is this app's worst possible failure; it must be impossible
- **Write/Preview toggle** (toolbar button or Ctrl+E): swaps the editing surface in place with rendered Markdown (`.prose-book`, same renderer as the detail view) — no side-by-side pane, which would cramp the screen next to the metadata sidebar and chat panel. The editor stays mounted while hidden so undo history survives the toggle
- The editor compares the form with its initial state, preserves untouched JSON values and keeps unresolved parents linked. Autosaves run sequentially. The local draft covers the name, summary and prose. The stored Markdown stays unchanged when the renderer displays raw HTML as text.
- **Content templates**: a blank page offers the type's heading skeleton (character: Appearance / Personality / Backstory / Abilities & Principle; ability: Mechanics / Origin / Limitations; …) — one click inserts it into the buffer. The full create form pre-fills the same skeleton; quick-capture stubs stay bare, the headings arrive at promotion time. Hardcoded per-type constants in the client, not user-editable template entities
- **Tags** are edited as chips in the sidebar (Enter or comma to add) and stored in `metadata.tags`, riding the same autosave as everything else
- The Flutter editor stays a plain text field with a wikilink-insert button — CodeMirror is web-only

### AI chat panel

- A right-hand overlay toggled from the shell on any route (sidebar/topbar button, `⌘/Ctrl-J`) — consistent with "chrome recedes"; closed by default
- A context chip in the header names the current focus (the entity, a timeline era, or "whole vault"); on an entity page a one-tap toggle detaches the chat to the whole vault and re-attaches on the next navigation
- A **Clear** button in the header (shown once the transcript has turns) wipes the conversation back to a blank slate — transcript, context markers, fetched baselines, and any whole-vault detach all reset. The panel persists across open/close, so this is the deliberate "start over"; nothing is ever written server-side
- Proposals render inline in the transcript: unified diff blocks for content edits, change cards for structural ops (create entity, add/remove relationship), each with Apply / Discard
- Applied cards lock with a status badge; discarded cards dim
- Mobile reaches the same route-aware chat through a different idiom (no keyboard for `⌘/Ctrl-J`): an **app-wide draggable chat bubble** floats over every screen and, on Home, coexists with the quick-capture FAB — movable so it never traps the content beneath it. Tapping it opens a **non-modal floating panel** anchored at ~half height with **no dimming scrim**, so the screen behind stays scrollable and tappable — the point is to read and scroll the prose you're fixing *while* you chat about it; a drag handle resizes it (peek / half / near-full). The header context chip, the header Clear control, and context-follows-route behavior (entity → era → whole vault) match web; v1 still renders proposals as a full-replace preview rather than an inline diff

### Mobile UI Design (Flutter)

Same identity as web, native idiom: **Material 3, re-themed to the warm editorial palette**. Material 3 is Flutter's built-in component set — FAB (quick capture), navigation bar, search bar all come for free, with no extra design-system dependency. The AI chat is the one custom piece layered on top: a persistent overlay bubble plus a non-modal, `DraggableScrollableSheet`-style standing panel mounted with **no barrier**, so the content behind stays scrollable while chatting — a stock modal bottom sheet would dim and block it. Cupertino or a custom design system would be the wrong bar for an Android-only personal tool.

- The forest green `ColorScheme.fromSeed` theme uses the same ivory and green-gray surfaces as the web client.
- **Dynamic color (Material You) is disabled** — the grimoire identity is fixed and shared with web; wallpaper-derived schemes would break it and the status-color semantics
- Status colors identical to web: `stub` amber, `draft` blue-gray, `canon` green-ink, `rejected` muted red
- **Mostly flat, low shadow** (the same elevation rule as web): static components default to `elevation: 0` — `Card`, `AppBar`, `NavigationBar`, `FAB`, etc. — so Material's drop shadows are stripped. Separation comes from `outlineVariant` hairline borders plus Material 3 **tonal elevation** (the `surfaceContainerLow/High` surface roles and `surfaceTintColor`), not shadow. A subtle shadow is kept only on genuinely floating, transient overlays — dialogs, menus, and the chat bubble + non-modal AI panel (decision 34) — which is what keeps "mostly flat" honest: the one floating affordance still floats

Android bundles the same typefaces as APK assets via `pubspec.yaml`. The variable fonts come from the [Google Fonts repository](https://github.com/google/fonts/tree/main/ofl) and the static Quattro fonts come from [iA Fonts](https://github.com/iaolo/iA-Fonts). Both clients work without a font service.

| Role | Font | Flutter usage |
|------|------|---------------|
| Prose (rendered Markdown) | **Source Serif 4** | `flutter_markdown` stylesheet body |
| UI chrome | **Public Sans** | `ThemeData.textTheme` default |
| Editor text field | **iA Writer Quattro** | editor `TextField` style |

---

## Build Phases

| Phase | Scope |
|-------|-------|
| **1** | Worker API (entities, relationships, media, auth) + SvelteKit web with full CRUD, quick capture, detail/editor, list, search. This alone is a usable vault |
| **2** | Flutter app: quick capture, read/browse, basic editing. Timeline on both |
| **3** | Graph views, export/import + weekly cron backups, AI endpoints + buttons, the route-aware AI chat (web) — one shell panel covering both per-entity and vault-wide reach, revision history, media gallery polish |
| **4** | Route-aware AI chat on Flutter (shell sheet, same context-follows-route behavior) |

"Neither platform is restricted" is the end state, not the v1 bar — building two full clients simultaneously doubles the work before anything is usable.

---

## Offline & Caching Strategy

Both apps are online-first. D1 is the single source of truth. Network latency to Cloudflare's edge is 20-80ms from Indonesia on mobile — near-instant for list and detail views.

### Response caching (Flutter)

The Flutter app caches API responses to eliminate repeated network calls:

| Cache scope | TTL | Rationale |
|-------------|-----|-----------|
| Entity detail + relationships + media | 5-10 min | Prose changes rarely. Most reads hit cache. |
| Entity list (filtered) | 1-2 min | Stale lists are acceptable for short windows |
| Timeline | 2 min | Events are stable |
| Search results | no cache | Always fresh |

Cache is in-memory (a Map keyed by request URL). Cleared on app restart. Any write clears the whole cache — at personal scale, simpler beats clever invalidation, and you never see stale data you just wrote.

**Result:** the app feels local. Scrolling through your characters, jumping between entities, re-reading lore — all cache hits. The network only wakes when you edit or when a cache entry expires.

### True offline (no signal)

- Export from web → download zip → import into Flutter app
- Flutter app renders entities from the imported zip
- This is a v1.5 feature — not in the initial build

### Full sync (future)

- Flutter app gets a local SQLite mirror
- Periodic sync via `GET /api/entities?updated_since=<timestamp>`
- Conflict resolution: server wins (web edits are authoritative)
- Note: deletes are invisible to `updated_since` — when this gets built, add soft-delete tombstones (a `deleted_at` column) rather than hard deletes

---

## Export (Portability)

The web Backup screen downloads a ZIP with Markdown files, a versioned `kronicle.json` manifest, relationships, revisions and media. The AI provider key is excluded. A missing or empty referenced file stops export with a visible error.

Import reads the manifest and the media files. It refuses a non-empty vault unless the request explicitly sets `?replace=true`. In the web app, selecting another file resets replacement consent. The writer must type `REPLACE` before submitting a replacement. Download and verify a separate current backup before replacing any vault.

The Worker checks the archive and its references, rejects empty replacements and writes the incoming media to fresh R2 keys. It then applies the database changes in one D1 batch. Failed staging leaves database rows unchanged, and a failed batch rolls back. A successful replacement **replaces current vault records**. Prior and unreferenced staged R2 objects remain stored and can incur storage costs. These objects alone cannot restore the old database records.

### Automated backups

This database holds years of creative work behind one static token — it gets defense in depth:

1. **D1 Time Travel** — built-in 30-day point-in-time restore, zero setup. First line of defense.
2. **Weekly cron backup (planned, currently unimplemented)** — a Worker cron trigger would run the same export logic and writes the zip to R2 at `backups/kronicle-YYYY-MM-DD.zip`, keeping the last 8. Survives anything short of losing the Cloudflare account; restorable anywhere via `POST /api/import`.

---

## Resolved Decisions

| # | Decision | Rationale |
|---|----------|-----------|
| 1 | Principles are a `lore` entity, not separate entities | Described once. Abilities tag which principle they stem from |
| 2 | Media in Cloudflare R2 only, served through the Worker | Keeps the database lean, bucket stays private. R2 free tier: 10 GB |
| 3 | Hono for the Worker API framework | Routing, validation, CORS out of the box |
| 4 | `dio` for Flutter HTTP | Interceptors for caching, retry, auth token injection |
| 5 | Shared D1 backend with response caching | Real-time sync between platforms, cache makes it feel local |
| 6 | Opaque immutable IDs + renameable slugs | Renames never break foreign keys |
| 7 | `status` is a real column, not metadata | Most-filtered field gets a CHECK constraint and an index |
| 8 | Wikilinks `[[slug]]` are render-only | Explicit relationships stay in the relationships table |
| 9 | Web token stays in SvelteKit server routes | Never shipped to the browser |
| 10 | Source Serif 4 for reading, Public Sans for controls and iA Writer Quattro for drafting | All three open-source fonts ship with the app |
| 11 | Warm editorial design language on shadcn-svelte + Tailwind | Writerly "digital grimoire" feel with accessible prebuilt components underneath |
| 12 | Backlinks computed at read time via `LIKE` | No stored rows, no index to maintain. Personal scale makes this free |
| 13 | CodeMirror 6 editor with `[[` autocomplete and autosave | The editor is the most-used surface; losing prose must be impossible |
| 14 | Weekly cron backup to R2 (last 8 kept) on top of D1 Time Travel | Years of creative work deserve defense in depth |
| 15 | AI is context-aware and never writes without explicit approval | Prompts include linked entities' summaries; output is apply/discard suggestions and proposals only |
| 16 | Eras are `lore` entities, validated on write | Free strings + one typo would silently split the timeline |
| 17 | Slug renames rewrite wikilinks server-side, atomically | Links can never dangle; clients never do find-and-replace |
| 18 | AI chat is stateless — client holds history, full transcript sent per turn, no chat tables in D1 | Conversations are scaffolding; entities and revisions are the durable record |
| 19 | Tool-call split: read tools execute server-side, write tools return as proposals applied via normal REST | AI never touches D1 directly; every applied change inherits revisions and validation for free |
| 20 | AI tool set excludes deletes, slug, and status changes; `create_entity` lands as `draft` | Deletes are the one op revisions can't undo; canon is a human call |
| 21 | Flutter: Material 3 themed to the warm palette, dynamic color off; same three OFL fonts bundled as APK assets | Native component set, one shared identity across clients; Quattro isn't on Google Fonts, so assets it is |
| 22 | Cloudflare Access in front of the SvelteKit web app | The server-route proxy alone would attach the token for any visitor — full write access on a public URL. Access (free tier, email allowlist) closes that with zero code |
| 23 | Monorepo: `worker/` + `web/` (later `app/` for Flutter) | Two deployments, one design doc, one history |
| 24 | Slugs are generated server-side: slugify the name (lowercase alphanumeric + hyphens), suffix `-2`, `-3`… on collision | Quick capture stays `{ name }` only; clients never invent slugs |
| 25 | `PUT /api/entities/:id` is a partial update | Clients edit one field at a time; `metadata` is replaced wholly when provided |
| 26 | Paginated list endpoints return `{ items, total, limit, offset }` | Dashboard stats need `total` without a second endpoint |
| 27 | Web components: Bits UI used directly, no shadcn-svelte layer | shadcn-svelte is copy-pasted Bits UI wrappers; every component gets restyled to the warm theme anyway, so the wrapper layer added indirection without value. Async pickers are hand-rolled |
| 28 | Tags live in `metadata.tags`, filtered via `json_each` exact match | The one cross-type axis; no tag table, no tag screen — a tag exists because an entity carries it. JSON array + table-valued function keeps it at zero migrations |
| 29 | Content templates are hardcoded per-type client constants | Headings prompt what to write and keep sheets consistent. Quick capture stays one step — stubs never get a skeleton; the editor offers it when the page is blank |
| 30 | Vault health (broken links, orphans, stale stubs) is computed at read time | Same philosophy as backlinks: one pass over the vault per request, nothing stored, nothing to invalidate. Renames can't dangle links, but typing `[[a-typo]]` can — this is where those surface |
| 31 | AI provider config (key, API URL, model) lives in a D1 `settings` table, editable from the web Settings page; Worker env vars are fallbacks. Any OpenAI-compatible endpoint works — DeepSeek is just the default | Rotating a key or switching provider shouldn't require the Cloudflare console. The key never leaves the Worker — responses carry only a masked hint (`…1234`). D1 plaintext is acceptable: the same database holds the vault, behind the same single token |
| 32 | `apply_proposal` may not target a proposal created in the same turn (enforced Worker-side and client-side) | Consent must predate the proposal — the writer can't approve a card they haven't seen. Otherwise the model self-applies and chat shows only "applied" prose, no interactive card |
| 33 | AI chat is a single **route-aware** surface — one shell-mounted panel whose context auto-follows the route (entity → era → whole vault). `entity_id` is set by the client per turn (may change mid-conversation), the vault index is always in the system prompt, focus changes ride a flattened `[Context: …]` marker, and proposals apply via REST + refetch (merging into the open editor buffer only when they target the entity being edited). Supersedes the per-entity (Phase 3) / vault-wide (Phase 4) split | One persistent chat that follows you beats two modes you switch between and lose your thread across. The contract (`{ entity_id?, messages }`) and the generic read/write tools already supported it; route-awareness is a client concern (which `entity_id` to send) plus an always-on index server-side. A floating panel can't diff against an editor buffer it doesn't own, so applies are REST-first — the buffer merge is kept only where unsaved prose is at stake |
| 34 | Mobile renders decision 33's route-aware chat as a persistent **draggable bubble** launcher + a **non-modal, resizable half-height panel** (no scrim — content behind stays scrollable/tappable). The bubble **anchors to the nearer side edge on release** (Messenger-style: free-drag while held, eased fly-to-edge on let go) | Phones have no `⌘/Ctrl-J` and no room for a side panel; a movable bubble is the touch analog of the shell toggle, and a barrier-free panel is what lets you read and scroll the prose you're fixing *while* you chat. Edge-snapping keeps it out of the content's way and off the thumb-occluded centre, and matches the bubble idiom users already know. Same contract and context-follows-route as web — only the presentation differs |
| 35 | **Mostly flat, low-shadow visual language** across both clients (extends decisions 11, 21): no drop shadows on static surfaces; hierarchy via hairline borders + tonal surface tints; a soft shadow kept only on genuinely floating affordances — transient overlays (dialogs, menus, ⌘K palette, AI panel) **and** the persistently-floating controls that hover over content (the chat bubble and the mobile FAB) | Stock Material over-uses float shadows; the warm editorial "book page, not admin panel" identity (`:506`) reads better flat. On Flutter this is component `elevation: 0` + Material 3 tonal elevation (`surfaceContainer*`, `surfaceTintColor`) and `outlineVariant` borders; on web, borders + container-tone via CSS variables. The exceptions earn their shadow by actually floating above the page — the FAB gets a real `elevation` and the chat bubble a hand-tuned `boxShadow`; reserving shadow for these keeps elevation meaningful instead of decorative |
| 36 | Flora and fauna are a first-class entity type **`creature`** (ninth type), not folded into `lore`. Metadata convention: `category` (`flora`/`fauna`), `habitat`, `diet`, `danger`; icon PawPrint; the usual heading template | A worldbuilding vault accumulates beasts and plants worth their own browsable type, icon, and timeline-adjacent metadata — burying them in generic `lore` made them unfindable. Purely additive: `type` carries no SQL CHECK (only a Drizzle/zod enum), so adding a value needs no migration, and the `Record<EntityType, …>` client maps make the compiler enforce every new key |
| 37 | The Flutter client does **not** embed the bearer token. Server URL + token are entered in-app (Settings screen, also first-run onboarding) and kept in `flutter_secure_storage` (Android Keystore, encrypted at rest); `--dart-define` URL/token are dev seeds only; `minSdk` raised to 23 for the storage backend | The APK is now distributable — an embedded token would hand every recipient full write + AI-proxy access, and a leaked APK would leak the secret. In-app entry means each install carries its own token, encrypted, and a fresh install onboards instead of silently failing. Supersedes the original "APK embeds the token — accepted risk" note now that distribution is in scope |
| 38 | Both clients use vector icons, a fading mountain drawing, the forest green palette and linked status counts | Keep writing and triage one action away, even on small screens |
| 39 | Require direct confirmation for relationship removals and metadata replacement proposals. Preserve the typed values of untouched metadata fields | Prevent silent changes from model output and from opening an editor |
| 40 | Validate and stage a restore before replacing rows in a single database batch. Retain old R2 objects | A failed replacement must leave the current vault readable. The tradeoff is additional storage |

## Remaining (decide during implementation)

| # | Question | Options |
|---|----------|---------|
| 1 | Graph rendering on mobile | `CustomPainter` widget vs. WebView + D3. Prototype both, pick what performs |
| 2 | Multi-device sync | Not in v1. Export/import covers the gap. Revisit when phone ↔ desktop real-time is needed |
| 3 | Vault-index budget | The route-aware chat (decision 33) injects the index on every turn from day one, so its size vs. token budget is live now, not deferred — cap by recency for now (200 newest), trim or summarize if a large vault makes it bite. Also open: whether chat eventually subsumes the polish/expand buttons |
