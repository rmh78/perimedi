---
name: verify-perimedi
description: Use when driving or checking PeriMedi iOS UI from an agent, proving Cycle/Month/Trends/More behavior, or for /verify-perimedi. Maps each surface to A11yID and AppRobot. Do not invent identifiers.
disable-model-invocation: true
---

# Verify PeriMedi

Native iOS app. Proof is XCUITest on an iPhone Simulator through `control-perimedi`, not markdown. Identifiers live in `ios/PeriMedi/App/A11yID.swift`. The in-test harness is `ios/PeriMediUITests/AppRobot.swift`. Read `features/` for the surface you are about to touch, then drive it.

`--run-id` plus the simulator UDID is the isolation handle for agent `doctor`, `launch`, `drive`, and `cleanup`. Require `--run-id` on those commands. `verify` takes no `--run-id`. It takes `--suite smoke` or `--suite full`. The flag wins over `PERIMEDI_UI_SUITE`. When neither is set, `verify` runs the full suite. Do not pass `--checkout`. Refuse to drive a simulator that already has `app.perimedi.ios` installed unless this run-id holds the lock.

## Launch

Device is iPhone 17e only. Do not set `SIM_DEVICE` to another phone. Unset is fine. `SIM_OS` still selects the runtime (for example `26.5`). `SIM_UDID` is allowed only when that simulator is named iPhone 17e. If 17e already has PeriMedi and this run-id does not hold the lock, refuse. Do not pick another iPhone.

```bash
.grok/skills/verify-perimedi/scripts/control-perimedi --run-id "$RUN_ID" launch
```

Ready when stdout contains `launch: ready udid=`. The helper boots that UDID if it was shut down, turns Connect Hardware Keyboard off (so `typeText` hits the software keyboard), freezes the status bar at 9:41, and uninstalls leftover PeriMedi **on that UDID only**. XCUITest launches the app per drive. There is no long-lived server. Booting a second simulator can leave 17e Shutdown. Boot 17e again if that happens.

Teardown is `cleanup` on the same `--run-id`.

`AppRobot.launch` takes `JourneyLaunch.userFlow`. Arguments are `-en -clear -uiTesting -today=<device date>`. Never `-journeyStep`, `-loadSample`, or `-remindIn` on that launch. A second launch of the same plan fails. `launchCatalog` is the only path that may pass `-loadSample` or `-fixture=trends`. It writes the English catalog names in `ios/internal/screens/expected.txt`, including `cycle-taken-en.png`, `cycle-not-taken-en.png`, `trends-off-en.png`, and `more-sample-xxxl-en.png`, and may switch to German to write `sheet-symptom-pill-de.png` and `more-sample-de.png`. The visit preview picture shows Back. Frozen catalog dates in `UITestDate` stay `2026-03-15`, `2026-03-14`, and period `2026-03-07`–`2026-03-11`.

## Doctor

Read-only. Run first, and again whenever anything looks off. A capture against a stale or foreign instance is not evidence.

```bash
.grok/skills/verify-perimedi/scripts/control-perimedi --run-id "$RUN_ID" doctor
```

Pass is a final `doctor: ok`. It checks Darwin/Xcode, then `check-features.py`, `check-agent.py` (`--base origin/main`), `check-l10n-layout.py`, `check-domain-boundary.py`, `check-openspec-sync.py`, and `docs/app-store/check-listing.py`. It checks that this run-id owns the UDID lock after launch, that the sim is Booted, and that Connect Hardware Keyboard is false. It fails if PeriMedi is already installed on the target UDID without this run-id.

PR-wide proof is `control-perimedi verify`. Do not use `doctor` as the product UI suite.

## Drive

1. Open the matching file under `features/`.
2. Get there the way a user would (bottom tabs, Cycle action buttons, sheets).
3. Tap `A11yID` strings through `AppRobot` (`tap`, `waitFor`, `value(of:)`, `exists`).
4. Type with `clearAndType`: tap, wait until the field is focused, send the whole string in one `typeText`, refocus once if the value is wrong, assert the exact value. Do not paste, type one character per `typeText`, use the clipboard menu, or test-only setters.
5. Assert the observable state listed in that file.

```bash
.grok/skills/verify-perimedi/scripts/control-perimedi --run-id "$RUN_ID" \
  drive --test PeriMediUITests/RequiredJourneyTests/testUserFlow
```

Mapped tests:

| Surface | `--test` |
|---|---|
| User flow (empty Cycle, one medication on the sheet defaults, status word Taken then Not taken, one period saved as the card opens, one symptom, Month, Trends with that symptom turned off so the chart drops the point, More, Back from the visit preview to the picker, one medium widget Take) | `PeriMediUITests/RequiredJourneyTests/testUserFlow` |

`AppRobot.pick` tries an accessibility identifier first, then a visible label. Tests launch `-en`. `addMedication` opens the type menu only when called with `cyclic: true`. The user flow leaves Every day, Pill, and 20:00 selected.

## Proof bar

Do not submit "look, it opens." Proof is a production user path plus an observable result a skeptical reviewer would accept.

- Exercise every reachable entry point, mode, gated variant, and the success, cancel, error, empty, and persistence paths the change can affect.
- Show the trigger and the stable end state in the same evidence (`TEST SUCCEEDED` plus the assertions in that test / the values in the feature file).
- Verify side effects (lane status, strip tokens, Month day values, banner gone), not only the final screen.
- Run doctor first.
- A proof that drives one convenient entry point is incomplete when the map lists others.
- For a broad regression, walk `features/README.md` top to bottom (Full sweep). Driving one feature is not a sweep.

PR-wide UI proof is `verify: ok` from `.grok/skills/verify-perimedi/scripts/control-perimedi verify` (or CI job `ui`). A pull request runs `testUserFlow`, `testReminderCard`, `testImportConfirm`, `testCustomSymptomCopy`, `testTrendsCharts`, and `testMoreCopyAndEffectLine`. Local `verify` and the nightly full suite discover `testUserFlow` and `ScreenCatalogTests`. Domain `swift test --package-path ios` alone is not UI proof. The same `verify` command runs `check-agent.py` with `--base origin/main`. The door checker inside that gate warns and exits 0. `doctor` runs that gate too.

## Evidence

Named location: `.grok/skills/verify-perimedi/evidence/<run-id>/`

Each `drive` writes a subdirectory named after the `--test` path (slashes become dashes), for example `…/evidence/<run-id>/PeriMediUITests-RequiredJourneyTests-testUserFlow/`. That slot holds `xcodebuild.log` (`TEST SUCCEEDED`), `summary.txt`, `test.txt`, `command.txt`, and `PeriMedi.xcresult`. Later drives on the same run-id must not delete earlier slots. `drives.txt` lists slot names in order. Exercise the real user path (`AppRobot` taps and `clearAndType`), not `-loadSample`, `-journeyStep`, or test-only setters. `testUserFlow` never passes those flags.

Main-screen PNGs for UX review are the English files named in `ios/internal/screens/expected.txt`, including `cycle-taken-en.png`, `cycle-not-taken-en.png`, `trends-off-en.png`, and `more-sample-xxxl-en.png`, plus `sheet-symptom-pill-de.png`, `more-sample-de.png`, and the two widget pictures. The visit preview picture shows Back. `ScreenCatalogTests` writes the English files and those two German pictures on a local `control-perimedi verify` unless `SCREEN_CATALOG=0`. Commit those after UI changes. UX reviews the Files changed image diff. Do not paste screenshot galleries into PR comments. `control-perimedi drive` does not rewrite that catalog. A pull request does not run the catalog writer. Local `verify` and the nightly full suite run it unless `SCREEN_CATALOG=0`. `widget-medium-before-en.png` and `widget-medium-after-en.png` stay the committed files. `testUserFlow` does not rewrite them.

## Cleanup

```bash
.grok/skills/verify-perimedi/scripts/control-perimedi --run-id "$RUN_ID" cleanup
```

Uninstalls `app.perimedi.ios` and the UITest runner on the UDID this run locked, shuts that simulator down only if this run booted it, and deletes the lock and run state. It never kills by process name, never shuts down a simulator it found already Booted, and never deletes evidence. Failed iterations still need this cleanup so locks and leftover installs do not strand the next run.

Do not commit `ios/DerivedData`, `ios/.build`, or secrets.

## Helpers

Driver (executable): `.grok/skills/verify-perimedi/scripts/control-perimedi`

Every `xcodebuild` call from this driver, including build and drive, passes `-collect-test-diagnostics never`. While that command runs, the driver kills a stray `simctl diagnose` for the simulator.

```bash
.grok/skills/verify-perimedi/scripts/control-perimedi verify

.grok/skills/verify-perimedi/scripts/control-perimedi --run-id "$RUN_ID" doctor
.grok/skills/verify-perimedi/scripts/control-perimedi --run-id "$RUN_ID" launch
.grok/skills/verify-perimedi/scripts/control-perimedi --run-id "$RUN_ID" \
  drive --test PeriMediUITests/RequiredJourneyTests/testUserFlow
.grok/skills/verify-perimedi/scripts/control-perimedi --run-id "$RUN_ID" cleanup
```
