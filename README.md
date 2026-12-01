# Serverless & Desktop Leptos Template

[![CI & Test Suite](https://github.com/Spodeian/efficient-leptos-template/actions/workflows/ci.yml/badge.svg)](https://github.com/Spodeian/efficient-leptos-template/actions/workflows/ci.yml)
[![GitHub Pages](https://github.com/Spodeian/efficient-leptos-template/actions/workflows/static.yml/badge.svg)](https://github.com/Spodeian/efficient-leptos-template/actions/workflows/static.yml)
[![License: PolyForm Noncommercial 1.0.0](https://img.shields.io/badge/license-PolyForm%20Noncommercial%201.0.0-blue.svg)](LICENSE.md)
[![Rust: 2024 Edition](https://img.shields.io/badge/Rust-2024%20Edition-orange.svg)](https://www.rust-lang.org)
[![Leptos: 0.8](https://img.shields.io/badge/Leptos-0.8-crimson.svg)](https://leptos.dev)
[![Tauri: v2](https://img.shields.io/badge/Tauri-v2-blue.svg)](https://v2.tauri.app)
[![Cloudflare Pages: v3](https://img.shields.io/badge/Cloudflare%20Pages-Build%20System%20v3-F38020.svg)](https://pages.cloudflare.com)

A modular Rust & [Leptos 0.8](https://leptos.dev) template with two release targets from one codebase:

- **Web**: pre-rendered static HTML that hydrates in the browser (SSR + hydration, no server). Pages carry their content without JavaScript, then become interactive. Deploys to any static host (Cloudflare Pages, GitHub Pages).
- **Desktop**: a client-side-rendered (CSR) bundle built with Trunk and loaded by Tauri v2 (Windows, macOS, Linux).

The example app has a top bar, routed Dashboard (`/`), Analytics (`/analytics`), and About (`/about`) pages, interactive item management, Undo/Redo, a searchable Command Palette (`Ctrl+K`), SVG/HTML/share-link interchange, `spodeian-parallel` sweeps, bundled WGSL WebGPU shader support, Tauri v2 backend IPC commands, offline PWA support, and persistent storage built on the `spodeian-*` libraries. See [`ARCHITECTURE.md`](ARCHITECTURE.md) for deep technical details.

> **Web-only release?** Answer **No** to the Tauri desktop prompt (or pass `-d include_desktop=false`) for a pure serverless edge site: static SSR + WASM hydration only, with no Tauri, CSR, Trunk or mobile targets. This replaces the former `efficient-leptos-edge-template`.

---

## Choosing a Spodeian Template

| Template | Best For | Architecture | Compute, GPU & Native Target |
|---|---|---|---|
| **`efficient-leptos-template`** *(this repo)*, desktop mode (default) | Apps shipping **both** a pre-rendered website and a native desktop/mobile executable | 5 crates (`shared`, `app`, `web`, `ssg`, `desktop`) | Static SSR + WASM `hydrate` + Tauri v2 `csr` + native Rayon IPC commands + WGSL shader ready |
| **`efficient-leptos-template`** *(this repo)*, edge mode (`include_desktop=false`) | Pure zero-backend edge websites, SEO content, calculators, PWAs | 4 crates (`shared`, `app`, `web`, `ssg`) — zero desktop deps | Static SSR + WASM `hydrate` only, JSON-LD, `sitemap.xml`, Rayon SSR / SIMD128 WASM |
| **`efficient-egui-template`** | Custom 2D/3D viewports, CAD/audio/science GUIs, single-binary desktop+web apps | 4 crates (`shared`, `app`, `desktop`, `web`) + `spodeian-ui` | `wgpu` (default) / `glow`, native `winit` + `mimalloc`, `spodeian-parallel` (Rayon/WASM), WGSL shader ready |

---

## 🚀 Using this Template

### Option A: `cargo-generate` (Recommended)
```bash
cargo install cargo-generate
cargo generate --git https://github.com/Spodeian/efficient-leptos-template.git
# Pure serverless edge site (no Tauri, CSR or mobile):
cargo generate --git https://github.com/Spodeian/efficient-leptos-template.git -d include_desktop=false
```
Interactive prompts in [`cargo-generate.toml`](cargo-generate.toml) let you choose desktop mode (Tauri v2 `crates/desktop`, CSR) or edge mode (web only), keep or drop Android/iOS support in desktop mode (`include_mobile`: mobile build scripts, toolchain targets and the `mobile.yml` CI check), and keep or exclude offline PWA assets (`sw.js`, `manifest.json`), and Cloudflare Pages configuration (`wrangler.toml`, `_headers`, `deploy.sh`). With the Cloudflare configuration kept, `include_api` adds `crates/api`, a JSON API served from the same Worker under `/api/*`.

### Option B: GitHub Template
1. Click **"Use this template"** > **"Create a new repository"** on GitHub.
2. Clone your new repository and follow [Customizing for Your App](#-customizing-for-your-app).

---

## 🏛️ Architecture

```mermaid
graph TD
    Shared["crates/shared<br/>(models, serialization, page routes)"]
    App["crates/app<br/>(components, routes, storage, theme)"]
    Web["crates/web<br/>(browser entry: hydrate or csr, static assets, PWA)"]
    Ssg["crates/ssg<br/>(pre-renders routes to static HTML)"]
    Desktop["crates/desktop<br/>(Tauri v2 shell)"]
    Api["crates/api (optional)<br/>(JSON API on the Cloudflare Worker, /api/*)"]
    Api --> Shared

    App --> Shared
    Web --> App
    Ssg --> App
    Desktop --> App
```

- **`crates/shared`**: domain models (`AppConfig`, `AppPage`, `AppState`, `UndoStack`, `ParametricPreviewConfig`) and JSON/CSV/compressed-BSON/SVG/HTML/`#state=` share-link interchange.
- **`crates/app`**: the Leptos UI and routes (`/`, `/analytics`, `/about`, 404), with OpenGraph + canonical `PageMeta` per page, `CommandPaletteModal`, `UndoStack` (`Ctrl+Z`/`Ctrl+Y`), and `tauri_bridge`. Exactly one rendering feature is enabled per build: `ssr`, `hydrate` or `csr` (there is no default).
- **`crates/web`**: the wasm entry point (`hydrate()` or `start()`), `public/` assets (service worker, manifest, icons, self-hosted fonts, `_headers`) and the desktop Trunk `index.html`.
- **`crates/ssg`**: a native binary that generates every static route to HTML plus `sitemap.xml` and `robots.txt`, then finalises the site: it fills the service-worker precache list and build ID, and the CSP script hashes in `_headers`.
- **`crates/desktop`**: the Tauri v2 runner.
- **`crates/api`** (optional): a JSON API (`axum` on Cloudflare Workers via `workers-rs`). The Worker serves `target/site` as static files and runs Rust only for `/api/*`, so pages stay static, fast and offline-capable while the API sits on the same origin with no CORS. Request and response types live in `shared::api`, so client and server cannot drift. Endpoints: `GET /api/health` and `POST /api/items/summary`; errors are RFC 9457 `application/problem+json`.

### Rendering modes

| Target | Mode | Built with | Output |
|---|---|---|---|
| Web release | SSR (static) + hydration | `scripts/build-web.sh` (cargo-leptos + `ssg`) | `target/site` |
| Desktop | CSR | Trunk (`Trunk.toml`) via Tauri | `crates/web/dist` |

Hydration safety rule: the first client render must match the server HTML. Defaults render first; saved theme and state load afterwards in an effect (`client_ready()` in `crates/app/src/client.rs`).

---

## ✨ Key Features

- **Static SSR + hydration** with content-hashed `/pkg/` bundles, byte-reproducible HTML, and auto-generated `sitemap.xml` + `robots.txt` (`crates/ssg`).
- **Interactive Analytics & Visualization (`/analytics`)**: SSR-safe reactive priority breakdown SVG bar chart and interactive damped harmonic waveform explorer (`ParametricPreviewConfig`) with `.svg` and printable `.html` report export.
- **Command Palette & Undo/Redo**: Searchable `CommandPaletteModal` (`Ctrl+K` / `Cmd+K`), `"Clear Completed"` batch action, and 64-step `UndoStack<ItemCollection>` (`Ctrl+Z` / `Ctrl+Y` + navbar controls).
- **Persistence on `spodeian-cache`**: preferences and blobs go through `PreferentialStore` (localStorage, IndexedDB or Cache API chosen per value); items go through a write-through `AsyncTieredStore` with a bounded in-memory working set. Failed saves are surfaced to the user rather than swallowed. State saved by 0.1.x is migrated automatically on first load.
- **Data Interchange & Shareable URLs**: JSON (full `AppState` and standalone `ItemCollection` fallback), RFC 4180 CSV, Zlib-compressed BSON, self-contained SVG charts, printable HTML reports, `#state=<base64url>` share hashes, and async `write_clipboard_text` confirmation.
- **Telemetry viewer** showing real `spodeian-telemetry` metrics and log entries, with export and clipboard confirmation only on success.
- **Offline PWA**: network-first navigations, cache-first hashed assets, and a precache list generated at build time. The cache is versioned per build.
- **Strict CSP & SEO**: no external hosts, no `unsafe-eval`. Inline pre-paint script (restoring both theme and dyslexia preferences before first paint without FOUT) is allowed by hash generated at build time, fonts (Atkinson Hyperlegible) are self-hosted, `<noscript>` guidance is included, and every page emits OpenGraph + canonical metadata.
- **Cross-Target Parallel Compute & Tauri IPC (`spodeian-parallel`, WGSL, Tauri v2)**: `ParametricPreviewConfig::sample_points` and `batch_harmonic_sweep` execute across OS Rayon threads in `ssg` and Tauri (`desktop_runtime_summary`, `compute_harmonic_sweep_native` IPC commands in `crates/desktop`) while compiling transparently to WASM SIMD128 in browsers; `PARAMETRIC_HARMONIC_WGSL_SHADER` provides WebGPU shader readiness and `crates/app/src/tauri_bridge.rs` exposes safe `invoke_tauri_command()` and `runtime_environment_label()`.
- **Accessibility**: skip link, `aria-current` navigation, inline SVG theme icons, modal focus trapping via `trap_tab_within_element` across all dialogs, dyslexia-friendly font option, recoverable `<ErrorBoundary>` alert view, and WCAG AA contrast for text colours enforced by automated tests.
- **Themes**: Dark, Warm Light, High Contrast Dark, and High Contrast Light applied before first paint via `spodeian-tokens` and `spodeian-leptos-ui`.

### Comparison vs. Official Leptos Starters

| Capability | `efficient-leptos-template` | Official `start-axum` | Official `start-trunk` |
|---|---|---|---|
| **Targets** | Static SSR + Hydration **and** Tauri v2 Desktop CSR | Axum SSR Server + Hydration | Client-Side CSR only |
| **Hosting** | Zero-backend static hosts (`crates/ssg` + auto `sitemap.xml`/`robots.txt` + `_headers`) & Desktop | Requires Rust server runtime | Static CSR only (empty shell HTML) |
| **Productivity & Analytics** | Built-in `/analytics` SVG charts, searchable `CommandPaletteModal` (`Ctrl+K`), & 64-step `UndoStack` (`Ctrl+Z`/`Ctrl+Y`) | None built in | None built in |
| **Persistence** | `spodeian-cache` + `spodeian-persist` (IndexedDB, LocalStorage, Cache API, CAS) with `schema_version` migration | None built in | None built in |
| **Interchange** | Built-in JSON, RFC 4180 CSV, Zlib-compressed BSON, SVG, printable HTML, & `#state=` share-link URL hashes (`spodeian-export`) | None built in | None built in |
| **Security & PWA** | Build-time `sw.js` precache & SHA-256 CSP inline-script hashing (`spodeian-web-utils::pwa`) | None built in | Manual config |
| **A11y & Resilience** | Modal Tab trap (`spodeian-leptos-ui`), dyslexia toggle, `<ErrorBoundary>` recovery, WCAG AA contrast tests | Minimal starter markup | Minimal starter markup |
| **Observability** | Live `spodeian-telemetry` ring-buffer modal & Criterion serialization benchmarks | Standard tracing setup | Standard console logging |

---

## 🛠️ Build Requirements

- **Rust**: managed by [`rust-toolchain.toml`](rust-toolchain.toml) (includes `wasm32-unknown-unknown`).
- **Web release**: `scripts/build-web.sh` installs pinned `cargo-leptos` (0.3.4) and a `wasm-bindgen-cli` matching `Cargo.lock`. It also needs **Binaryen (wasm-opt, a recent version)** and **Sass** on `PATH`, because cargo-leptos downloads of both can be blocked on locked-down networks.
- **Desktop**: [Trunk](https://trunkrs.dev) and `cargo install tauri-cli`.
- **Node.js** (see [`.node-version`](.node-version)) for Wrangler previews and Cloudflare Pages.

---

## 🚀 Development Quickstart

### Web (pre-rendered release)
```bash
bash scripts/build-web.sh   # builds target/site
npx wrangler dev            # site + /api/* on http://localhost:8787, as deployed
```
Without `crates/api`, `npx wrangler dev --assets target/site` (or any static file server) serves the site.

### Desktop (Tauri, CSR)
```bash
cargo tauri dev
```

### Mobile (Tauri, Android and iOS)
```bash
bash scripts/build-android.sh --apk   # needs the Android SDK and NDK (ANDROID_HOME, NDK_HOME)
bash scripts/build-ios.sh             # needs macOS with Xcode
```
The first run generates the native projects in `crates/desktop/gen/android` and `crates/desktop/gen/apple` (`cargo tauri android init` / `cargo tauri ios init`); commit them with the app. Use `cargo tauri android dev` or `cargo tauri ios dev` to run on a device or emulator.

### Tests
```bash
# Native tests (server-rendering code and logic)
cargo test --workspace --exclude desktop --features app/ssr

# Browser tests (headless Chrome or Firefox, needs wasm-bindgen-cli matching Cargo.lock)
cargo test -p web --features csr --tests --target wasm32-unknown-unknown

# End-to-end tests (Playwright) against the built site and API
cd e2e && npm ci && npx playwright install chromium && npx playwright test
```
[TESTING.md](TESTING.md) describes each test layer and what belongs in it.

### Lint (each rendering mode is checked separately)
```bash
cargo fmt --all -- --check && leptosfmt --check crates
cargo clippy -p shared -p app -p ssg --all-targets --features app/ssr -- -D warnings
cargo clippy -p app -p web --target wasm32-unknown-unknown --features app/hydrate,web/hydrate -- -D warnings
cargo clippy -p app -p web --target wasm32-unknown-unknown --features app/csr,web/csr -- -D warnings
cargo clippy -p api --all-targets -- -D warnings && cargo clippy -p api --target wasm32-unknown-unknown -- -D warnings
```

---

## 📦 Deployment

### Cloudflare Pages
- **Build command**: `bash deploy.sh`
- **Build output directory**: `target/site`
- `_headers` (security and cache headers) is generated into `target/site`. `404.html` is served with status 404.

### GitHub Pages
[`.github/workflows/static.yml`](.github/workflows/static.yml) builds with `scripts/build-web.sh` and deploys `target/site`.

### Desktop
```bash
cargo tauri build
```
Bundles are written to `target/release/bundle/`. The desktop build does not precache anything (the placeholders in `sw.js` are left unfilled), because assets are served by Tauri.

### Releases (`.github/workflows/release.yml`)
Push a tag matching the workspace version in `Cargo.toml` (for example `git tag v0.3.0 && git push origin v0.3.0`). The workflow builds every release type the project includes and attaches them to a **draft** GitHub release for you to review and publish:

| Release type | Artifact |
|---|---|
| Desktop | Tauri installers: Windows `.msi` and `.exe` (NSIS), macOS arm64 and x64 `.dmg`, Linux `.deb`, `.rpm` and `.AppImage` |
| Web | the built site as `<name>-<version>-web.zip` |
| Android | APK (`-unsigned.apk` without signing secrets) |
| iOS | simulator `.app` as `-ios-simulator.zip` |

Run the workflow by hand (**Actions → Release → Run workflow**) to build everything as workflow artifacts without tagging. A tag that does not match the version fails before anything is built.

**Signing.** Android APKs are signed when the `ANDROID_KEYSTORE_BASE64` (a base64-encoded keystore), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD` secrets are set, and published as `-unsigned.apk` otherwise. Desktop builds are unsigned, so Windows SmartScreen and macOS Gatekeeper warn on first launch. iOS releases carry a simulator build; signed device builds need an Apple developer team (`DEVELOPMENT_TEAM`) and are built locally (`cargo tauri ios build` with your team set in `tauri.conf.json`).

---

## 🧩 Customizing for Your App

1. Rename the workspace and metadata in [`Cargo.toml`](Cargo.toml), `[[workspace.metadata.leptos]]` and `wrangler.toml`.
2. Replace `Item` and `ItemCollection` in [`crates/shared/src/models.rs`](crates/shared/src/models.rs) with your domain models.
3. Add pages: add a variant to `AppPage` and a route in [`crates/app/src/lib.rs`](crates/app/src/lib.rs). Use `SsrMode::Static(StaticRoute::new())` for anything that should be pre-rendered, and give it a `PageMeta`.
4. `tauri.conf.json` starts with `productName` set to the project name and `identifier` set to `com.example.<project-name>`, which keeps the app's data folder and Android package separate from other apps. Change the `com.example` part to your own reverse domain before publishing. Then update `manifest.json`, the window title in `tauri.conf.json`, the `_headers` CSP (add any hosts you really need) and the `storage` namespace in `crates/app/src/storage.rs`.
5. **Add API endpoints** (projects with `crates/api`): put the request and response types in [`crates/shared/src/api.rs`](crates/shared/src/api.rs), so the client and the server share them; add the handler and its route in [`crates/api/src/lib.rs`](crates/api/src/lib.rs), returning `ApiError` for failures so every error is an RFC 9457 problem; then add its cases to [`crates/api/tests/api_tests.rs`](crates/api/tests/api_tests.rs). Storage (KV, D1, R2) is a binding in `wrangler.toml`, read from `env` in `crates/api/src/worker.rs` and passed to the router as state, so the routes stay testable without Cloudflare.

---

## 🔄 Upgrading from 0.1.x

- Web builds no longer use `trunk build`; use `scripts/build-web.sh`. The output directory is `target/site`, not `crates/web/dist` (still used for desktop).
- Rendering features (`ssr`, `hydrate`, `csr`) have no default: pass one explicitly. The workspace-wide `--all-features` no longer applies.
- `AppConfig.active_page` was removed; the router owns the current page. `shared::telemetry` was removed in favour of `spodeian-telemetry`.
- `storage-bridge.js` was removed; storage is now Rust (`spodeian-cache`). Existing saved state migrates automatically.
- CDN fonts were removed; the CSP forbids external hosts. If you add any, extend `_headers`.
- Cloudflare Pages: change the output directory to `target/site`.

---

## 🧪 Testing & Quality Assurance

[TESTING.md](TESTING.md) lists every test layer (unit and property, app, API, browser, end-to-end, benchmarks), what each one proves and how to run it. CI runs all of them on every push and pull request (benchmarks are compiled there, not timed).

---

## 📄 License

Licensed under the [PolyForm Noncommercial License 1.0.0](LICENSE.md). You may use,
change and share this software for any noncommercial purpose. For a
commercial license, contact [Spodeian](https://github.com/Spodeian). Earlier
releases keep the license they were published under.

Projects generated from this template inherit the PolyForm Noncommercial
License unless Spodeian grants otherwise.
