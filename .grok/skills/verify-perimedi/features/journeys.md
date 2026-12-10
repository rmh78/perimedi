# First-use journey

A new user opens an empty app, types one medication, sees the dose word change to Taken and back to Not taken, saves the new period card as it opens, logs one symptom, opens Month, turns that symptom off on Trends so the chart drops the point, opens More, goes Back from the visit preview to the cycle picker, and takes the pending dose once on the medium Home Screen widget.

## Sub-features

- `first-use-empty` empty Cycle (`cycle.empty.meds` contains `need-med`)
- `first-use-meds` one everyday estrogen lane
- `first-use-taken` a Cycle lane tap whose status label is Taken and whose value is `taken`, then the same tap puts the dose back so the label is Not taken and the value is `not-taken`. The widget Take is the second take. `assertStatus` reads Taken and `taken` again. Do not query the legend or the checkmark.
- `first-use-period` one period saved in the current month
- `first-use-symptom` hot flash 3 shows `cycle.chip.score.hot_flash`
- `first-use-month` today's month cell `month.day.{device date}`

## How to get to it (user POV)

Launch the app on a clear store. Sheets open over Cycle, not as extra pages. The same launch later opens Month, Trends, More, and the Home Screen.

## Driving it with A11yID / AppRobot

Preconditions:

- `control-perimedi --run-id "$RUN_ID" doctor` prints `doctor: ok` after launch.
- `testUserFlow` launches `JourneyLaunch.userFlow` (`-en -clear -uiTesting -today=<device date>`). One launch. No `-journeyStep`, no `-loadSample`, no `-fixture=trends`, no `-remindIn`.

- **Empty home.** `AppRobot.launch` waits for `tab.cycle` and `cycle.action.med`. `cycle.empty.meds` contains `need-med`.
- **Meds.** `addMedication` types Estrogen and `1 mg`, then saves. The sheet stays on Pill, Every day, and 20:00. `cycle.lane.estrogen` exists. `assertStatus` on `cycle.lane.estrogen.status` reads the word Not taken and the token `not-taken`. Tap that lane. The word is Taken and the token is `taken`. Tap it again. The word is Not taken and the token is `not-taken`. Do not query the legend, `staticTexts["Taken"]`, or the checkmark.
- **Period.** Open the new card and save it. Start is the selected day, the end stays empty, and the flow stays medium. Close `sheet.period`.
- **Symptom.** Tap `symptom.score.hot_flash.3`. `cycle.chip.score.hot_flash` exists. The flow does not read the chip value.
- **Month.** Tap `tab.month`. `month.day.` plus the device date exists. No pager.
- **Trends.** Tap `tab.trends`. After the one period and the one hot-flush score, `trends.status` is `ids:hot_flash` and `trends.dot.hot_flash.` plus the device date exists. Open `trends.change`. While `sheet.trends` is up, `trends.series.hot_flash` is `on`. Tap it. The value is `off`. Close. `trends.status` is `ids:` and that dot is gone. Do not read the chip after the sheet closes. The legend reuses the id. Do not launch a chart fixture.
- **More.** Tap `tab.more`. Scroll to `more.sharePdf`, continue from `visit.range`, wait for `visit.pdf.preview` and `visit.pdf.share`. Tap `visit.pdf.back`. `visit.range` is present and `visit.pdf.preview` is gone. With one open period there is no cycle row. Then `sheet.close`, and `visit.range` is gone. Do not tap Share. The catalog waits for `more.sample` after its own preview.
- **Widget.** Tap `tab.cycle` so the lane is on screen, then Home. Long-press the app icon, tap `Medium-sized widget`. Press `Take` (or `Nehmen`) until that button leaves. The check that replaces it is not a button. A press that leaves the capsule up is tried again, at most three presses, with no fixed pause. Activate the app only after the capsule has left. The resumed screen is Cycle. `assertStatus` reads the word Taken and the token `taken` on `cycle.lane.estrogen.status`. Tear-down restores the app icon when the slot is a widget.
- **Proof.** `control-perimedi --run-id "$RUN_ID" drive --test PeriMediUITests/RequiredJourneyTests/testUserFlow`. Evidence is `TEST SUCCEEDED`.

## Gotchas

- The flow does not switch language, snooze, page Month, add a second medication, or launch again. Catalog pictures still cover German More, the chart, and the largest-text More picture.
- Typing must use the software keyboard. The driver turns Connect Hardware Keyboard off before boot. `clearAndType` taps the sheet to leave the keyboard. It does not query `keyboard.exists`.
- The flow does not load the sample. The catalog scrolls to `more.sample` after its visit preview and does not tap it.
- SpringBoard queries in this flow use `icons` and `buttons` only. A query of other elements after the size tap is what killed the accessibility server on the nightly widget run.
