# Hyperliquid wallet monitor

Watches a fixed list of Hyperliquid wallets. It shows their perp fills live, lets you scroll back through history, and raises an alert when a fill crosses a per-wallet USD threshold. Sign-in is a demo profile picker. Each profile has its own rules, inbox, and alert checkpoints.

## For reviewers

### Requirements

Flutter 3.50.1 (stable channel; Dart 3.14 or newer). From the repository root:

```sh
flutter pub get
flutter analyze
flutter test        # 175 unit and widget tests, no network needed
```

The monitored wallets are listed in `lib/core/config/wallet_config.dart`. Edit the list and restart the app to watch other addresses (at most five).

### Run on web

```sh
# Development
flutter run -d chrome

# Release build, served like a real static host (what the web timings below use)
flutter build web --release --wasm
python3 tool/serve_web.py          # http://localhost:8080
```

Wallet links on web are ordinary paths, e.g. `http://localhost:8080/wallets/0xf5d81a135f756ca16544e53c20fc20643ec3ad53`. Direct loads and refreshes work because `serve_web.py` serves `index.html` for unknown paths. A static host needs the same fallback.

### Run on Android

```sh
flutter devices                         # find the device or emulator id
flutter run -d <device-id>              # debug
flutter run --profile -d <device-id>    # for timings

# Or install a debug APK
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk

# Open a wallet link (app closed, in the background, or open on another screen)
adb shell am start -a android.intent.action.VIEW \
  -d "walletdemo://wallets/0xf5d81a135f756ca16544e53c20fc20643ec3ad53"

# On-device tests (real Hyperliquid API)
flutter test integration_test/app_flow_test.dart -d <device-id>
flutter drive --profile --no-dds -d <device-id> \
  --driver=test_driver/perf_driver.dart \
  --target=integration_test/scroll_perf_test.dart
```

### Run on iOS (not tested by me)

**I could not test on iOS.** I don't have an iPhone, and the Mac I used has no Xcode. Please run it on your side. The project is set up for it: the `walletdemo` URL scheme is registered in `ios/Runner/Info.plist`, and links go through the same `app_links` and Dart validation as on Android.

```sh
open -a Simulator
flutter run -d <simulator-id>           # installs CocoaPods dependencies on first run
xcrun simctl openurl booted "walletdemo://wallets/0xf5d81a135f756ca16544e53c20fc20643ec3ad53"
```

### What I tested on each platform

| Platform | Where | What |
| --- | --- | --- |
| Web | Chrome on an Apple Silicon Mac | Release `--wasm` build served by `tool/serve_web.py`. Cold loads measured in headless Chrome with the cache disabled, locally and with 4G network emulation: first contentful paint, Flutter's first frame, and wallet link to first trade row (see [Performance](#performance)). A wallet path loaded directly and refreshed. |
| Android | Samsung Galaxy S25 Ultra, Android 17, over USB, Wi-Fi | `integration_test/app_flow_test.dart` passes: a wallet link while signed out continues after sign-in, real fills load, the Sell filter and the screen survive background and resume (the socket pauses and reconnects), unknown and malformed links show an error with a way back, and sign-out returns to sign-in. Profile-build frame timings while scrolling 2,000+ real fills and while filtering during live updates: 1 frame over the 8.3 ms (120 Hz) budget in each run (see [Scrolling and filtering on Android](#scrolling-and-filtering-on-android)). Time from opening a wallet to its first trade row, split into API wait, parse and render. |
| iOS | Not tested | No device or Xcode available. See above. |
| All | `flutter test` (Dart VM) | 175 unit and widget tests: merging and deduplication, gap recovery and pagination against a fake server, socket reconnect and heartbeat, rate limiting, exact threshold matching, alert checkpoints, profile isolation, routing and link validation. |

### Known gaps

- **iOS was not run** (see above).
- **The OS step of a link isn't covered by an automated test.** The integration test hands the link to the same `openAppLink` function the `app_links` stream calls, so the Android intent or iOS URL-scheme delivery itself is checked by hand with the `adb` / `simctl` commands above.
- **Alerts aren't crash-proof.** The inbox and alert checkpoints are saved in 500 ms batches and on pause, sign-out and close. A crash inside that window can lose the newest alert. It can't produce a duplicate, because the checkpoint is lost along with it. Crash-proof delivery is out of scope in the brief.
- **History is limited by the API.** Hyperliquid keeps only each wallet's latest 10,000 fills. Older activity isn't available, and a gap that reaches past that limit is shown as unrecoverable, not hidden.
- **A hidden browser tab pauses monitoring on web**, the same as backgrounding on mobile. This is a deliberate trade-off; see [Trade-offs](#trade-offs).
- **The wallet list is set at build time.** Changing it means editing `wallet_config.dart` and restarting. An add/remove wallet UI is out of scope in the brief.

The design decisions behind these are in [Trade-offs](#trade-offs) at the end.

### Network

Endpoints live in `lib/core/config/environment.dart` and are picked at build time. Mainnet is the default.

```sh
flutter run --dart-define=HL_NETWORK=testnet
flutter run --dart-define=HL_INFO_URL=https://my-proxy/info --dart-define=HL_WS_URL=wss://my-proxy/ws
```

## Layout

```
lib/
  main.dart                 loads text configs, builds storage, AuthBloc, SessionBloc
  app/                      composition root; the only code that knows every feature
    app.dart                MaterialApp, lifecycle, deep links, alert banner
    config/                 app_text.json, AppTexts (loads and provides every text config)
    routing/                go_router config and destination helpers
    session/                MonitorSession (one per sign-in), SessionBloc, SessionGate
  core/                     shared code; imports no feature
    config/                 wallet list and registry, core_text.json, JSON loader
    hyperliquid/            socket, rate limiter, fill parsing
    network/                ApiClient (Dio transport, error mapping)
      entities/  errors/  models/   Fill, SocketState, ApiException, FillModel, ...
    storage/  clock/  utils/  widgets/
  features/
    auth/          domain (DemoProfile)       presentation (AuthBloc, sign-in page)
    trades/        domain (FeedSnapshot, SyncGap, GapReason, FeedTimings)
                   data (WalletFeedRepository; FillsRemote (REST calls), FillsPager, FillBuffer, SyncGaps)
                   presentation (WalletFeedBloc, TradeFeedBloc, wallet page + widgets)
    alerts/        domain (entities, rules/threshold_rules, rules/alert_matcher)
                   data (JSON models, AlertsRepository)
                   presentation (AlertsBloc, AlertRuleFormBloc, inbox and settings pages)
    connection/    presentation (ConnectionBloc, badge, banner)
    watchlist/     presentation (watchlist page, wallet tile)
    diagnostics/   presentation (diagnostics page)
```

Inside a feature:

- **domain** holds plain Dart entities and pure rules, with no Flutter and no I/O.
- **data** holds the JSON models and the repositories that talk to the API and storage.
- **presentation** holds the blocs, pages, and widgets.
- **config** holds the feature's `<feature>_text.json`.

One type per file: every entity, enum, error, model and public widget has its own file, named after it. The exceptions are a widget with its `State`, and a bloc's sealed event family, which stays in its events file (its private events have to live in the same library).

## UI text

No user-facing string is written in Dart. Each feature keeps its text in `config/<feature>_text.json`, and `data/models/<feature>_text_config.dart` parses it into a typed model (`AlertsTextConfig`, `TradesTextConfig`, ...). Each JSON section is its own class in `data/models/<feature>_text/`. Strings with `{placeholders}` become methods with typed named arguments, e.g. `inbox.titleWithUnread(n: 3)`, and a `{"one": ..., "other": ...}` value becomes a plural, e.g. `list.newTrades(n: 1)` gives "1 new trade".

`AppTexts.load()` parses every config once in `main` and provides them above the router. Widgets read them with `context.alertsText`, `context.coreText`, and so on.

Domain, data and core code never produce text. They return enums (`ApiError`, `SocketError`, `GapReason`, `ThresholdError`, `WalletConfigProblem`, `SignOutReason`), and each text model has an `of(...)` method that maps them to strings. To add a string: add it to the JSON, add the field to the model, and `test/app/config/app_texts_test.dart` checks that every file still parses.

Protocol strings stay in code because they must match exactly: API request types, JSON field names, storage keys, route paths and date patterns.

## How data flows

- `AuthBloc` only knows who is signed in, and persists that across launches. `SessionBloc` watches it. For each profile it builds a `MonitorSession`, which owns the socket, the API client, the repositories, and the blocs. On sign-out or a profile switch, it closes the old session.
- `SessionGate` wraps every signed-in route in the router. It provides the current session's blocs and repositories to the page. Pages read them from context and never reach into the session.
- The socket pushes fills to `MonitorSession`, which hands them to two places:
  - each wallet's `WalletFeedRepository`, which merges the socket snapshot, live fills, and REST history, and tracks and repairs gaps;
  - `AlertsBloc`, which runs `alert_matcher` against the profile's rules and checkpoints.
- `WalletFeedBloc` mirrors one repository for the watchlist and the badges. `TradeFeedBloc` is the wallet screen's filtered and anchored view of that same repository. Creating it attaches the wallet; closing it detaches the wallet.

`WalletFeedRepository` owns the coverage bookkeeping (what time range is complete) and delegates the mechanics: `FillsPager` walks `userFillsByTime`, `FillBuffer` dedupes and merges fills into a new newest-first list, and `SyncGaps` tracks ranges that may be missing.

## Tests

`test/` mirrors `lib/`. The feed repository tests use a fake HTTP server, so they cover the gap-recovery and pagination logic without a network. The socket tests inject a fake `WebSocketChannel` (`HyperliquidSocket(connect: ...)`) to cover subscribing, snapshots, unknown wallets, server close, error frames and going offline. `RateLimiter` runs on a fake clock. Routing tests run the real `GoRouter` with an offline session: a wallet link opened while signed out continues after sign-in, Cancel drops it, unknown wallets show an error with a way back, and a forged `?from=` can't leave the app. `FillBuffer`, `SyncGaps` and the saved trade filters have their own unit tests. The widget tests pump the wallet tile, status banners, footer, fill row and connection badge with the real JSON text configs (`test/widget_helpers.dart`). On-device tests are under `integration_test/` (see below).

## Integration tests (on a device)

These run the real app against the real Hyperliquid API.

```sh
flutter test integration_test/app_flow_test.dart -d <device-id>
```

`app_flow_test.dart` opens a wallet link while signed out, signs in and lands on that wallet, waits for real fills, sets the Sell filter, backgrounds and resumes the app (the socket pauses and reconnects, and the screen and filter are kept), opens an unknown wallet and a malformed link (error pages with a way back), and signs out. It passed on the Galaxy S25 Ultra. `scroll_perf_test.dart` is the frame-timing run above.

The link is handed to the same `openAppLink` function the `app_links` stream calls. The OS step itself (the intent or URL scheme reaching the app) is checked by hand with the `adb` / `simctl` commands in the checklist below.

## Verification

```sh
flutter analyze
flutter test
flutter build web --release --wasm && python3 tool/serve_web.py   # http://localhost:8080
```

### Performance

- **Frames.** `FrameStats` (started in `main`) records build and raster time for every frame. Diagnostics (the profile menu on the watchlist) shows the frame count, frames over the 16.7ms budget, and the worst build and raster times. Reset, scroll a busy wallet for a while, then read the numbers. Use a profile build (`flutter run --profile`); debug builds are several times slower.
- **Web build.** `--wasm` compiles to WebAssembly with the skwasm renderer on browsers that support WasmGC (Chrome/Edge 119+, Firefox 120+, Safari 18.2+); the same output keeps `main.dart.js` (CanvasKit) as the automatic fallback. skwasm renders on a worker thread only when the page is cross-origin isolated, so `tool/serve_web.py` sends `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: require-corp`; a real host needs the same two headers. Everything the app loads cross-origin allows this: the engine and Roboto on gstatic send CORP and CORS headers, the Hyperliquid REST API sends CORS headers, and WebSockets are not affected. The server also gzips (main.dart.js is 3.1 MB raw, 0.9 MB gzipped).
- **Web loading.** `web/index.html` paints a plain-HTML loading shell immediately and removes it on Flutter's first frame, and preconnects to the three hosts a cold load opens: www.gstatic.com (engine), fonts.gstatic.com (Roboto) and api.hyperliquid.xyz. Two costs stay outside the app's control: Hyperliquid's `/info` needs a CORS preflight per request (it rejects `text/plain` with 415 and sends no `Access-Control-Max-Age`), and it doesn't compress responses (a 2000-fill page is ~730 KB).
- **Web first paint.** `web/index.html` records the browser's first contentful paint and Flutter's `flutter-first-frame` event. Both are logged to the console as `[perf] ...` and shown on Diagnostics. Measure on a release build served by `tool/serve_web.py`, with the cache disabled for a cold load.
- **Network.** Diagnostics also shows REST weight used in the last minute and, per wallet, history fetch and parse times.
- **Opening a wallet.** The first time a wallet's trade list draws a row, Diagnostics → Timings (and the console) records the total time from opening the wallet. When the rows came from the API, it is split into API wait, JSON parse and render. Rows already in memory from the socket snapshot are recorded as such.

#### Measured

Cold loads in headless Chrome (puppeteer), cache disabled, signed in, Apple Silicon Mac. "4G" is Chrome's network emulation at 9 Mbit/s down, 1.5 Mbit/s up, 150 ms latency. Times are ms from navigation start, medians. "Before" is the JS build with the original `index.html` and an uncompressed server. "After" is the `--wasm` build with the loading shell, preconnects, gzip and cross-origin isolation.

| What | Before (local / 4G) | After (local / 4G) |
| --- | --- | --- |
| First contentful paint | 916 / 5,956 | 40–130 / 190 |
| Flutter first frame | 912 / 5,951 | 721–798 / 3,515 |
| Wallet link → first trade row | 1,230 / 6,191 | 872–1,014 / 3,892 |
| Bytes transferred (wallet link) | 5.4 MB | 3.0 MB |

On a cold wallet link the first rows come from the socket snapshot, about 400–500 ms after the wallet page opens. The REST history page lands about 1.1–1.2 s after the page opens: API wait about 1,100 ms (CORS preflight plus an uncompressed ~730 KB response), JSON parse about 15 ms, render about 10–20 ms. Waiting on the network dominates; parsing and rendering are small. The local "after" ranges come from separate clean runs. A later local run was slowed by a parallel compile on the same machine and isn't used.

#### Measured on Android

Samsung Galaxy S25 Ultra (SM-S938B), Android 17, profile build, Wi-Fi. One run, opening Trader 1 from the app log on 10 December 2026:

| What | Time |
| --- | --- |
| First trade row (already in memory from the socket snapshot) | 11 ms |
| REST history rows on screen (2000 fills) | 624 ms |
| of which API wait | 585 ms |
| of which JSON parse | 24 ms |
| of which render | 4 ms |

#### Scrolling and filtering on Android

Same phone (120 Hz display, so the frame budget is 8.3 ms), profile build, Wi-Fi, 10 December 2026. Trader 1 with 2,005 real fills loaded. The live socket stayed connected for the whole run, and 48 new fills arrived during it (2,005 → 2,053 rows), so both runs include real live updates.

```sh
flutter drive --profile --no-dds -d <device-id> \
  --driver=test_driver/perf_driver.dart \
  --target=integration_test/scroll_perf_test.dart
# writes build/scrolling.json, build/filtering.json, build/context.json
```

| What | Scrolling | Filtering while live |
| --- | --- | --- |
| What the test does | 12 flings down through the history and back up | Types the symbol (HYPE) letter by letter, toggles Buy / Sell / All and scrolls; 3 rounds |
| Frames | 2,547 | 1,094 |
| Frames over 8.3 ms (build or raster) | 1 | 1 |
| Build time, average / p90 / p99 / worst | 0.9 / 2.2 / 3.0 / 11.8 ms | 1.1 / 2.0 / 4.4 / 9.1 ms |
| Raster time, average / p90 / p99 / worst | 1.3 / 1.4 / 2.0 / 2.9 ms | 1.3 / 1.4 / 2.4 / 4.1 ms |

Why it stays cheap: rows have a fixed height (`SliverFixedExtentList`), so the list never measures off-screen rows. Live fills are merged into a new list at most every 150 ms. While you are scrolled down, new rows are held back behind the "N new trades" chip instead of being inserted above you. Filtering is one pass over at most 10,000 fills, and typing is debounced by 150 ms. The one slow frame in each run is a build spike, not raster work.

### Manual checklist

- All five configured wallets appear on the watchlist, each with a connection badge and its latest trade or an empty or waiting message.
- A wallet with no perp fills shows the empty state on the watchlist and on its page.
- Live trades appear at the top without the list jumping while you are scrolled down. A "new trades" chip appears instead.
- No duplicate rows after a reconnect: toggle airplane mode or kill the network, wait for "Reconnecting in Ns", then restore it.
- Alert thresholds: a fill exactly at the threshold alerts, one cent under does not. The comparison uses the API's decimal `px`/`sz` strings, not doubles (as doubles, 1000.02 × 7 is 7000.139999…). Invalid input such as negative numbers, text or empty is rejected with a message.
- Switching profiles shows that profile's own rules and inbox. Alerts from before the switch do not leak across.
- Relaunching (or refreshing on web) keeps the profile, rules, inbox and each wallet's symbol and side filters, and doesn't re-alert old fills. On mobile, relaunch also reopens the last screen; on web the browser URL is the source of truth.
- Deep links:
  - Web: open `http://localhost:8080/wallets/<address>` directly and refresh it.
  - Android: `adb shell am start -a android.intent.action.VIEW -d "walletdemo://wallets/<address>"`.
  - iOS simulator: `xcrun simctl openurl booted "walletdemo://wallets/<address>"`.
  - A bad link such as `walletdemo://nope` shows the link error page immediately, including when signed out. Android and iOS both hand every `walletdemo://` link to the app; Dart validates it.
- Back navigation follows go_router and the platform. Android back and iOS swipe pop the wallet page, and browser back works on web. A deep link with no history behind it goes back to the watchlist.

## Trade-offs

- **No repository interfaces or use cases.** Every repository has one implementation, and tests swap the HTTP client instead of the repository, which covers more real code. Blocs call repositories directly. An interface goes in the day a second implementation or a mock at that seam is needed.
- **No DI container.** `main` and `MonitorSession` wire things by hand and `SessionGate` provides them. With one composition root and a session lifecycle, explicit wiring is easier to follow than `get_it`, and session scoping falls out of the widget tree.
- **JSON text configs over `gen-l10n`.** Each feature owns its text next to its code, and the typed models give compile-time checked fields and arguments. There is one locale today. If the app gains more languages, moving the JSON to `.arb` files and `flutter gen-l10n` is mechanical, since call sites already go through typed accessors.
- **Enums instead of messages below the UI.** Data and core code return `ApiError`, `SocketError`, `GapReason`, etc. Tests assert on reasons rather than wording, and changing copy never touches logic.
- **History loads when a wallet is opened, not at startup.** The socket snapshot already gives every wallet its recent fills, which is all the watchlist needs. Fetching full history for five wallets at launch would spend REST weight (1200/min per IP, shared with paging and gap repair) and slow the first screen for data most users never scroll to. The first time a wallet page opens, it fetches one page; **Load older** at the end of the list pages further back. Each Load older probes with one page, uses it to measure how dense that period is, and either walks on to finish the window (keeping everything fetched) or resizes the window. One tap makes at most 8 requests.
- **Unrecoverable gaps stay visible.** The API keeps only each wallet's latest 10,000 fills. Gap recovery starts at a fill we already hold, so a response that begins later means the fills in between are gone. That range stays on screen as unrecoverable, with no Retry.
- **A hidden browser tab counts as backgrounded.** On web, Flutter reports a hidden tab (switching tabs, minimising the window) as `hidden`, and the app pauses as it does on mobile: the socket closes and live alerts stop until the tab is visible again, which then reconnects and refreshes. This follows "pause unnecessary work in the background" and "alerts apply while the app is in the foreground". If monitoring in a background tab were needed, the only change is to not pause on `hidden` when `kIsWeb` is true.
- **Leaving a wallet cancels its first load.** If you close a wallet before its history page arrives, that request is aborted, not left to finish in the background. The next visit loads it again. The "latest page" request is shared with gap recovery, so it is aborted only when nothing else is waiting on it.
- **Opening an alert goes to its wallet.** Tapping an inbox item, or View on the alert banner, opens the wallet and marks the alert read. The info button on an inbox item opens all its details (threshold, exact size and price, alert time).
- **Resume refreshes only what is on screen.** Coming back to the foreground reconnects the socket, and its snapshot catches every wallet up, with gaps recovered from REST. The wallet page that is open also refetches its latest page right away. Other wallets don't, to save REST weight.
- **Alert checkpoint and rule activation use exchange time.** The checkpoint per profile and wallet is the newest fill time processed plus the fill keys (`tid:oid`) at that millisecond, so a redelivered fill is recognised even when several share a timestamp. Snapshots and backfills advance it without alerting. Enabling a rule (or changing its threshold) stamps the rule with that checkpoint time, not the device clock, so a phone clock that is off can't hide or admit fills.
- **Reset session is a forced sign-out, not a data wipe.** It simulates an expired session: the profile's socket, timers and requests stop, and late responses are dropped. Rules, inbox and checkpoints stay, so signing back in doesn't re-alert old fills.
- **Concrete over clever in the feed.** Fill lists are rebuilt rather than mutated so the list on screen never changes under the user, and equality uses a version number instead of comparing up to 10k rows.
