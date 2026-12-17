# Trends (Verlauf)

Third bottom tab: Cycle · Month · Trends · More. Own screen under `Features/Trends/`, not a card on Cycle. One bordered card per chosen symptom. Each displayed cycle is one horizontal strip inside that card, newest on top, with the period start right-aligned at the strip baseline. The newest label is semibold. Older labels are regular and muted. X is the cycle day (day 1 is the first day of a logged period), shared by every strip. Bar height is strength 1–4 in the berry brand color. The newest cycle is stronger. Older cycles are the same color, clearly softer. There is no filled track behind a strip and no multi-cycle color legend. German tab label **Verlauf**. Spec id `symptom-trends`. The page scrolls vertically when the cards do not fit. Choose Symptoms lives in a sheet (`Show on chart` / `Im Diagramm zeigen`). The header close dismisses it. There is no Cancel and no Done. The selection stays as tapped.

## Sub-features

- Empty store: title plus `need-cycles` (`trends.status` / `trends.empty`)
- Logged cycles with no scores, on the first-session launch after one period and before any symptom: `no-scores`
- Strips: a wrapping key (`Bar height = Strength 1–4` / `Balkenhöhe = Stärke 1 bis 4`, and the triangle plus `Dose or schedule change` / `Dosis- oder Schemawechsel`), then one bordered card per chosen symptom. Each card has the symptom name, one strip per displayed cycle (newest on top) with a hairline baseline, day ticks, and any tapped-day readout. The period-start label adds the year when the displayed cycles are not all in the same year. Dose and schedule changes are a downward triangle at the top edge of that cycle’s strip.
- Cycle count menu (`trends.cycles`), default 3, choices 1 through 12
- Choose Symptoms sheet (`trends.change` → `sheet.trends`); the header close dismisses it and there is no Cancel or Done

## How to get to it (user POV)

Bottom bar → Trends. Launch flag `-tabTrends` (same pattern as `-tabMonth` / `-tabMore`).

`testUserFlow` opens Trends once, after one period and one hot-flush score. `trends.status` is `ids:hot_flash` and `trends.dot.hot_flash.` plus the device date plus `.1` exists. It opens `trends.change`, reads `trends.series.hot_flash` as `on` only while `sheet.trends` is up, taps that chip so the value is `off`, closes, and then `trends.status` is `ids:` and that dot is gone. It does not read the chip after the sheet closes. It does not launch a chart fixture. Empty store still shows the screen with a title then need-cycles copy. Choose Symptoms and the catalog sheet appear only when a chart can be drawn. The catalog writer may pass `-tabTrends`, `-fixture=trends`, and `-fixture=trends-noscores`. After the tick and dot pictures it turns hot flush off, and `trends-off-en.png` is the chart. It does not rewrite `trends-sheet-en.png`.

`testTrendsCharts` launches the Trends fixture in English, then again without clearing so the chosen cycle count and the added symptom are still there, then in German. It keeps `trends-charts-en` and `trends-charts-de` at 3 cycles, and `trends-charts-12-en` and `trends-charts-12-de` after choosing 12, for the `ui-screenshots` artifact. A pull request runs it beside `testUserFlow`, `testReminderCard`, `testImportConfirm`, `testCustomSymptomCopy`, and `testMoreCopyAndEffectLine`.

## Driving it with A11yID / AppRobot

| Control | ID | Proof |
|---|---|---|
| Trends tab | `tab.trends` | Exists on launch. `testUserFlow` taps it once after the symptom. |
| Trends screen | `trends.screen` | Shown after the tab or `-tabTrends`. |
| Status | `trends.status` | Empty home: `need-cycles`. Fixture: `ids:hot_flash,mood,sleep` (most-logged order). After turning anxiety on: `ids:hot_flash,mood,sleep,anxiety`. |
| Empty copy | `trends.empty` | No periods: `need-cycles`. One logged period and no scores, before any symptom: `no-scores`. The catalog picture still uses `-fixture=trends-noscores`. A title sits above that copy. Empty journeys have no `trends.change` and no series chips. |
| Intro | `trends.intro` | Not on the chart. Missing on empty. |
| Strength cue | `trends.axis` | Chart only, in the wrapping key above the cards. Value `strength`. English label Bar height = Strength 1–4. German label Balkenhöhe = Stärke 1 bis 4. |
| Cycle count | `trends.cycles` | Chart only. The chosen count, default 3. The accessibility value is that count, and the visible label is `3 cycles` / `3 Zyklen`. Choices are `trends.cycles.{count}` for 1 through 12, or the same visible label. |
| Choose Symptoms | `trends.change` | Chart only, button at the top of the screen beside the cycle menu (EN Choose Symptoms / DE Symptome wählen). Opens `sheet.trends`. Missing on empty. |
| Sheet | `sheet.trends` | After `trends.change`. Title Show on chart / Im Diagramm zeigen. Close with `sheet.close`. There is no Cancel and no Done. Closing does not undo a chip tap. |
| Group title | `trends.group.{id}` | `A11yID.trendsGroup(_:)` → `trends.group.{id}`. Body / mood / urogenital inside the sheet. `trends.group.custom` appears when the user has a custom symptom. |
| Series | `trends.series.{id}` | `A11yID.trendsSeries(_:)` → `trends.series.{id}`. On the chart: the symptom title above its strips, value `on`. In the sheet, on is the filled language pill and off is the outlined language pill. The test proof stays the value `on` or `off`. The sheet does not paint a series color or a status dot. Off ids exist only in the sheet. While the sheet is up, read the button, not the chart title. Fixture defaults: `hot_flash`, `mood`, `sleep`. Turning `anxiety` on appends it and leaves `sleep` on. |
| Cycle label | `trends.cycle.{start}` | `A11yID.trendsCycleLabel(_:)` → `trends.cycle.{start}` on the first symptom card. The visible period start, right-aligned at that strip’s baseline. The newest cycle is semibold. Older cycles are regular and muted. Same calendar year: no year in the label. More than one calendar year: the label includes the year. |
| Dot | `trends.dot.{id}.{cycleStart}.{day}` | `A11yID.trendsDot(_:_:_:)` → `trends.dot.{id}.{cycleStart}.{day}`. The full strip height of a scored day. Fixture hot flush on `2026-01-04` day 2: value `day:2,strength:1`. On `2026-03-01` day 2: `day:2,strength:2`. Sleep on `2026-01-04` does not exist (gap, not a zero). Sleep on `2026-02-01` day 5: `day:5,strength:3`. A gap day has no dot. |
| Detail | `trends.detail` | After tapping a scored day: value contains `id:hot_flash`, `start:`, `day:`, and `strength:`. The readout sits under that symptom’s day ticks, inside its card. User-facing copy names the symptom, the period start, the cycle day, and the strength. That bar has a stroke inside the strip. A tap on an empty column clears the selection. A gap day with a change mark uses the same id, omits `strength`, and shows an outline inside the strip. |
| Plot | `trends.plot` | The stack of symptom cards. One shared day scale, ending at the longest displayed cycle. The first tick is Day 1 / Tag 1. Later ticks are numerals such as 7, 14, 21, 28. The page scrolls vertically. |
| Change key | `trends.markKey` | Chart only, in the wrapping key with the strength cue. English label Dose or schedule change. German label Dosis- oder Schemawechsel. The triangle is the mark shape. |
| Dose tick | `trends.tick.{symptomId}.{changeId}` | `A11yID.trendsTick(_:_:)` → `trends.tick.{symptomId}.{changeId}` on that cycle’s strip. The triangle is ink at the top edge of the strip, on a scored day and on a gap day. A gap day uses the full strip height as the hit target and has no dot. Fixture: `trends.tick.hot_flash.chg-dose` value contains `Estrogel` and `2 pumps`. `trends.tick.hot_flash.chg-dose-2` contains `2.5 pumps`. Tap shows `trends.tickCopy` under that card’s ticks. |
| Tick copy | `trends.tickCopy` | After tapping a dose or schedule mark, including when that day also has a score. Context only, not a cause. The copy sits under that symptom’s day ticks, inside its card. |

## Gotchas

- Default chart is cycle menu and Choose Symptoms, then the wrapping strength cue and change-mark key, then one bordered card per symptom. Period starts sit on the left of each strip, right-aligned at the baseline, newest on top and semibold. A tap’s readout sits under that card’s ticks. No color legend. No chip cloud on the page. Group titles stay in the sheet.
- Empty states hide Choose Symptoms and the catalog sheet. A title sits above the explaining copy. The card is full width like the chart card; height follows the copy.
- Bar height is strength 1–4 in the berry brand color, stronger on the newest cycle and softer on older cycles. X is the cycle day. Each strip has a hairline baseline and no filled track. Missing scores are an empty gap, not strength 0. A hot-flush episode count is not the bar height.
- The chosen symptoms, their order, and the chosen cycle count stay on the device (`perimedi.trends.selected`, `perimedi.trends.cycleCount`). They are not in the JSON backup and not in iCloud. `-clear` removes both keys. Before the first choice the three most-logged symptoms are shown, most days first. After a choice, the saved list is kept, including an empty list. Deleting a custom symptom removes that id from the saved list.
- The running cycle counts. Default 3 is that cycle and the two before it. Fewer logged cycles than the chosen count shows every logged cycle. The menu still shows the chosen count.
- One logged cycle with a score still draws one strip. The need-cycles copy is for no logged period, and for period tracking off.
- Copy is EN/DE via TrendsStrings. Tab label is Trends / Verlauf. German mood group is Stimmung; the mood chip is Niedrige Stimmung. DE dose unit is Hub, not pump (name stays as stored). German says Symptom, never Beschwerde. No “you should…”, no HRT recommendation. No redundant on-screen “Trends” title that only repeats the tab.
- `-uiTesting` skips launch animation so the screen is tappable immediately.
- Sample data has four scored cycles. The default chart shows the latest three. Choosing 4 or more includes the older one.
- Domain math is `SymptomTrendLogic.summarize` / `CycleLogic.loggedCycleWindows`. Do not reimplement cycle bounds in the view.
- Do not embed this chart in `CycleView`. The doctor PDF stays a symptom table.
- Screen catalog PNGs: `ios/internal/screens/` (`trends-sample`, `trends-sheet`, `trends-tap`, `trends-tick`, `trends-off`, `trends-noscores`, empty, plus medication/period/symptom sheets). `trends-off` is the fixture chart after hot flush is turned off. `trends-sheet` stays the untouched sheet. Review Files changed, not PR comment galleries. No chip-cloud layout shots. `testTrendsCharts` does not write those files. It keeps `trends-charts-en`, `trends-charts-de`, `trends-charts-12-en`, and `trends-charts-12-de` in the CI `ui-screenshots` artifact.
