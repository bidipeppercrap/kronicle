# Kronicle — Flutter (Android) client

The mobile client for Kronicle. Online-first; talks to the same Worker API as
the web app. Built for Phase 2 (quick capture, browse, read, basic editing,
timeline, search) and Phase 4 (the route-aware AI chat). See `../DESIGN.md`.

## Prerequisites

- Flutter (stable) — built against 3.44.
- The Worker API running and reachable. For local dev: `cd ../worker && npx wrangler dev`
  (binds `127.0.0.1:8787`; the AI chat needs `DEEPSEEK_API_KEY` in `worker/.dev.vars`).

## Configuration

The server URL and bearer token are entered **in-app** (Settings) and stored
with `flutter_secure_storage` — the token is encrypted at rest behind the
Android Keystore, and **the APK embeds no secret**, so the build can be
distributed. On a fresh install the app opens onto a connect screen; tap the
gear on Home to change it later. There is still no in-app login: each install
holds its own token; Cloudflare Access gates the *web* app, not the phone
(DESIGN.md, Auth).

`--dart-define` values remain as **dev seeds** only — they pre-fill an
unconfigured install so `flutter run` against the local Worker works without
typing anything. A distributed release passes no defines, so the fields start
empty.

| Define (dev seed) | Suggested value | Notes |
|--------|---------|-------|
| `KRONICLE_API_URL` | `http://10.0.2.2:8787` | `10.0.2.2` is the host's `127.0.0.1` from the **Android emulator**. |
| `KRONICLE_API_TOKEN` | `dev-token` | Matches `worker/.dev.vars`. |

- **Emulator → local Worker:** seed with the defines above, or type them in Settings.
- **Physical device → local Worker:** use your machine's LAN IP, e.g.
  `http://192.168.1.x:8787`.
- **Deployed Worker:** `https://kronicle-api.<account>.workers.dev` and the
  production `API_TOKEN`.

Cleartext HTTP to `10.0.2.2`/LAN IPs works in debug builds (Flutter's debug
manifest permits cleartext). A release build talking to a plain-HTTP host would
need a network-security config; pointing release at the HTTPS Worker avoids that.

`minSdk` is pinned to 23 — the floor for the encrypted-storage backend.

## Run

Start an Android emulator first (the defaults assume one — `10.0.2.2` is the
emulator's route to the host's `127.0.0.1`). List the available AVDs and launch
one, or start it from Android Studio's Device Manager:

```bash
flutter emulators                 # list configured emulators
flutter emulators --launch <id>   # boot one, e.g. Pixel_7_API_34
flutter devices                   # confirm the emulator is attached
```

With the emulator running, install dependencies and start the app:

```bash
flutter pub get
flutter run \
  --dart-define=KRONICLE_API_URL=http://10.0.2.2:8787 \
  --dart-define=KRONICLE_API_TOKEN=dev-token
```

```bash
flutter analyze
flutter test
# Distributable build — no token baked in; recipients connect via Settings.
flutter build apk --release --split-per-abi
```

## Automated APK builds (GitHub Actions)

[`.github/workflows/android-apk.yml`](../.github/workflows/android-apk.yml) runs `flutter analyze`, `flutter test`, and builds split-per-ABI release APKs (`arm64-v8a`, `armeabi-v7a`, `x86_64`) plus `SHA256SUMS.txt` (most modern Android phones use `arm64-v8a`):

- **Push to `main` (changes under `mobile/` or the workflow)** or **manual run (`workflow_dispatch`)**: uploads the APKs as a workflow artifact (kept for 30 days).
- **Push a `v*` tag** (e.g. `git tag v1.0.0 && git push origin v1.0.0`): requires the release signing secrets below and publishes a GitHub Release with all split APKs and checksums. Tags containing `-` (e.g. `v1.0.0-rc.1`) are marked as pre-releases.

### One-time release signing setup

Signing CI builds with a persistent keystore lets new APKs upgrade in place on your phone without uninstalling (which would wipe the saved server URL and token in `flutter_secure_storage`).

1. Generate a keystore (keep a safe backup outside the repo — never commit it):

   ```bash
   keytool -genkeypair -v \
     -keystore kronicle-release.jks \
     -keyalg RSA -keysize 2048 -validity 10000 \
     -alias kronicle
   ```

2. Add four repository secrets in GitHub (**Settings → Secrets and variables → Actions**), or with `gh`:

   ```bash
   base64 -w0 kronicle-release.jks | gh secret set ANDROID_KEYSTORE_BASE64
   gh secret set ANDROID_KEYSTORE_PASSWORD
   gh secret set ANDROID_KEY_ALIAS --body kronicle
   gh secret set ANDROID_KEY_PASSWORD
   ```

3. For local release builds, `android/app/build.gradle.kts` reads `android/key.properties` (gitignored) or the `ANDROID_KEYSTORE_*` environment variables, and falls back to the debug key when neither is present so `flutter run --release` works out of the box.

## Layout

```
lib/
  config.dart            # base URL + token: secure-storage backed, dart-define seeds
  nav.dart               # navigator + messenger keys, openEntity/openEditor helpers
  api/                   # models.dart, api_client.dart (bearer auth + in-memory cache)
  theme/theme.dart       # warm-editorial Material 3 (light/dark, status colors, flat)
  state/chat_context.dart# route-aware focus stack, editor bridge, refresh bus
  shell/app_shell.dart   # bottom-nav: Home · Entities · Timeline · Search
  widgets/               # status chip, entity tile, markdown (wikilinks), async view
  screens/               # home, list, detail, editor, timeline, search, settings, pickers
  chat/                  # controller (SSE + proposals), panel, host (bubble), diff
assets/fonts/            # Source Serif 4, Public Sans, iA Writer Quattro (bundled, SIL OFL)
```

## Notes

- **Caching** is in-memory, keyed by request URL, with the TTLs from DESIGN.md
  (detail ~7 min, list ~90 s, timeline ~2 min, search uncached). Any write
  clears the whole cache.
- **AI chat** streams over SSE from `POST /api/ai/chat`; write tools arrive as
  proposals (diff/change cards) that apply through the normal REST endpoints —
  nothing changes without an explicit Apply.
- **Fonts** are bundled APK assets (no `google_fonts`, no Google requests),
  mirroring the web's self-hosted decision.
