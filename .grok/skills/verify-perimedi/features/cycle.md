# Cycle

Home. Bottom tab. Default after launch.

## Sub-features

- Empty first-use: intro copy + empty-meds chip until a period and a medication exist
- Cycle pager (previous / next / today / label)
- Action buttons: add med, cycle settings (period), add symptom
- Med lanes (name slug) with status and edit
- Day strip at the top of the plot canvas (dose tracks below)
- Period chip and symptom-score chips for the **selected** day
- Effect sentence (cycle-to-cycle comparison; missing scores are not 0)

## How to get to it (user POV)

Open the app, or tap Cycle in the bottom bar. Sheets for med / period / symptom open over Cycle, not as extra pages.

## Driving it with A11yID / AppRobot

| Control | ID | Proof |
|---|---|---|
| Cycle tab | `tab.cycle` | Exists after `AppRobot.launch()` |
| Add medication | `cycle.action.med` | Opens `sheet.med` |
| Cycle settings (period) | `cycle.action.period` | Opens `sheet.period` |
| Add symptom | `cycle.action.symptom` | Opens `sheet.symptom` |
| Empty meds chip | `cycle.empty.meds` | First-use value contains `need-period` and `need-med`. After a period only: exactly `need-med`. Gone once a lane exists. |
| Intro | `cycle.intro` | Present on empty home. Gone after a period is logged. |
| Period chip | `cycle.chip.period` | Exists when the **selected** day is a logged period (first-use pages back until a period day is selected). Predicted-period chip has no ID. |
| Symptom chip | `cycle.chip.score.{id}` | `A11yID.chipScore(_:)` returns `cycle.chip.score.{id}` (literal prefix `cycle.chip.score.`). CycleView attaches that ID. After logging hot flash 3, `cycle.chip.score.hot_flash` value contains `strong` (en). |
| Pager prev / next / today / label | `cycle.pager.prev` `cycle.pager.next` `cycle.pager.today` `cycle.pager.label` | Prev changes label; next then today restores it. |
| Lane | `cycle.lane.{slug}` | Slug from `A11yID.slug(name)`: lowercased, whitespace/`_` → `-`. `Estrogen` → `cycle.lane.estrogen`. |
| Lane status | `cycle.lane.{slug}.status` | The element's label is the visible word. Values stay `taken`, `not-taken`, `no-dose` (selected day has no planned dose). `assertStatus` reads both. The legend is not a target. The checkmark stays on the avatar and has no identifier. |
| Lane edit | `cycle.lane.{slug}.edit` | Opens the medication sheet for that med. |
| Strip day | `cycle.strip.day.{yyyy-MM-dd}` | Period days include `period` in the value. |
| Effect sentence | `cycle.effect` | After two logged cycles with overlapping scores: value lists `id:down` / `id:worse`. First-use after one period: `no-previous`. Empty home (no cycle): absent. Words wrap whole. German `Hitzewallungen` at XXL stays one word. `testMoreCopyAndEffectLine` keeps `cycle-effect-xxl-en` and `cycle-effect-xxl-de`. |

`AppRobot.launch()` waits for `tab.cycle` and `cycle.action.med`.

## Gotchas

- IDs are language-independent; chrome copy is en/de. The user flow launches `-en`. `testMoreCopyAndEffectLine` also launches `-de` and keeps the XXL effect line.
- German calls a symptom Symptom. The legend, the empty-home sentence, and the add hint use that word.
- First-use only asserts `cycle.effect` absent on empty home and `no-previous` after one period. Two-cycle `id:down` / `id:worse` values are domain tests (`EffectLogicTests`); journey tests do not load sample.
- `A11yID.chipScore(_:)` builds `cycle.chip.score.{id}`. Keep the `cycle.chip.score.` literal in this map so `check-features.py` still sees it.
- Tapping a lane toggles dose status. Editing is the separate `.edit` control. Do not query the legend or the checkmark for Taken. `value(of:)` returns the token, not the word.
- Cycle windows and planned doses come from domain (`CycleLogic` / `ScheduleLogic` / `DoseRangeLogic`). Do not reimplement that math in the app. The window follows the selected day. A period that starts after that day stays on the earlier cycle until the selected day moves.
- Becoming active on the same calendar day moves Cycle to today only when she was on today. A day chosen from the pager, the strip, or Month stays for that day. Any calendar-day change selects the new today and moves the today mark, including after a chosen day. `cycle.pager.label` is the selected day. Saving a period does not move the day.
- Lane taken and untake go through `DoseReminderCenter`. That center is the only caller of `Store.setDoseStatus` for the toggle. The lane does not see the notification center. A nil shown id updates the log already stored for that slot, and inserts a row only when the slot has none. A read after the take call returns sees taken. Untake writes pending before the call returns.
- Keep med lane labels and dose tracks row-aligned. Period UI is label + background only (no duplicate red bar). No follicular/luteal labels.
- German lane dose text maps pump/pumps to Hub and a decimal point to a comma. The medication sheet field keeps the stored string. The Home Screen widget dose label stays as typed.
- A taken log with no stored dose shows the dose that was active on that cycle day, not the medication’s current dose.
