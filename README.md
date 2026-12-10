# Hyperliquid wallet monitor

Watches a fixed list of Hyperliquid wallets. It shows their perp fills live, lets you scroll back through history, and raises an alert when a fill crosses a per-wallet USD threshold. Sign-in is a demo profile picker. Each profile has its own rules, inbox, and alert checkpoints.

```sh
flutter run            # or: flutter run -d chrome
flutter test
```

Wallets are configured in `lib/core/config/wallet_config.dart`.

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

`test/` mirrors `lib/`. The feed repository tests use a fake HTTP server, so they cover the gap-recovery and pagination logic without a network. The socket tests inject a fake `WebSocketChannel` (`HyperliquidSocket(connect: ...)`) to cover subscribing, snapshots, unknown wallets, server close, error frames and going offline. `RateLimiter` runs on a fake clock. Routing tests run the real `GoRouter` with an offline session: a wallet link opened while signed out continues after sign-in, Cancel drops it, unknown wallets show an error with a way back, and a forged `?from=` can't leave the app. `FillBuffer`, `SyncGaps` and the saved trade filters have their own unit tests. The widget tests pump the wallet tile, status banners and footer with the real JSON text configs (`test/widget_helpers.dart`).

## Verification

```sh
flutter analyze
flutter test
flutter build web --release && python3 tool/serve_web.py   # http://localhost:8080
```

### Performance

- **Frames.** `FrameStats` (started in `main`) records build and raster time for every frame. Diagnostics (the profile menu on the watchlist) shows the frame count, frames over the 16.7ms budget, and the worst build and raster times. Reset, scroll a busy wallet for a while, then read the numbers. Use a profile build (`flutter run --profile`); debug builds are several times slower.
- **Web first paint.** `web/index.html` records the browser's first contentful paint and Flutter's `flutter-first-frame` event. Both are logged to the console as `[perf] ...` and shown on Diagnostics. Measure on a release build served by `tool/serve_web.py`, with the cache disabled for a cold load.
- **Network.** Diagnostics also shows REST weight used in the last minute and, per wallet, history fetch and parse times.
- **Opening a wallet.** The first time a wallet's trade list draws a row, Diagnostics → Timings (and the console) records the total time from opening the wallet. When the rows came from the API, it is split into API wait, JSON parse and render. Rows already in memory from the socket snapshot are recorded as such.

#### Measured

| What | Result | Context |
| --- | --- | --- |
| Web cold load, Flutter first frame | 480 ms | Release build served by `tool/serve_web.py`, browser cache disabled, one run, Apple Silicon Mac, localhost |
| Web cold load, first contentful paint | 520 ms | Same run |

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
- **Resume refreshes only what is on screen.** Coming back to the foreground reconnects the socket, and its snapshot catches every wallet up, with gaps recovered from REST. The wallet page that is open also refetches its latest page right away. Other wallets don't, to save REST weight.
- **Alert checkpoint and rule activation use exchange time.** The checkpoint per profile and wallet is the newest fill time processed plus the fill keys (`tid:oid`) at that millisecond, so a redelivered fill is recognised even when several share a timestamp. Snapshots and backfills advance it without alerting. Enabling a rule (or changing its threshold) stamps the rule with that checkpoint time, not the device clock, so a phone clock that is off can't hide or admit fills.
- **Reset session is a forced sign-out, not a data wipe.** It simulates an expired session: the profile's socket, timers and requests stop, and late responses are dropped. Rules, inbox and checkpoints stay, so signing back in doesn't re-alert old fills.
- **Concrete over clever in the feed.** Fill lists are rebuilt rather than mutated so the list on screen never changes under the user, and equality uses a version number instead of comparing up to 10k rows.
