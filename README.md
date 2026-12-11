# Tradora

Tradora is a Flutter mock trading app: **watchlists**, **live prices**, a **buy/sell ticket** and **holdings** — driven by a simulated market feed, with no backend.

```bash
flutter pub get && flutter run
```

Flutter stable (built with 3.32 / Dart 3.8). Runs on iOS, Android, macOS and web. No keys, accounts or services. The only dependencies are `flutter_riverpod` and `shared_preferences`.

## The four features

| Tab | What it does |
|---|---|
| **Market** | All 10 stocks, live. Last price, change, change %, green/red flash on every tick, a "market pulse" breadth card, and a **Feed settings** sheet (tick rate, live ticks/s, reset demo account). |
| **Watchlist** | Multiple lists (create / rename / delete), stock picker, drag-to-reorder, remove with Undo, live rows, saved across restarts. Tap a row → ticket. |
| **Ticket** | Buy/Sell + whole-number quantity, live LTP and projected value, inline validation, fills at the LTP *at the moment of the tap*, then a confirmation screen. |
| **Holdings** | Qty, avg cost, LTP, current value, P&L (₹ and %), a summary card on top, sort by P&L / symbol / value. Tap a row → ticket on Sell. |
| **Orders** | Wallet balance and order history (extra, so the effect of a trade is visible). |

Demo account: ₹10,00,000 cash, no holdings. *Feed settings → Reset demo account* returns to that.

## Architecture

Feature-first folders; each feature has `domain` (pure Dart), `data`, `application` (Riverpod) and `presentation`.

```
lib/
├── main.dart                     opens storage, wires ProviderScope
├── app/                          MaterialApp, tab shell, floating nav bar
├── core/
│   ├── money/                    Money (integer paise), Percent, ₹ formatting
│   ├── storage/                  KeyValueStore (SharedPrefs / in-memory)
│   ├── theme/ utils/ widgets/    design tokens, shared widgets
└── features/
    ├── market/                   feed → QuoteBoard → UI   (the realtime core)
    ├── watchlist/
    ├── portfolio/                account (wallet, holdings, orders), OrderEngine
    ├── ticket/                   TicketDraft (pure validation), ticket UI
    ├── holdings/                 valuation, sorting, summary
    └── orders/
```

State management is plain Riverpod (`Notifier`, `Provider`) — no code generation. Business rules (`OrderEngine`, `TicketDraft`, `Valuation`, sorting) are pure functions with no Flutter imports, so the UI and the controllers share one implementation and tests need no widgets.

## Realtime behaviour

```
MockMarketFeed ──ticks──▶ QuoteBoard ──per-symbol ValueListenable──▶ LiveQuoteBuilder (one per cell)
 (single source)           (latest price + coalescing)                 └─ PriceFlash (RepaintBoundary)
```

- **One source of truth.** The feed is the only producer of prices (`MarketFeed` is an interface; the mock is swappable for a real socket). Every screen reads from `QuoteBoard`, so the same stock shows the identical price everywhere, and returning to a screen shows the current price immediately.
- **Bound by symbol, not by position.** Rows use `ValueKey(symbol)` and subscribe to that symbol's `LiveQuote`, so reordering or removing rows can never attach a price to the wrong stock.
- **Only affected cells rebuild.** A tick updates one `LiveQuote`; only widgets listening to that symbol rebuild (verified in `test/widgets/live_quote_test.dart`).
- **Coalesced to the frame.** Each `LiveQuote.value` is always the freshest price, but listeners are notified at most **once per symbol per frame**. 1,000 ticks in one frame → one rebuild, showing the latest price. No frames are scheduled when nothing is listening (e.g. app in background, or a stock not on screen).
- **Orders use the freshest price**, read synchronously at submission (`QuoteBoard.latest`), not whatever was last painted.
- **Realistic feed.** Per-stock Poisson arrivals, mean-reverting random walk on the ₹0.05 tick size, ±10% circuit band, time deltas clamped so a paused app doesn't produce a jump.

**Changing the tick rate** (default 2 ticks/sec/stock):

- In the app: Market → ⚙︎ **Feed settings** → pick 1 / 2 / 5 / 10 / 25 / 50 per second per stock (50 × 10 stocks = **500 ticks/s**; the sheet shows live ticks/s vs. UI refreshes/s).
- At launch: `flutter run --dart-define=TICKS_PER_SECOND=25`

Measured on the iOS simulator (debug build) at 2 and 50 ticks/s/stock: build time p95 ≈ 5–7 ms, raster p95 ≈ 1–1.5 ms, no frame over 33 ms in steady state.

## Money

- `Money` is an `extension type` over an **integer number of paise**. No `double` ever touches a price, balance or order value — not in parsing, arithmetic, comparison or formatting.
- Division (average cost, percentages) is integer division with **half-away-from-zero** rounding; percentages are basis points (`Percent`).
- Indian digit grouping: `₹12,34,567.89`.
- **Cost-basis rule:** a holding stores `quantity` and `averageCost` (rounded to the paisa). `invested = quantity × averageCost`. A buy re-averages; a sell never changes the average. Because the portfolio summary sums the *same* per-row numbers, **the summary always equals the sum of the rows exactly** — no rounding drift.

## Validation and edge cases

- Quantity is parsed strictly as a whole number: `0`, `-3`, `1.5`, `2.0`, empty, non-numeric and absurdly large values each give a specific inline message; submit is disabled meanwhile.
- Buy: checks `quantity × LTP` against the wallet; Sell: checks the held quantity. The check re-runs on every keystroke **and every tick**, so a price rise can make an affordable order unaffordable while the form is open. The same check runs again at submission, authoritative on the fresh price.
- Double-tap on Submit can't place two orders; selling to zero removes the holding; watchlist names are trimmed, limited to 24 characters and unique (case-insensitive).
- **Persistence:** watchlists (`watchlists.v1`) and the account — wallet, holdings and order history in one snapshot (`account.v1`) — so a trade is a single atomic write. Corrupt or unreadable data is set aside under `<key>.corrupt` and the app starts clean instead of crashing; unknown or duplicate symbols are dropped on load. A failed disk write shows a snackbar and keeps the in-memory state.
- Text scale is clamped (0.9–1.25×) and price cells scale down rather than overflow.

## Brief scenarios → where they live

| Scenario | Implementation | Test |
|---|---|---|
| Watchlists restore on restart | `WatchlistRepository`, `watchlistsProvider` | `watchlist_flow_test` (drag + restart), `watchlist_controller_test` |
| Reorder keeps the right price on the right row | `ValueKey(symbol)` + `LiveQuoteBuilder` | `watchlist_flow_test` "after a reorder…" |
| Removed stock stops updating / gone after restart | `LiveQuote.isObserved`, repository | `watchlist_flow_test` "removing a stock…" |
| Same stock in two lists → identical prices | single `QuoteBoard` | `watchlist_flow_test` "same stock in two…" |
| Empty watchlist / no lists / no holdings | `EmptyState` | `watchlist_flow_test`, `holdings_flow_test` |
| Tap row opens ticket (Buy from lists, Sell from holdings) | `TicketScreen.open` | `ticket_flow_test`, `holdings_flow_test` |
| Fractional / negative / zero blocked inline | `QuantityParse`, `TicketDraft` | `ticket_flow_test`, `order_engine_test` |
| Insufficient balance / over-selling | `OrderEngine.validate` | `ticket_flow_test`, `order_engine_test` |
| Fills at LTP at submission | `AccountController.placeOrder` | `account_controller_test`, `ticket_flow_test` |
| Holdings re-sort live; summary = Σ rows | `holdings_view.dart`, `HoldingsList` | `holdings_view_test`, `holdings_flow_test` |
| 50+ ticks/s smooth | coalescing in `QuoteBoard` | `quote_board_test`, `live_quote_test`, `holdings_flow_test` |

## Tests

```bash
flutter analyze
flutter test        # 100+ tests: unit, controller and widget level
```

Widget tests run the real app against a hand-driven `FakeMarketFeed` and an in-memory store, so they are deterministic. They load Roboto from the Flutter SDK so text metrics match a device.

## Notes and trade-offs

- **System font.** The design reference uses a rounded geometric sans; fonts are not bundled so the project works offline with `flutter pub get` alone. Swapping one in is a change to `AppText` only.
- **Mock "previous close".** Each stock has a fixed previous close (its starting price in `Instruments`); the feed random-walks around it, so change / change % are always measured against that constant and the ±10% circuit band is anchored to it too.
- Order history keeps the latest 500 orders.
- Single currency (₹), single demo account, market orders only — by design for the scope.
