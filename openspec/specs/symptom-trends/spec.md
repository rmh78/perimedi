# symptom-trends Specification

## Purpose

Give the user a Trends page (German: Verlauf) where each chosen symptom has its own chart. The x axis is the cycle day and the y axis is the symptom strength, so she can compare cycles by when a symptom showed up and how strong it was. This replaces the earlier single chart of days scored. It is not a stats dashboard and not medical advice. The doctor visit summary stays a symptom table.

## Requirements

### Requirement: Own Trends destination
The system SHALL present Trends as a primary bottom-navigation destination, not as a card on Cycle. Bottom destinations SHALL be Cycle, Month, Trends, and More in that order. The Trends label SHALL be “Trends” in English and “Verlauf” in German.

#### Scenario: Open Trends from the bottom bar
- **WHEN** the user activates Trends in the bottom navigation
- **THEN** the Trends screen is shown

#### Scenario: Chart is not on Cycle
- **WHEN** the user is on Cycle
- **THEN** the Trends charts are not embedded on that screen

### Requirement: One chart per symptom
The Trends screen SHALL show one chart for each chosen symptom and SHALL NOT show the previous single chart of days scored. Charts SHALL appear in the order the symptoms were added. The user SHALL be able to show any number of symptom charts. Before the first choice, the system SHALL show the three symptoms logged on the most days in the displayed cycles. A tie SHALL keep the earlier symptom in catalog order. After the first change, the system SHALL keep exactly that list, including when the list is empty. Turning every symptom off SHALL leave the chart page up, draw no symptom curve, and SHALL NOT show the no-scores explanation.

#### Scenario: Default charts follow day count
- **WHEN** four symptoms have scores in the displayed cycles and their day counts differ
- **THEN** the three with the most scored days are shown, most days first, even if another symptom has a higher strength

#### Scenario: Added order is kept
- **WHEN** the user turns on a symptom that was not shown
- **THEN** that symptom’s chart is added at the end and the charts already shown stay in their order

#### Scenario: Turning a symptom off removes its chart
- **WHEN** the user turns a shown symptom off
- **THEN** that chart is gone and the other charts stay

#### Scenario: An empty choice keeps the page
- **WHEN** the user turns off every symptom
- **THEN** the cycle control and Choose Symptoms stay, no symptom curve is drawn, and the no-scores explanation is not shown

### Requirement: Cycle day on X and strength on Y
Each chart SHALL plot cycle day on the x axis and strength on the y axis. Cycle day 1 SHALL be the first day of a logged period. The cycle SHALL run through the day before the next logged period start. The current cycle SHALL end on today. Predicted period starts SHALL NOT define chart cycles. Strength SHALL be the logged value 1–4. The y axis SHALL run from 1 to 4. A day without a score SHALL be a gap in the curve, not a point at 0. A line SHALL connect scored days that follow one another and SHALL break across a gap. For `hot_flash`, the plotted value SHALL be the logged strength. The system SHALL NOT plot an episode count.

#### Scenario: Same cycle bounds as a logged period
- **WHEN** logged periods start on 1 February and 1 March and today is 15 March
- **THEN** the February cycle is 1 February through 28 February and the March cycle is 1 March through 15 March, and a score on 2 March is cycle day 2

#### Scenario: Predicted starts are not cycles
- **WHEN** a predicted period start falls between two logged period starts
- **THEN** that predicted start does not split or label a Trends cycle

#### Scenario: A missing day is a gap
- **WHEN** a symptom is scored on cycle days 2 and 4 and not on cycle day 3
- **THEN** the curve has no point on cycle day 3 and the line does not pass through that day

#### Scenario: Hot flush uses strength
- **WHEN** a `hot_flash` row includes an optional episode count
- **THEN** the plotted value is the logged strength, not that episode count

### Requirement: Several cycles on one shared axis
Each chart SHALL draw one curve per displayed cycle. By default the system SHALL show 3 cycles. A dropdown SHALL change that number by one step at a time from 1 through 12. The running cycle SHALL count. When fewer cycles are logged than the chosen number, the system SHALL show every logged cycle. The x axis SHALL be shared by every chart and SHALL end at the last day of the longest displayed cycle. A displayed cycle SHALL count toward that length even when one symptom has no scores in it. One logged cycle with scores SHALL still draw that one curve. The newest displayed cycle SHALL keep the same color when the user includes older cycles. That color SHALL be the same on every chart. A legend SHALL name each displayed period start with its color. Curves SHALL stay distinguishable through 12 cycles.

#### Scenario: Default is the current cycle and two before it
- **WHEN** four cycles are logged and the user has not changed the cycle count
- **THEN** the charts show the current cycle and the two before it

#### Scenario: The axis follows the longest displayed cycle
- **WHEN** the displayed cycles last 31 days and 5 days
- **THEN** every chart’s x axis runs through day 31, and the shorter cycle’s curve stops on its last day

#### Scenario: Fewer cycles than chosen
- **WHEN** the user chooses 12 cycles and only two cycles are logged
- **THEN** both cycles are shown and the control still shows 12

### Requirement: The choice stays on the device
The system SHALL store the chosen symptoms, the order of those charts, and the chosen cycle count on the device so Trends looks the same the next time it opens, including after the app is opened again. The system SHALL NOT add that choice to the JSON backup and SHALL NOT sync it through iCloud. A deleted custom symptom SHALL drop out of the saved list without a message.

#### Scenario: The page looks the same after reopening
- **WHEN** the user chooses 4 cycles and turns on another symptom, leaves Trends, and opens the app again
- **THEN** the cycle control shows 4 and that symptom’s chart is still present in the same order

### Requirement: Choose Symptoms sheet
Choose Symptoms SHALL open a sheet titled “Show on chart” (German: “Im Diagramm zeigen”) with every catalog symptom grouped the same way as the symptom log, and with each custom symptom under Custom (German: Eigene) when the user has any. Turning a symptom on SHALL add its chart. Turning it off SHALL remove its chart. There SHALL be no limit of three. The sheet SHALL close from the top-left close control and SHALL NOT require a Done button. Empty states SHALL hide Choose Symptoms and the catalog.

#### Scenario: A fourth symptom is added
- **WHEN** three charts are shown and the user turns on a symptom that is not among them
- **THEN** that symptom becomes a fourth chart and the three charts stay

#### Scenario: Empty hides selection
- **WHEN** Trends cannot draw a chart
- **THEN** Choose Symptoms and the catalog are not shown

#### Scenario: Close is enough
- **WHEN** the Choose Symptoms sheet is open
- **THEN** the top-left close control dismisses it, the sheet has no Cancel and no Done, and the symptoms selected for the charts stay as they were when that control was used

#### Scenario: Sheet choices match the language pills
- **WHEN** the Choose Symptoms sheet is open
- **THEN** a selected name uses the same filled pill as the active language, an unselected name uses the same outlined pill as an inactive language choice, and the sheet does not paint a series color or a status dot

### Requirement: Tap shows the cycle day and the strength
Activating a point SHALL show that symptom’s name, the period start, the cycle day, and the strength, and SHALL highlight the selected point with a strong ring. Copy SHALL be English and German according to the active language. German copy SHALL use “Symptom” and SHALL NOT use “Beschwerde”. When two curves meet on the same cycle day with the same strength, activating that point again SHALL switch from one curve to the other. Activating empty plot area SHALL clear the selection.

#### Scenario: Tap a point
- **WHEN** the user activates a plotted point
- **THEN** Trends shows the symptom, the period start, the cycle day, and the strength, and the point is strongly highlighted

#### Scenario: Overlapping curves switch
- **WHEN** two displayed cycles have the same strength on the same cycle day and the user activates that point twice
- **THEN** the detail switches from one cycle to the other

#### Scenario: Tap empty plot clears
- **WHEN** a point is selected and the user taps the plot away from any point
- **THEN** the selection highlight and detail are gone

### Requirement: Dose and schedule changes are marked on the cycle day
When a stored dose or schedule change has an effective date inside a displayed cycle, the system SHALL mark that cycle day on each symptom chart. The mark SHALL belong to the curve of the cycle that contains the effective date. When that symptom is scored on that day and on a neighboring cycle day, the mark SHALL sit on the curve. When that day is a gap, or the score has no neighboring day, the mark SHALL sit at that cycle day and SHALL NOT be drawn as a strength. Each change in one cycle SHALL get its own mark. A change whose effective date is before the first logged period start, or outside the displayed cycles, SHALL NOT be shown. A score dated before the first logged period start SHALL NOT be plotted. Activating a mark SHALL show the medication name snapshot and the new value. The mark SHALL NOT claim the change caused a symptom difference and SHALL NOT advise a treatment change. German copy SHALL use Hub for a pump unit. The medication name MAY stay as stored.

#### Scenario: A change on a scored line
- **WHEN** a stored dose change is effective on a cycle day that has a score and a score on the next or previous cycle day
- **THEN** that symptom’s chart marks that day on the curve, and activating the mark shows the medication name and new dose without claiming a cause

#### Scenario: A change on a gap day
- **WHEN** a stored dose or schedule change falls on a displayed cycle day with no score for that symptom
- **THEN** the chart marks that cycle day off the curve

#### Scenario: A change before the first period
- **WHEN** the only stored change is effective before the first logged period start
- **THEN** Trends does not mark that change

#### Scenario: German pump unit on the mark
- **WHEN** the active language is German and the user activates a dose-change mark for a pump medication
- **THEN** the unit reads Hub and the medication name may stay as stored

### Requirement: Empty states without medical advice
The system SHALL show a title and then short English and German copy when Trends cannot draw a useful chart. With no logged period history, or with period tracking off, copy SHALL say that Trends needs at least two logged cycles. The Trends destination SHALL remain.

#### Scenario: No period history
- **WHEN** no logged period start exists
- **THEN** Trends shows a title, then short copy that it needs at least two logged cycles, in the same full-width card as the chart, and does not draw axes with zero dots

#### Scenario: Period tracking off
- **WHEN** period tracking is off
- **THEN** the Trends destination remains and shows the need-cycles copy instead of a chart

#### Scenario: No treatment advice
- **WHEN** Trends is shown with or without scores
- **THEN** the charts and copy do not tell the user she should change a dose or start HRT

### Requirement: No scores in the logged cycles
With logged cycles but no scores in any of them, copy SHALL be equivalent to “No symptom scores in these cycles yet.” (German: “Noch keine Symptomwerte in diesen Zyklen.”) Trends SHALL NOT recommend changing a dose, starting or stopping HRT, or otherwise give medical advice.

#### Scenario: No scores in range
- **WHEN** at least one logged cycle exists and none of those cycles have symptom scores
- **THEN** Trends shows a title, then copy equivalent to “No symptom scores in these cycles yet.” in the same full-width card as the chart
