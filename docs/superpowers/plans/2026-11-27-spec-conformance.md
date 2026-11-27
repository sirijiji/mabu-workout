# Mabu Workout — spec conformance plan (2026-11-27)

The 2026-11-16 build (13 commits, 34 tests) covers the skeleton of the app.
This plan closes the gap between that build and the "Night Dojo" spec, one
failing test at a time.

## Gaps found in the existing build

| # | Area | Gap | Fix |
|---|---|---|---|
| 1 | Data | Repository uses `DateTime.now()` for today/streak/day totals — day grouping cannot be tested deterministically | Inject `DateTime Function() clock` into `SessionRepository` (default `DateTime.now`), feed it from `main` |
| 2 | Data | `DayTotal` has no value equality | Add `==`/`hashCode`/`toString`; test |
| 3 | Data | No test for month-rollover streaks (local dates, never UTC) | Tests |
| 4 | Timer | Countdown driven by `Timer.periodic` cancellation drift (a late tick can skip "1") | Compute remaining from the injected clock; finish at a real timestamp |
| 5 | Timer | Second "countdown" after frame stalls | `_countdown <= 0` guard |
| 6 | Timer | Record detection uses `>=` and ignores `NEW RECORD` text semantics | `>` best (a tie is not a new record); ring turns green; label fades in (one-shot `AnimatedOpacity`) |
| 7 | Timer | No continuous `AnimatedContainer` colour transition for the ring | `TweenAnimationBuilder` (one-shot, 300 ms) |
| 8 | Timer | Actions after "Done" while the save dialog is open (e.g. a second back press) show a second dialog / re-freeze | Only from live states; ignore actions once frozen or once the dialog is up; `_save` guarded |
| 9 | Timer | Wakelock failure mid-hold (async) could surface an unhandled error | Retry once, then swallow; never interrupt the hold |
| 10 | Timer | Back during countdown behaves by accidental PopScope logic | Explicit: countdown → free pop; running → ask |
| 11 | Timer | System back tested only through `handlePopRoute` | Add a platform-channel test that sends the real `popRoute` engine message (Android back / predictive back) |
| 12 | History | Spec order: chart **above** emptied/blanks on fresh install | Bars always visible; empty state below the bars |
| 13 | History | Day groups formatted `yyyy-MM-dd - total`; delete prompt copy | Exact spec strings; "Delete this hold?" → spec question |
| 14 | Train | No screenshot/semantics contract for Best/Streak/Today labels | Keys + tests for zeros on fresh install |
| 15 | Settings | Denied permission → snackbar + revert already; no test | Tests for granted & denied; `setEnabled` returns false on plugin errors |
| 16 | Splash | 2 s minimum done; no test that shell waits for DB | Test |
| 17 | Assets | Barlow OFL fonts bundled **without** licence files | Add `assets/fonts/OFL.txt` for both families |
| 18 | Assets | Icon / native splash unverified against the spec | Verify `#0F172A`, ember 馬步; regenerate |

## Order of work (each step: failing test → minimal code → green → commit)

1. Repository clock injection + `DayTotal` equality + rollover tests.
2. Timer: clock-driven countdown; record ring; freeze/race guards; wakelock resilience.
3. Train: keys + zeros test; snackbar test through the real timer flow.
4. History: bars-over-empty-state, spec strings, zero stub test.
5. Settings: granted/denied tests.
6. Splash + platform-channel back test.
7. Assets, licences, README, analyze, full suite, release APK.

## Progress log

- Step 1 done (`3ff4056`): repository clock injection, `DayTotal` equality, rollover streak tests.
- Step 2 done (`07f25d0`): clock-driven countdown that ends on a real instant, frozen save, retryable save snackbar, ember→green ring, wakelock retry, `main-readout` key shared by countdown and hold.
- Step 3 done (`888a1e7`): Train keys (`stat-Best` / `stat-Streak` / `stat-Today`), "0 days" copy, clock + wakelock threaded from `main` → shell → train → timer, end-to-end save/snackbar test.
