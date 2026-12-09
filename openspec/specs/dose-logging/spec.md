# dose-logging Specification

## Purpose

Allow the user to record whether planned doses for the selected day were taken, using a simple toggle on each medication in the cycle view.

## Requirements

### Requirement: Toggle dose status via med icon
The system SHALL allow the user to toggle planned doses for the selected day between taken and not taken by activating the medication icon for that lane.

#### Scenario: Mark taken
- **WHEN** the selected day has one or more planned doses for a medication and the user activates that medication’s icon while status is not taken
- **THEN** all planned doses for that medication on the selected day are recorded as taken

#### Scenario: Taken from a dose reminder
- **WHEN** a dose reminder fires for one planned slot and the user chooses Taken on that reminder
- **THEN** that slot is recorded as taken the same way as logging it on Cycle

#### Scenario: Lane tap after a reminder take
- **WHEN** a planned slot was recorded as taken from its reminder and the user then activates that medication's icon on Cycle while the lane still shows not taken
- **THEN** the slot remains taken and no second log is recorded for that slot

#### Scenario: Mark not taken
- **WHEN** the selected day has planned doses for a medication recorded as taken and the user activates that medication’s icon
- **THEN** those doses are recorded as not taken (pending)

#### Scenario: No planned dose
- **WHEN** the selected day has no planned doses for a medication
- **THEN** activating the medication icon does not create a taken state for that day

### Requirement: Home Screen widget shows today's untaken medications
The system SHALL show only medications that still have a pending planned slot on the device's current calendar day. The system SHALL NOT show another day's medications as the visible list. When more medications remain than the widget can list as rows, the system SHALL keep the PeriMedi title visible and SHALL mark the overflow with a remaining count. The widget SHALL NOT grow to fit extra rows. Each listed medication SHALL show a white Take label on that medication's color (German: Nehmen).

#### Scenario: Today only
- **WHEN** a medication is pending tomorrow and nothing is pending today
- **THEN** the Home Screen widget shows today's empty chrome, not tomorrow's medication

#### Scenario: Remaining count
- **WHEN** more medications still have a pending planned slot today than the widget lists as rows
- **THEN** the PeriMedi title stays visible and a remaining count marks the medications that are not listed as rows

#### Scenario: Medication icon and Take control
- **WHEN** a medication is listed on the Home Screen widget
- **THEN** that row shows the medication's form icon inside a circle of the medication color, and Take is a white label on a control filled with that same medication color (German: Nehmen)

#### Scenario: Still to take helper
- **WHEN** the Home Screen widget is showing a medication that is still to take
- **THEN** the widget shows "Still to take today" in English or "Heute noch einnehmen" in German under the PeriMedi title

#### Scenario: Last check blanks the helper
- **WHEN** the only remaining row is the brief check
- **THEN** the helper line keeps its height and its text is blank

#### Scenario: Empty list has no helper
- **WHEN** the Home Screen widget has no medications left to show
- **THEN** it does not show "Still to take today" or "Heute noch einnehmen"

#### Scenario: All taken title
- **WHEN** today had planned doses and the widget has no medications left to show
- **THEN** it shows "All taken for today" in English or "Heute alles genommen" in German

#### Scenario: Nothing planned title
- **WHEN** today had no planned doses
- **THEN** the widget shows "Nothing to take today" in English or "Heute nichts zu nehmen" in German

### Requirement: Widget helper and all-taken title
While another medication is still to take, the widget SHALL show the helper "Still to take today" in English or "Heute noch einnehmen" in German under the PeriMedi title. After the last dose is the brief check and nothing else remains to take, that helper line SHALL keep its height and its text SHALL be blank. An empty list SHALL NOT show that helper. When today had planned doses and none remain, the empty title SHALL be "All taken for today" in English or "Heute alles genommen" in German.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** While another medication is still to take, the widget SHALL show the helper "Still to take today" in English or "Heute noch einnehmen" in German under the PeriMedi title. After the last dose is the brief check and nothing else remains to take, that helper line SHALL keep its height and its text SHALL be blank. An empty list SHALL NOT show that helper. When today had planned doses and none remain, the empty title SHALL be "All taken for today" in English or "Heute alles genommen" in German.

### Requirement: Nothing planned title
When today had no planned doses, the empty title SHALL be "Nothing to take today" in English or "Heute nichts zu nehmen" in German.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** When today had no planned doses, the empty title SHALL be "Nothing to take today" in English or "Heute nichts zu nehmen" in German.

### Requirement: Taken from the Home Screen widget
The system SHALL allow the user to record a medication as taken from a Home Screen widget by choosing Take (German: Nehmen), using the same grain as Cycle for today: every remaining pending planned slot for that medication on the current calendar day, each written through the same dose-log path as Cycle. The system SHALL NOT mark other medications taken. The system SHALL NOT mark slots on another day. The check SHALL be visible at the Take tap, before that recording finishes.

#### Scenario: Take from the Home Screen widget
- **WHEN** a medication with pending planned slots today is shown on the Home Screen widget and the user chooses Take
- **THEN** every remaining pending planned slot for that medication on today is recorded as taken the same way as activating that medication's Cycle lane for today, the check is visible at the Take tap and stays as wide as Take (German: Nehmen), then that medication leaves or the next one advances, and no Taken or Genommen chip remains

#### Scenario: Widget Take is Cycle grain for today
- **WHEN** a medication has two planned times still pending today and the user chooses Take on the widget for that medication
- **THEN** both times are taken; other medications' slots stay pending

#### Scenario: Widget Take is idempotent
- **WHEN** the user chooses Take on the widget for a medication whose planned slots today are already taken
- **THEN** those slots stay taken and no second log is created

#### Scenario: Un-take on Cycle returns the medication
- **WHEN** the user marks a medication taken from the widget and later un-takes it on Cycle for today
- **THEN** that medication is eligible for the widget's visible list again and the control reads Take (German: Nehmen)

#### Scenario: Cycle or reminder take does not flash a check
- **WHEN** the user marks a medication taken on Cycle or from a reminder
- **THEN** the widget does not show a check for that take

#### Scenario: Unstored snapshot does not reload the widget
- **WHEN** a medication is recorded as taken and that attempt does not store the widget snapshot
- **THEN** the system does not reload the Home Screen widget timeline for that attempt

### Requirement: Widget check then the medication leaves
The capsule SHALL then show the check briefly, then that medication SHALL leave the list or the next medication SHALL advance, and no Taken or Genommen chip SHALL remain. The check capsule SHALL stay as wide as Take in the active language (German: Nehmen). A second activation after those slots are taken SHALL leave them taken and SHALL NOT create a second log.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** The capsule SHALL then show the check briefly, then that medication SHALL leave the list or the next medication SHALL advance, and no Taken or Genommen chip SHALL remain. The check capsule SHALL stay as wide as Take in the active language (German: Nehmen). A second activation after those slots are taken SHALL leave them taken and SHALL NOT create a second log.

### Requirement: Widget take does not mark other doses
Un-take SHALL NOT be available on the widget; un-taking on Cycle for today SHALL make that medication eligible for the widget again with a Take label (German: Nehmen). Marking a medication taken on Cycle or from a reminder SHALL NOT show that check.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** Un-take SHALL NOT be available on the widget; un-taking on Cycle for today SHALL make that medication eligible for the widget again with a Take label (German: Nehmen). Marking a medication taken on Cycle or from a reminder SHALL NOT show that check.

### Requirement: Taken visual uses medication color
The system SHALL reflect taken status on the cycle chart using the medication’s color for taken-day fills and taken indicator styling.

#### Scenario: Taken day fill
- **WHEN** a planned dose day is marked taken for a medication
- **THEN** the corresponding day cell on that med’s lane uses a tint derived from the medication color, inset slightly from the lane edges
