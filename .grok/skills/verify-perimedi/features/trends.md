# Trends (Verlauf)

Third bottom tab: Cycle · Month · Trends · More. Own screen under `Features/Trends/`, not a card on Cycle. One chart per chosen symptom. X is the cycle day (day 1 is the first day of a logged period). Y is strength 1–4. Each curve is one displayed cycle, and that cycle keeps the same color on every chart. German tab label **Verlauf**. Spec id `symptom-trends`. The page scrolls vertically when the charts do not fit. Choose Symptoms lives in a sheet (`Show on chart` / `Im Diagramm zeigen`). The header close dismisses it. There is no Cancel and no Done. The selection stays as tapped.

## Sub-features

- Empty store: title plus `need-cycles` (`trends.status` / `trends.empty`)
- Logged cycles with no scores, on the first-session launch after one period and before any symptom: `no-scores`
- Charts: strength axis, period-start legend, a change-mark key, one plot per chosen symptom, cycle-day curves, dose and schedule marks. Each group of four cycles uses a circle, a square, or a diamond. The legend adds the year when the displayed cycles are not all in the same year.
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
| Axis label | `trends.axis` | Chart only, on the y axis of the first plot. Value `strength`. English label Strength. German label Stärke. |
| Cycle count | `trends.cycles` | Chart only. The chosen count, default 3. The accessibility value is that count, and the visible label is `3 cycles` / `3 Zyklen`. Choices are `trends.cycles.{count}` for 1 through 12, or the same visible label. |
| Choose Symptoms | `trends.change` | Chart only, button at the top of the card (EN Choose Symptoms / DE Symptome wählen). Opens `sheet.trends`. Missing on empty. |
| Sheet | `sheet.trends` | After `trends.change`. Title Show on chart / Im Diagramm zeigen. Close with `sheet.close`. There is no Cancel and no Done. Closing does not undo a chip tap. |
| Group title | `trends.group.{id}` | `A11yID.trendsGroup(_:)` → `trends.group.{id}`. Body / mood / urogenital inside the sheet. `trends.group.custom` appears when the user has a custom symptom. |
| Series | `trends.series.{id}` | `A11yID.trendsSeries(_:)` → `trends.series.{id}`. On the chart: the symptom title above its plot, value `on`. In the sheet, on is the filled language pill and off is the outlined language pill. The test proof stays the value `on` or `off`. The sheet does not paint a series color or a status dot. Off ids exist only in the sheet. While the sheet is up, read the button, not the chart title. Fixture defaults: `hot_flash`, `mood`, `sleep`. Turning `anxiety` on appends it and leaves `sleep` on. |
| Dot | `trends.dot.{id}.{cycleStart}.{day}` | `A11yID.trendsDot(_:_:_:)` → `trends.dot.{id}.{cycleStart}.{day}`. Fixture hot flush on `2026-01-04` day 2: value `day:2,strength:1`. On `2026-03-01` day 2: `day:2,strength:2`. Sleep on `2026-01-04` does not exist (gap, not a zero). Sleep on `2026-02-01` day 5: `day:5,strength:3`. |
| Detail | `trends.detail` | After tapping a hot-flush dot: value contains `id:hot_flash`, `start:`, `day:`, and `strength:`. The readout sits under that symptom’s plot. User-facing copy names the symptom, the period start, the cycle day, and the strength. A selected circle uses a strong ring. Same day and same strength on two cycles: tapping again switches curve. A tap on empty plot clears the selection. |
| Plot | `trends.plot` | The stack of symptom charts. One shared day scale, ending at the longest displayed cycle. The page scrolls vertically. |
| Change key | `trends.markKey` | Chart only, under the period-start legend. English label Dose or schedule change. German label Dosis- oder Schemawechsel. The triangle is the mark shape. |
| Dose tick | `trends.tick.{symptomId}.{changeId}` | `A11yID.trendsTick(_:_:)` → `trends.tick.{symptomId}.{changeId}` on that symptom’s plot. The triangle uses that cycle’s color. A score on a connected day puts it on the curve. A gap day, or a single scored day with no line, puts it in a lane below the strength scale at that cycle day. Several gap marks on one day stack in that lane. Fixture: `trends.tick.hot_flash.chg-dose` value contains `Estrogel` and `2 pumps`. `trends.tick.hot_flash.chg-dose-2` contains `2.5 pumps`. Tap shows `trends.tickCopy` under that plot. |
| Tick copy | `trends.tickCopy` | After tapping a dose or schedule mark. Context only, not a cause. The copy sits under that symptom’s plot. |

## Gotchas

- Default chart is cycle menu and Choose Symptoms, then period-start colors, then the change-mark key, then one plot per symptom. Strength is the rotated y-axis name on the first plot. A tap’s readout sits under that plot. No size key. No chip cloud on the page. Group titles stay in the sheet.
- Empty states hide Choose Symptoms and the catalog sheet. A title sits above the explaining copy. The card is full width like the chart card; height follows the copy.
- Y is strength 1–4. X is the cycle day. Missing scores are a gap in the line, not strength 0. A hot-flush episode count is not the Y value.
- The chosen symptoms, their order, and the chosen cycle count stay on the device (`perimedi.trends.selected`, `perimedi.trends.cycleCount`). They are not in the JSON backup and not in iCloud. `-clear` removes both keys. Before the first choice the three most-logged symptoms are shown, most days first. After a choice, the saved list is kept, including an empty list. Deleting a custom symptom removes that id from the saved list.
- The running cycle counts. Default 3 is that cycle and the two before it. Fewer logged cycles than the chosen count shows every logged cycle. The menu still shows the chosen count.
- One logged cycle with a score still draws a chart. The need-cycles copy is for no logged period, and for period tracking off.
- Copy is EN/DE via TrendsStrings. Tab label is Trends / Verlauf. German mood group is Stimmung; the mood chip is Niedrige Stimmung. DE dose unit is Hub, not pump (name stays as stored). German says Symptom, never Beschwerde. No “you should…”, no HRT recommendation. No redundant on-screen “Trends” title that only repeats the tab.
- `-uiTesting` skips launch animation so the screen is tappable immediately.
- Sample data has four scored cycles. The default chart shows the latest three. Choosing 4 or more includes the older one.
- Domain math is `SymptomTrendLogic.summarize` / `CycleLogic.loggedCycleWindows`. Do not reimplement cycle bounds in the view.
- Do not embed this chart in `CycleView`. The doctor PDF stays a symptom table.
- Screen catalog PNGs: `ios/internal/screens/` (`trends-sample`, `trends-sheet`, `trends-tap`, `trends-tick`, `trends-off`, `trends-noscores`, empty, plus medication/period/symptom sheets). `trends-off` is the fixture chart after hot flush is turned off. `trends-sheet` stays the untouched sheet. Review Files changed, not PR comment galleries. No chip-cloud layout shots. `testTrendsCharts` does not write those files. It keeps `trends-charts-en`, `trends-charts-de`, `trends-charts-12-en`, and `trends-charts-12-de` in the CI `ui-screenshots` artifact.
