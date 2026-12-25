# symptom-trends Specification

## Purpose

Give the user a Trends page (German: Verlauf) where each chosen symptom is a stack of mini-strips. Each strip is one displayed cycle, newest on top, and the bar height is strength 1–4 on a shared cycle-day axis, so she can see when a symptom showed up and how strong it was. This replaces overlapping multi-color curves. It is not a stats dashboard and not medical advice. The doctor visit summary stays a symptom table.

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
The Trends screen SHALL show one strip block for each chosen symptom and SHALL NOT show the previous single chart of days scored. Each symptom block SHALL sit in its own bordered card with that symptom’s name, its strips, and the day ticks. The user SHALL be able to show any number of symptom blocks. Blocks SHALL appear in the order the symptoms were added.

#### Scenario: Each symptom is its own card
- **WHEN** two symptoms are shown
- **THEN** each symptom’s name, strips, and day ticks sit in that symptom’s own bordered card

#### Scenario: Added order is kept
- **WHEN** the user turns on a symptom that was not shown
- **THEN** that symptom’s block is added at the end and the blocks already shown stay in their order

#### Scenario: Turning a symptom off removes its chart
- **WHEN** the user turns a shown symptom off
- **THEN** that block is gone and the other blocks stay

#### Scenario: A fourth symptom is added
- **WHEN** three blocks are shown and the user turns on a symptom that is not among them
- **THEN** that symptom becomes a fourth block and the three blocks stay

### Requirement: Default charts before the first choice
Before the first choice, the system SHALL show the three symptoms logged on the most days in the displayed cycles. A tie SHALL keep the earlier symptom in catalog order. After the first change, the system SHALL keep exactly that list.

#### Scenario: Default charts follow day count
- **WHEN** four symptoms have scores in the displayed cycles and their day counts differ
- **THEN** the three with the most scored days are shown, most days first, even if another symptom has a higher strength

#### Scenario: A tie keeps catalog order
- **WHEN** two symptoms have the same number of scored days in the displayed cycles and the user has not chosen yet
- **THEN** the earlier symptom in catalog order is preferred

### Requirement: An empty choice keeps the page
After the first change, an empty list SHALL stay empty. Turning every symptom off SHALL leave the page up, draw no strip, and SHALL NOT show the no-scores explanation.

#### Scenario: An empty choice keeps the page
- **WHEN** the user turns off every symptom
- **THEN** the cycle control and Choose charts stay, no strip is drawn, and the no-scores explanation is not shown

### Requirement: Cycle day on X and strength as bar height
Each symptom block SHALL stack one strip per displayed cycle, newest on top. Strips SHALL share a cycle-day x axis from day 1 through the longest displayed cycle. Day 1 SHALL be the first day of a logged period. A cycle SHALL run through the day before the next logged period start. The current cycle SHALL end on today. Bar height SHALL be the logged strength 1–4.

#### Scenario: Same cycle bounds as a logged period
- **WHEN** logged periods start on 1 February and 1 March and today is 15 March
- **THEN** the February cycle is 1 February through 28 February and the March cycle is 1 March through 15 March, and a score on 2 March is cycle day 2

### Requirement: The cue names bar height
The screen SHALL show a compact cue that bar height is strength 1–4. English SHALL read “Bar height = Strength 1–4”. German SHALL read “Balkenhöhe = Stärke 1 bis 4”. The cue SHALL sit beside the dose or schedule marker cue.

#### Scenario: The cue names bar height
- **WHEN** a chart is shown
- **THEN** the cue reads “Bar height = Strength 1–4” in English and “Balkenhöhe = Stärke 1 bis 4” in German

### Requirement: Predicted starts are not cycles
Predicted period starts SHALL NOT define chart cycles.

#### Scenario: Predicted starts are not cycles
- **WHEN** a predicted period start falls between two logged period starts
- **THEN** that predicted start does not split or label a Trends cycle

### Requirement: A missing day is a gap
A day without a score SHALL be an empty gap on that cycle’s strip, not a bar at strength 0.

#### Scenario: A missing day is a gap
- **WHEN** a symptom is scored on cycle days 2 and 4 and not on cycle day 3
- **THEN** that strip has no bar on cycle day 3

### Requirement: Hot flush uses strength
For `hot_flash`, the bar height SHALL be the logged strength. The system SHALL NOT use an episode count as the bar height.

#### Scenario: Hot flush uses strength
- **WHEN** a `hot_flash` row includes an optional episode count
- **THEN** the plotted value is the logged strength, not that episode count

### Requirement: One strip per displayed cycle
Each symptom block SHALL draw one strip per displayed cycle, newest on top. By default the system SHALL show 3 cycles. The running cycle SHALL count. One logged cycle with scores SHALL still draw that one strip. Each strip SHALL name its period start, and SHALL include the year when displayed cycles span more than one calendar year.

#### Scenario: Default is the current cycle and two before it
- **WHEN** four cycles are logged and the user has not changed the cycle count
- **THEN** the blocks show the current cycle and the two before it, newest on top

#### Scenario: One logged cycle still draws
- **WHEN** only one cycle is logged and it has a score
- **THEN** Trends draws that one strip

#### Scenario: The year shows when cycles cross a year
- **WHEN** displayed cycles start in two calendar years
- **THEN** each strip’s period-start label includes the year

### Requirement: The cycle count changes one step at a time
A dropdown SHALL change the chosen cycle count one step at a time, up to 12. The choices SHALL be the whole numbers from 1 through 12.

#### Scenario: The dropdown steps through 1 to 12
- **WHEN** the user opens the cycle-count dropdown
- **THEN** each whole number from 1 through 12 is a choice, and choosing one shows that count

### Requirement: Fewer logged cycles than chosen
When fewer cycles are logged than the chosen number, the system SHALL show every logged cycle. The control SHALL still show the chosen number.

#### Scenario: Fewer cycles than chosen
- **WHEN** the user chooses 12 cycles and only two cycles are logged
- **THEN** both cycles are shown and the control still shows 12

### Requirement: Shared axis ends at the longest cycle
The x axis SHALL be shared by every strip and SHALL end at the last day of the longest displayed cycle. Day ticks SHALL mark day 1 and later days about a week apart, plus the last day when it is not already marked. The day 1 tick SHALL read “Day 1” in English and “Tag 1” in German. Later ticks SHALL stay numerals. A displayed cycle SHALL count toward that length even when one symptom has no scores in it.

#### Scenario: The first tick names day 1
- **WHEN** Trends draws the shared day axis
- **THEN** the first tick reads “Day 1” in English and “Tag 1” in German, and later weekly ticks stay numerals

#### Scenario: The axis follows the longest displayed cycle
- **WHEN** the displayed cycles last 31 days and 5 days
- **THEN** every strip’s x axis runs through day 31, and the shorter cycle’s strip stops on its last day

#### Scenario: A quiet symptom still extends the axis
- **WHEN** one displayed cycle is the longest and a symptom has no scores in that cycle
- **THEN** every strip’s x axis still ends on that cycle’s last day

### Requirement: One brand color for every bar
Every bar SHALL use one brand color. While no cycle day is selected, the newest cycle SHALL read clearly stronger, and older cycles SHALL be that same color, clearly softer. The screen SHALL NOT use a different color per cycle, shape groups, or a legend that names cycles by color.

#### Scenario: Older cycles keep the brand color
- **WHEN** the user includes an older cycle
- **THEN** every bar stays the brand color, the newest cycle reads stronger than the older cycles, and no color legend lists the cycles

### Requirement: The choice stays on the device
The system SHALL store the chosen symptoms, the order of those charts, and the chosen cycle count on the device so Trends looks the same the next time it opens, including after the app is opened again. The system SHALL NOT add that choice to the JSON backup and SHALL NOT sync it through iCloud. A deleted custom symptom SHALL drop out of the saved list without a message.

#### Scenario: The page looks the same after reopening
- **WHEN** the user chooses 4 cycles and turns on another symptom, leaves Trends, and opens the app again
- **THEN** the cycle control shows 4 and that symptom’s chart is still present in the same order

#### Scenario: A deleted custom symptom leaves the list
- **WHEN** the user deletes a custom symptom that was chosen for Trends
- **THEN** that symptom drops out of the saved list and Trends shows no message about the removal

### Requirement: Choose charts sheet
The chart picker button SHALL read “Choose charts” (German: “Diagramme wählen”). It SHALL open a sheet titled “Show on chart” (German: “Im Diagramm zeigen”) with every catalog symptom grouped the same way as the symptom log, and with each custom symptom under Custom (German: Eigene) when the user has any. Turning a symptom on SHALL add its chart. Turning it off SHALL remove its chart. There SHALL be no limit of three.

#### Scenario: Sheet title and groups
- **WHEN** the user opens Choose charts
- **THEN** the sheet title is “Show on chart” in English and “Im Diagramm zeigen” in German, catalog symptoms use the same groups as the symptom log, and each custom symptom is under Custom (German: Eigene)

### Requirement: Choose charts lists medications
The Choose charts sheet SHALL show a Medications group (German: Medikamente). Each medication SHALL be its own on or off choice. Medication selection SHALL be stored separately from symptom selection. Dose cards SHALL be hidden until a medication is turned on.

#### Scenario: Medications appear as their own choices
- **WHEN** the user opens Choose charts
- **THEN** each medication is under Medications (German: Medikamente) as its own on or off choice

#### Scenario: Medication selection is stored separately
- **WHEN** the user turns a medication on and later changes which symptoms are shown
- **THEN** that medication stays selected and the dose card stays independent of the symptom list

### Requirement: The sheet closes without Done
The sheet SHALL close from the top-left close control and SHALL NOT require a Done button or a Cancel button.

#### Scenario: Close is enough
- **WHEN** the Choose charts sheet is open
- **THEN** the top-left close control dismisses it, the sheet has no Cancel and no Done, and the charts selected stay as they were when that control was used

### Requirement: Empty states hide Choose charts
Empty states SHALL hide Choose charts and the catalog.

#### Scenario: Empty hides selection
- **WHEN** Trends cannot draw a chart
- **THEN** Choose charts and the catalog are not shown

### Requirement: Sheet choices match the language pills
A selected name SHALL use the same filled pill as the active language. An unselected name SHALL use the same outlined pill as an inactive language choice. The sheet SHALL NOT paint a series color or a status dot.

#### Scenario: Sheet choices match the language pills
- **WHEN** the Choose charts sheet is open
- **THEN** a selected name uses the filled language pill, an unselected name uses the outlined language pill, and the sheet does not paint a series color or a status dot

### Requirement: Tap a scored day
Activating a scored day column SHALL use the full height of that strip as the hit target and SHALL select that cycle day on every visible symptom card.

#### Scenario: A tap selects that day on every card
- **WHEN** the user activates a scored day column on one symptom card
- **THEN** that cycle day is selected on every visible symptom card

### Requirement: Scored strips on the selected day are outlined
Every displayed cycle strip that has a logged score on the selected cycle day SHALL show the selected bar outline.

#### Scenario: Matching strips are outlined
- **WHEN** hot flushes and sleep are each scored on day 7 of two displayed cycles and the user activates day 7
- **THEN** every one of those hot-flush and sleep strips shows the selected bar outline

### Requirement: Selecting a day does not change card height
Selecting, scrubbing, or clearing a cycle day SHALL leave every symptom card the same height. Cards SHALL NOT grow a readout under the day ticks.

#### Scenario: Day 7 leaves the cards the same height
- **WHEN** the user activates day 7, scrubs to another day, and then clears the day
- **THEN** every symptom card stays the same height as before the day was selected

### Requirement: A quiet card still shows the ruler
A card with no score and no dose or schedule change on the selected day SHALL show the dashed ruler and no selected outline.

#### Scenario: Low mood has no outline on day 7
- **WHEN** low mood has no score and no dose or schedule change on day 7 and the user activates day 7
- **THEN** low mood shows the ruler with no outline

### Requirement: Tap empty plot clears the selection
Activating empty plot area SHALL clear the selected day, every bar outline, the day ruler, and the day inspector bar.

#### Scenario: Tap empty plot clears
- **WHEN** a day is selected and the user taps the plot away from any day column
- **THEN** every outline, the day ruler, and the day inspector bar are gone

### Requirement: One day ruler across the cards
Selecting a cycle day SHALL set that day on every symptom card. A dashed line SHALL run through every card and the gaps between cards, centered on that day, and SHALL NOT intercept taps. The line SHALL run through the full height of each card. A badge at the top SHALL read “Day D” in English and “Tag D” in German and SHALL stay inside the plot.

#### Scenario: A tap draws the ruler on every card
- **WHEN** the user activates a scored day on one symptom card
- **THEN** every symptom card shows a dashed line through that cycle day and the badge names that day

#### Scenario: The line leaves the bars tappable
- **WHEN** the ruler is visible and the user activates a scored bar
- **THEN** that bar still receives the tap

#### Scenario: The badge stays inside the plot
- **WHEN** the selected day is the first or last day of the shared axis
- **THEN** the badge stays inside the plot and the line stays centered on that day

#### Scenario: The line runs through each card
- **WHEN** a day is selected
- **THEN** the dashed line runs through the full height of every symptom card in both the 3-cycle and 12-cycle layouts

### Requirement: The selected day clears the ruler
Activating the already selected cycle day again SHALL clear the dashed line, the badge, every bar outline, and the day inspector bar. The clear control on that bar SHALL do the same.

#### Scenario: The selected day clears the ruler
- **WHEN** the user activates a column on the already selected cycle day
- **THEN** the dashed line, the badge, every outline, and the day inspector bar are gone

### Requirement: A selected day shows a docked inspector bar
While a cycle day is selected, Trends SHALL show one fixed-height bar docked above the bottom navigation. The bar SHALL hide when no day is selected and SHALL leave no empty reserved space. The bar SHALL name “Day D” (German: “Tag D”), show one medications line above the symptoms, and offer All cycles and a clear control. The bar height SHALL stay the same while the selected day changes.

#### Scenario: Day 7 shows the docked bar
- **WHEN** the user selects cycle day 7
- **THEN** the docked bar is visible above the bottom navigation and names Day 7

#### Scenario: Clearing the day hides the bar
- **WHEN** cycle day 7 is selected and the user clears that day
- **THEN** the docked bar is gone

### Requirement: The inspector bar summarises symptoms
Each selected symptom SHALL appear in chart order with its name, a strength pill or an em dash, and a logged/reaching count. Strength SHALL be the logged value or a min–max range. The bar SHALL keep one reserved symptom line when one symptom is shown and two reserved lines when two or more are shown. When those chips do not fit the reserved lines, the last visible line SHALL show a muted +N for the hidden count.

#### Scenario: Day 7 names each shown symptom
- **WHEN** hot flushes, low mood, and sleep are shown and the user selects day 7
- **THEN** the bar lists those three symptoms with strength and logged/reaching counts

#### Scenario: Extra chips show a hidden count
- **WHEN** more symptom chips are shown than fit in the reserved lines
- **THEN** the last visible line shows +N for the chips that do not fit

### Requirement: Taken medications use the stored dose
The medications line SHALL name each taken medication and the dose stored on that taken log. When that stored dose is missing, the line SHALL use the dose that was active that day. Two taken slots of the same medication and dose on that cycle day SHALL collapse, and a count greater than one SHALL appear on that item. German copy SHALL use Hub for a pump unit.

#### Scenario: Mixed historical doses stay distinct
- **WHEN** one displayed cycle has Estrogel taken at 2 pumps on day 7 and another has 1 pump
- **THEN** the bar shows both doses and does not rewrite the older cycle with the current dose

#### Scenario: Legacy taken logs follow historical dose changes
- **WHEN** taken logs have no stored dose and stored dose changes step the medication from `2 Hub` to `1,5 Hub` and later to `1,125 mg`
- **THEN** the medications line and the Day D sheet show the dose that was active on that cycle day, and cycles with different reconstructed doses do not share one matching group

#### Scenario: German pump unit on the bar
- **WHEN** the active language is German and a taken pump dose is listed
- **THEN** the unit reads Hub and the copy does not use Beschwerde

### Requirement: Taken medications group matching cycles
Cycles shorter than the selected day SHALL be omitted. Matching taken sets SHALL share one group, newest first. When every remaining cycle matches and more than one remains, the line SHALL read “All N cycles” (German: “Alle N Zyklen”). One remaining cycle SHALL name its date. None taken SHALL read “No medications logged” (German: “Keine Medikamente eingetragen”). A mixed empty group SHALL use that same empty copy after its dates.

#### Scenario: Matching cycles share one line
- **WHEN** every remaining cycle has the same taken medications and doses on the selected day and more than one cycle remains
- **THEN** the bar shows one all-cycles line for that set

#### Scenario: One remaining cycle names its date
- **WHEN** only one displayed cycle reaches the selected day
- **THEN** the medications line names that cycle’s date and does not say All 1 cycles

#### Scenario: No taken medication
- **WHEN** no remaining cycle has a dose logged as taken on the selected day
- **THEN** the bar reads No medications logged

#### Scenario: A mixed empty cycle is named
- **WHEN** one remaining cycle has a taken medication and another has none
- **THEN** the empty cycle’s dates are followed by No medications logged

### Requirement: The day inspector opens a Day D sheet
Tapping the docked bar or “All cycles ›” (German: “Alle Zyklen ›”) SHALL open a sheet titled “Day D” (German: “Tag D”). The sheet SHALL list medications for every remaining cycle, newest first, then any dose or schedule change on that day. It SHALL then list each selected symptom with one row per remaining cycle, newest first, naming the strength or “No entry” (German: “Kein Eintrag”). Close SHALL dismiss that sheet. German symptom copy SHALL use Symptome and SHALL NOT use Beschwerde.

#### Scenario: All cycles opens the Day 7 sheet
- **WHEN** day 7 is selected and the user opens All cycles
- **THEN** the sheet title is Day 7, medications and symptoms are listed newest cycle first, and Close dismisses it

### Requirement: The Day D sheet aligns cycle rows
The Day D sheet SHALL name each remaining cycle with a date that has no trailing colon. At ordinary text sizes, that cycle’s value SHALL sit on the same row. A logged strength SHALL read “Strength N” (German: “Stärke N”). A symptom with no score on any remaining cycle SHALL show one line equivalent to “No entries in these cycles” (German: “Keine Einträge in diesen Zyklen”).

#### Scenario: Cycle dates omit a trailing colon
- **WHEN** the Day D sheet lists remaining cycles
- **THEN** each cycle date has no trailing colon, and the matching medication or symptom value sits on that same row

#### Scenario: A quiet symptom collapses on the Day D sheet
- **WHEN** a selected symptom has no score on any remaining cycle for the open day
- **THEN** that symptom’s Day D block shows “No entries in these cycles” in English or “Keine Einträge in diesen Zyklen” in German, and does not list a “No entry” row for each cycle

### Requirement: The Day D sheet shows a filled-in strength
If a strength was filled in for display, the Day D sheet SHALL show that filled-in wording as the more precise dose. Stored dose text SHALL stay unchanged.

#### Scenario: A clarified Hub day shows the filled-in strength
- **WHEN** a taken log stores `1 Hub` and a later clarification fills in `0,75 mg` for that same dose
- **THEN** the Day D sheet shows that filled-in wording and the stored log still reads `1 Hub`

### Requirement: The selected day reads stronger
Bars on the selected cycle day SHALL read at full strength. Bars on other days SHALL read slightly calmer. The matching day tick SHALL read stronger.

#### Scenario: Bars on the selected day read stronger
- **WHEN** a cycle day is selected
- **THEN** bars on that day read at full strength, other bars read slightly calmer, and that day’s tick reads stronger

### Requirement: The ruler follows what is shown
Changing the cycle count or the shown symptoms SHALL keep the selected day while at least one symptom card remains and that day is still on the shared axis. Each remaining card SHALL update its outlines for that day, and the docked bar SHALL update its summaries. The system SHALL clear the ruler, the outlines, and the bar when no symptom card remains, or when the day is past the shared axis.

#### Scenario: More cycles keep the selected day
- **WHEN** a day is selected and the user shows more cycles that still include that day
- **THEN** the ruler stays on that day and the docked bar updates its symptom and medication summaries

#### Scenario: Turning one symptom off keeps the day
- **WHEN** a day is selected and the user turns off one shown symptom while another symptom card remains
- **THEN** the ruler stays on that day and the remaining cards update their outlines

#### Scenario: Turning every symptom off clears the ruler
- **WHEN** a day is selected and the user turns off every symptom
- **THEN** the ruler and the docked bar are gone

### Requirement: Compact dates and wider bars
Each symptom card SHALL place the cycle-date label close to the card’s left edge. The label column SHALL fit a short English or German date, such as “Mar 1” or “12. Okt”, without clipping or wrapping. A thin gap SHALL separate that label from day 1. Mini bars SHALL use the wider plot and SHALL keep a thin gap so neighboring days stay separate.

#### Scenario: Short dates stay on one line
- **WHEN** Trends shows cycles from one calendar year in English or German
- **THEN** each cycle-date label sits close to the card’s left edge and is fully visible on one line

#### Scenario: Neighboring bars stay separate
- **WHEN** a strip shows scored days next to each other
- **THEN** each bar is wider than half its day column and a thin gap remains between neighbors

### Requirement: A horizontal scrub moves the ruler
Dragging horizontally on the chart stack SHALL move the selected cycle day and the dashed ruler with the finger. The drag SHALL keep working across every symptom card and the gaps between cards. Cards SHALL stay compact whether or not a day is selected. A vertical drag SHALL keep scrolling the Trends page. A horizontal scrub SHALL NOT scroll the page at the same time.

#### Scenario: A sideways drag slides the ruler
- **WHEN** the user drags horizontally along a cycle strip
- **THEN** the selected day and the dashed ruler follow the finger

#### Scenario: A sideways drag crosses a card gap
- **WHEN** a day is selected and the user drags horizontally on a symptom card below the first
- **THEN** the selected day and the dashed ruler keep following the finger across later days

#### Scenario: A vertical drag still scrolls
- **WHEN** the user drags vertically on the Trends page
- **THEN** the page scrolls

### Requirement: A change mark sits on its cycle strip
When a stored dose or schedule change falls inside a displayed cycle, each symptom block SHALL mark that cycle day on that cycle’s strip with a high-contrast downward triangle. The triangle SHALL sit at the top edge of that strip the same way on a scored day and on a gap day. Each change in one cycle SHALL get its own mark. Schedule changes SHALL stay marked. A compact legend SHALL name the marker as a dose or schedule change.

#### Scenario: Each change is marked on every block
- **WHEN** a displayed cycle contains one dose change and one schedule change
- **THEN** each symptom block marks both changes on their cycle strips

#### Scenario: A scored day keeps its bar
- **WHEN** a change falls on a scored day
- **THEN** that strip draws the strength bar and the triangle

### Requirement: A gap-day mark is not a bar
When the change’s day has no score, the strip SHALL show the triangle and SHALL NOT draw a strength bar. The day sheet SHALL name the change and SHALL list that cycle as no entry for a symptom with no score.

#### Scenario: A change on a gap day
- **WHEN** a stored dose or schedule change falls on a displayed cycle day with no score for that symptom
- **THEN** that strip shows the triangle, draws no strength bar, and the day sheet names the change and lists that cycle as no entry

### Requirement: Changes and scores before a cycle day are omitted
A change whose effective date is before the first logged period start, or outside the displayed cycles, SHALL NOT be shown. A score dated before the first logged period start SHALL NOT be plotted.

#### Scenario: A change before the first period
- **WHEN** the only stored change is effective before the first logged period start
- **THEN** Trends does not mark that change

#### Scenario: A change outside the displayed cycles
- **WHEN** a stored change is effective in a logged cycle that is not among the displayed cycles
- **THEN** Trends does not mark that change

#### Scenario: A score before the first period
- **WHEN** a score is dated before the first logged period start
- **THEN** that score is not plotted

### Requirement: A mark names the change and does not claim a cause
Activating a mark SHALL select that day. The docked bar SHALL mark that a change sits on the day, and the day sheet SHALL show the medication name snapshot and the new value. The mark SHALL NOT claim the change caused a symptom difference and SHALL NOT advise a treatment change. German copy SHALL use Hub for a pump unit. The medication name MAY stay as stored.

#### Scenario: Activating a mark
- **WHEN** the user activates a dose-change mark
- **THEN** Trends shows the medication name and the new dose, and does not claim the change caused a symptom difference or advise a treatment change

#### Scenario: A scored day includes the change note
- **WHEN** the user activates a day that has a score and a dose change
- **THEN** the day sheet shows the strength and the medication name and new dose, and does not claim the change caused a symptom difference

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

### Requirement: Optional dose cards sit below symptom cards
Trends SHALL show one optional dose card per selected medication below the symptom cards, in the same stack. Dose cards SHALL be hidden by default. The system SHALL NOT add a new tab and SHALL NOT overlay dose on a symptom chart.

#### Scenario: Dose cards stay hidden until chosen
- **WHEN** Trends draws symptom charts and the user has not turned on a medication
- **THEN** no dose card is shown

#### Scenario: A chosen medication draws a dose card
- **WHEN** the user turns on a medication in Choose charts
- **THEN** that medication’s dose card appears below the symptom cards, named with the medication and its scale

### Requirement: Dose cards use stacked cycle strips
Each dose card SHALL use the same stacked mini-strips, newest cycle on top, with cycle day on the x axis. Bar height SHALL be that day’s logged dose on the logged unit used most often in the displayed cycles, starting at 0. Multiple taken doses of the same medication on one day SHALL be summed.

#### Scenario: Same-day taken doses are summed
- **WHEN** one medication has two taken doses on the same cycle day
- **THEN** that day’s bar height is the sum of those logged doses

### Requirement: Dose-card scale is the majority logged unit
The dose-card scale SHALL be the logged unit used most often in the displayed cycles. A strength written beside a count unit SHALL NOT change that day’s logged unit. Adding milligrams as a clarification SHALL keep Hub as the scale when the medication is logged as Hub. Logs outside the displayed cycles SHALL NOT choose the scale.

#### Scenario: Clarifying Hub with mg keeps the Hub scale
- **WHEN** most displayed days are logged as Hub and a later log adds `0,75 mg` beside that Hub amount
- **THEN** the dose card stays on Hub and those Hub days stay Hub bars

#### Scenario: Logs outside the displayed cycles do not choose the scale
- **WHEN** older cycles outside the displayed set are logged in mg and the displayed cycles are logged as Hub
- **THEN** the dose card uses Hub

### Requirement: Incompatible dose units stay marks
Days logged in a unit that cannot plot on the chosen scale SHALL stay a mark that says the dose was logged and the amount is not shown. The system SHALL NOT convert Hub into mg. mg, µg, and g MAY plot on one mass scale. A µg-only medication SHALL stay on µg.

#### Scenario: A Hub day stays a Hub bar when Hub is the scale
- **WHEN** Hub is the majority logged unit and one displayed day is logged as `0,75 mg`
- **THEN** the Hub days stay Hub bars and the mg day is a mark

#### Scenario: A µg-only medication stays on µg
- **WHEN** every readable displayed log of a medication is in µg
- **THEN** the dose card uses µg

### Requirement: A dose card names the medication and scale
The card SHALL name the medication and the scale. The name SHALL always show. Bars SHALL use a muted color per medication, different from symptom bars. When the logged amount varies, the card SHALL show that range, such as `0.5–2 pumps` or `0,5–2 Hub`.

#### Scenario: The dose card keeps the medication name
- **WHEN** a medication dose card is shown
- **THEN** the card names that medication and its scale, and its bars use a muted color different from the symptom bars

#### Scenario: A varying logged amount shows the range
- **WHEN** a medication is logged as `0.5` pumps on one displayed day and `2` pumps on another
- **THEN** the dose card shows `0.5–2 pumps`, or `0,5–2 Hub` in German

### Requirement: A missing or unreadable dose is not a guessed bar
A day with no logged dose SHALL be a gap, not zero. Unreadable dose text SHALL be a mark, not a guessed bar. A taken log with no stored dose SHALL plot from the reconstructed historical dose when that dose can be read on the chart scale.

#### Scenario: A missing dose day is a gap
- **WHEN** a medication has a taken dose on cycle day 2 and none on cycle day 3
- **THEN** that strip has no bar on cycle day 3

#### Scenario: Unreadable dose is a mark
- **WHEN** a taken dose is logged with text the system cannot read
- **THEN** that day shows a mark and the copy says the amount is not shown

### Requirement: A legacy taken log resolves its historical dose
When a taken log has no stored dose, the dose card SHALL reconstruct the dose that was active on that day from stored dose changes, then from the medication’s current dose. A stored non-empty dose SHALL stay unchanged. The reconstructed dose SHALL follow the same scale and unreadable rules as a stored dose.

#### Scenario: A legacy log with no dose changes uses the current dose
- **WHEN** a taken log has no stored dose, the medication has a current dose, and no dose change is stored
- **THEN** that day plots the current dose

#### Scenario: Historical dose changes set the day’s bar
- **WHEN** taken logs have no stored dose and stored dose changes step the medication from `2 Hub` to `1,5 Hub` and later to `1,125 mg`
- **THEN** each day’s bar uses the dose that was active on that day

#### Scenario: A day before the first dose change uses the previous dose
- **WHEN** a taken log with no stored dose is dated before the first stored dose change and that change has a previous dose
- **THEN** that day plots the previous dose

#### Scenario: The last same-day dose edit wins
- **WHEN** two stored dose changes share one effective day and a taken log with no stored dose falls on or after that day
- **THEN** the later of those two edits is the dose used from that day, ordered by logged time and then by stored order

#### Scenario: A stored dose stays as stored
- **WHEN** a taken log stores a non-empty dose
- **THEN** the dose card uses that stored dose even when later dose changes or the current medication dose differ

#### Scenario: An empty reconstruction stays a mark
- **WHEN** a taken log has no stored dose, the medication’s current dose is empty, and no dose change is stored
- **THEN** that day shows a mark and the copy says the amount is not shown

#### Scenario: A clarification still reconstructs the earlier dose
- **WHEN** a taken log has no stored dose, a later clarification-only dose edit exists, and the medication’s current dose differs from that earlier dose
- **THEN** the day before that clarification plots the previous dose, and the chart does not mark the clarification as a dose change

#### Scenario: Whitespace-only stored dose is treated as missing
- **WHEN** a taken log stores only whitespace and the medication has a current dose
- **THEN** that day plots the reconstructed dose rather than a mark

### Requirement: Dose cards keep the day ruler
The dashed day ruler and the existing change triangles SHALL run through the dose cards. The docked day bar SHALL stay fixed-height.

#### Scenario: The ruler runs through a dose card
- **WHEN** a dose card is shown and a cycle day is selected
- **THEN** the dashed day ruler and any change triangle for that day run through the dose card, and the docked day bar stays the same height

### Requirement: Dose card copy names the logged dose
Copy SHALL read “Bar height = logged dose” (German: “Balkenhöhe = eingetragene Dosis”). Unreadable copy SHALL read “Dose logged, amount not shown” (German: “Dosis eingetragen, Menge nicht dargestellt”). A day with no dose SHALL read “No dose logged” (German: “Keine Dosis eingetragen”). An empty card SHALL read “No doses logged in these cycles.” (German: “Keine Dosen in diesen Zyklen eingetragen.”).

#### Scenario: Dose card copy is shown in English and German
- **WHEN** a dose card is shown
- **THEN** the axis copy, unreadable copy, empty-day copy, and empty-card copy match the English and German strings named in this requirement

### Requirement: Dose cards give no medical advice
German copy SHALL keep Symptom and Hub. The cards SHALL NOT give medical advice or causal wording.

#### Scenario: Dose cards do not advise a treatment change
- **WHEN** a dose card is shown
- **THEN** the card does not tell the user she should change a dose or start HRT
