# Testing

Each layer tests what only it can see, and the fast layers carry the edge cases. A failure should point at one layer: if an end-to-end test is the only one that catches a bug, add a faster test for it too.

| Layer | What it proves | Where | Run |
|---|---|---|---|
| Unit and property | Models, export formats, validation rules and their invariants (`proptest` generates the inputs) | `crates/shared/tests`, `crates/ssg/src` | `cargo test -p shared -p ssg` |
| Component and render | Components render the right HTML on the server; state changes do what they say | `crates/app/tests` | `cargo test -p app --features ssr` |
| API (HTTP) | Every route: status, headers, typed body, RFC 9457 errors, body and item limits. Requests go through the real `axum` router in-process, no network | `crates/api/tests` | `cargo test -p api` |
| Browser (wasm) | DOM, routing and IndexedDB storage in real headless browsers | `crates/web/tests` | `cargo test -p web --features csr --tests --target wasm32-unknown-unknown` |
| End-to-end | The built site served the way production serves it (`wrangler dev`): pages render without JavaScript, hydrate without errors, keep data across reloads, pass axe WCAG 2 A/AA checks in all four themes; the API answers through the Workers runtime | `e2e/tests` | see below |
| Benchmarks | Export speed for 100 items (Criterion), so regressions are measured, not guessed | `crates/shared/benches` | `cargo bench -p shared` |

All native tests at once (what CI runs, with retries for flaky tests):

```bash
cargo nextest run --workspace --exclude desktop --features app/ssr
```

## End-to-end tests

```bash
bash scripts/build-web.sh      # build target/site first
cd e2e
npm ci
npx playwright install chromium
npx playwright test            # starts wrangler dev itself on port 8788
```

`playwright test --ui` opens the interactive runner, and a failed run in CI uploads the HTML report with traces (`playwright-report`).

Rules the suite follows, worth keeping as it grows:

- **Wait for state, never for time.** The app sets `data-client-ready="true"` on `<body>` once it has hydrated and loaded storage; tests wait for that instead of sleeping.
- **Find elements the way people do**: by role, label and visible text, not CSS classes. A test that breaks when the markup is restyled is testing the wrong thing.
- **Any console error fails the test.** Hydration mismatches, panics and failed requests surface there first.
- **Keep edge cases in the fast layers.** `e2e/tests/api.spec.ts` only proves the deployed wiring; the input-validation cases live in `crates/api/tests`.

## Coverage

```bash
cargo llvm-cov nextest --workspace --exclude desktop --features app/ssr --html
```

CI uploads the HTML report as the `coverage-report` artifact. Coverage shows what no test runs; it does not show what is tested well, so there is no threshold to chase.
