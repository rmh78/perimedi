# symptoms Specification

## Purpose

Let the user log structured symptom scores for a date (easy today, analyzable later) and show those scores on Cycle and Month.

## Requirements

### Requirement: Structured log for a date
The system SHALL present one symptom log screen for the selected date with eleven rows in three visible groups and no extra taps to reach a group: Body (Hot flushes, Heart, Sleep, Joints), Mood (Low mood, Irritability, Anxiety, Exhaustion), Intimacy (Sexual, Bladder, Dryness).

#### Scenario: Open log from day card
- **WHEN** the user activates + Symptom for the selected date
- **THEN** the log screen shows the eleven rows grouped Body / Mood / Intimacy (or Körper / Stimmung / Intim in German), each with four unlabeled-as-none steps 1–4, then a Custom group (Eigene in German) with a control labeled New symptom (German: Neues Symptom) and no name field until that control is used, no daily note, and no row is pre-filled

#### Scenario: Add, score, rename, and delete a custom symptom
- **WHEN** the user adds the name Brain fog, scores it 2, renames it to Fog, then confirms delete
- **THEN** the add dialog is titled New symptom (German: Neues Symptom) and the edit dialog is titled Edit symptom (German: Symptom bearbeiten), both commit with Save (German: Speichern), the row appears under Custom, the score is stored under a stable id, the rename keeps that id and shows Fog, and delete removes that symptom and its scores while other symptoms on those dates remain

### Requirement: German symptom labels and the 1–4 scale
German group labels SHALL be Körper, Stimmung, Intim, Heart SHALL be labeled Herzstolpern in German, Low mood SHALL be labeled Niedrige Stimmung so the group and the symptom do not share a name, Sexual SHALL be labeled Lust auf Sex, and Bladder SHALL be labeled Harndrang. Each row SHALL use a 1–4 scale in the same direction (higher is worse). Leaving a row blank SHALL mean none for that symptom.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** German group labels SHALL be Körper, Stimmung, Intim, Heart SHALL be labeled Herzstolpern in German, Low mood SHALL be labeled Niedrige Stimmung so the group and the symptom do not share a name, Sexual SHALL be labeled Lust auf Sex, and Bladder SHALL be labeled Harndrang. Each row SHALL use a 1–4 scale in the same direction (higher is worse). Leaving a row blank SHALL mean none for that symptom.

### Requirement: Step words and the Custom group
The four steps SHALL use short words that fit that symptom (for example Sleep uses English restless / poor / very poor / awful and German unruhig / schlecht / sehr schlecht / miserabel, not strong). The system SHALL NOT paste official MRS questionnaire wording; symptom names SHALL be the short product names above. The log screen SHALL NOT include a free-text note on a score. After the three groups, the log screen SHALL show a Custom group (German: Eigene).

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** The four steps SHALL use short words that fit that symptom (for example Sleep uses English restless / poor / very poor / awful and German unruhig / schlecht / sehr schlecht / miserabel, not strong). The system SHALL NOT paste official MRS questionnaire wording; symptom names SHALL be the short product names above. The log screen SHALL NOT include a free-text note on a score. After the three groups, the log screen SHALL show a Custom group (German: Eigene).

### Requirement: New symptom control
Each saved custom name SHALL be underlined. A control labeled “New symptom” (German: “Neues Symptom”) SHALL sit below those names. Activating it SHALL open one dialog on top of the log screen titled “New symptom” (German: “Neues Symptom”), with an empty name field whose placeholder is “New symptom” (German: “Neues Symptom”) and that shows no separate visible Name label.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** Each saved custom name SHALL be underlined. A control labeled “New symptom” (German: “Neues Symptom”) SHALL sit below those names. Activating it SHALL open one dialog on top of the log screen titled “New symptom” (German: “Neues Symptom”), with an empty name field whose placeholder is “New symptom” (German: “Neues Symptom”) and that shows no separate visible Name label.

### Requirement: Edit symptom dialog
Activating an underlined name SHALL open that same dialog titled “Edit symptom” (German: “Symptom bearbeiten”), already filled with the name, so the user can rename it or delete it. While that field is focused, the field SHALL remain visible above the keyboard. At eight custom symptoms that control SHALL be absent and the screen SHALL say “Up to 8 custom symptoms” (German: “Höchstens 8 eigene Symptome”).

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** Activating an underlined name SHALL open that same dialog titled “Edit symptom” (German: “Symptom bearbeiten”), already filled with the name, so the user can rename it or delete it. While that field is focused, the field SHALL remain visible above the keyboard. At eight custom symptoms that control SHALL be absent and the screen SHALL say “Up to 8 custom symptoms” (German: “Höchstens 8 eigene Symptome”).

### Requirement: Custom name length and dialog buttons
A name longer than 40 characters SHALL be refused with “Up to 40 characters” (German: “Höchstens 40 Zeichen”). The save control in that dialog SHALL read Save (German: Speichern). Cancel SHALL sit on the left of that row. When editing, Delete SHALL sit between Cancel and Save.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** A name longer than 40 characters SHALL be refused with “Up to 40 characters” (German: “Höchstens 40 Zeichen”). The save control in that dialog SHALL read Save (German: Speichern). Cancel SHALL sit on the left of that row. When editing, Delete SHALL sit between Cancel and Save.

### Requirement: Delete custom symptom confirmation
Delete SHALL replace that dialog’s contents with “Delete {{name}} and all its past scores?” (German: “{{name}} und alle bisherigen Werte löschen?”) and the confirm button SHALL stay Delete (German: Löschen), with Cancel on the left and Delete on the right. A saved custom symptom SHALL appear under that headline and SHALL use the same 1–4 scale. Custom names and catalog names SHALL share one column, and their 1–4 numbers SHALL share one column.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** Delete SHALL replace that dialog’s contents with “Delete {{name}} and all its past scores?” (German: “{{name}} und alle bisherigen Werte löschen?”) and the confirm button SHALL stay Delete (German: Löschen), with Cancel on the left and Delete on the right. A saved custom symptom SHALL appear under that headline and SHALL use the same 1–4 scale. Custom names and catalog names SHALL share one column, and their 1–4 numbers SHALL share one column.

### Requirement: Group headlines and custom step words
Each group headline SHALL have the same hairline above it as the line under the sheet title. Custom steps SHALL use one shared set of words (English mild / mid / strong / intense, German leicht / mittel / stark / extrem). The user MAY keep at most eight custom symptoms by adding. A name SHALL be at most 40 characters, SHALL NOT be blank, and SHALL NOT repeat another custom name when compared without regard to case. The typed name SHALL NOT be translated.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** Each group headline SHALL have the same hairline above it as the line under the sheet title. Custom steps SHALL use one shared set of words (English mild / mid / strong / intense, German leicht / mittel / stark / extrem). The user MAY keep at most eight custom symptoms by adding. A name SHALL be at most 40 characters, SHALL NOT be blank, and SHALL NOT repeat another custom name when compared without regard to case. The typed name SHALL NOT be translated.

### Requirement: Rename and delete keep the eleven defaults
Rename SHALL keep the same id so past scores stay attached and SHALL show the new name. Delete SHALL ask for confirmation, then remove that custom symptom and every score with its id on every date. Other symptoms on those dates SHALL stay. The eleven default rows SHALL stay in the same order.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** Rename SHALL keep the same id so past scores stay attached and SHALL show the new name. Delete SHALL ask for confirmation, then remove that custom symptom and every score with its id on every date. Other symptoms on those dates SHALL stay. The eleven default rows SHALL stay in the same order.

### Requirement: Missing is not zero
The system SHALL treat a row the user does not touch as none and SHALL NOT store it (missing, not a stored 0). The user SHALL NOT be required to fill all eleven rows. Choosing a 1–4 value SHALL store that row immediately. A new choice for an id on that calendar day SHALL replace that id’s score for the day. At most one scored record exists per id per calendar day. There SHALL NOT be a 0 control. The sheet SHALL show Done.

#### Scenario: Partial day
- **WHEN** the user sets today Hot flushes to 3, Sleep to 2, and Joints to 1 and leaves the other eight rows untouched
- **THEN** those three scores are stored for today and the eight untouched ids are absent (not stored as 0)

#### Scenario: Replace same id same day
- **WHEN** the user later sets today’s Hot flushes to 4
- **THEN** today’s Hot flushes score is 4 and no second Hot flushes record exists for that date

### Requirement: Done does not revert a stored score
Done and the header close control dismiss the sheet and SHALL NOT revert a score already stored. The sheet SHALL NOT have a Save control for the day’s scores. Adding or renaming a custom name uses its own control and does not rewrite other scores.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** Done and the header close control dismiss the sheet and SHALL NOT revert a score already stored. The sheet SHALL NOT have a Save control for the day’s scores. Adding or renaming a custom name uses its own control and does not rewrite other scores.

### Requirement: Stable ids and higher-is-worse
Each scored record SHALL use a stable id that is never translated: `hot_flash`, `heart`, `sleep`, `joints`, `mood`, `irritability`, `anxiety`, `exhaustion`, `sexual`, `bladder`, `vaginal_dryness`. Every id SHALL be `higher_is_worse`. Each record SHALL include the calendar date, severity 1–4, and `loggedAt` with time. New saves SHALL omit episode count and SHALL omit a free-text note. Older backups MAY still carry an optional note field; the log screen SHALL NOT edit it.

#### Scenario: Export a partial day
- **WHEN** the user exports after logging today Hot flushes 3, Sleep 2, and Joints 1
- **THEN** the JSON includes those records with id, severity, date, and loggedAt, and untouched ids are absent

### Requirement: Display scores on Cycle and Month
The system SHALL show logged scores on Cycle and Month in a compact way (short label plus value, dots, or compact digits). Symptom marks SHALL appear on the cycle strip and month cells for dates that have scores. Activating a Cycle score chip SHALL open the log screen for that date. The selected-day summary SHALL NOT delete a score.

#### Scenario: Selected day has scores
- **WHEN** the selected date has Hot flushes 3, Sleep 2, and Joints 1
- **THEN** Cycle shows those compact scores and Month marks that day as having symptoms

#### Scenario: Open log from a score chip
- **WHEN** the user activates a selected-day score chip
- **THEN** the log screen opens for that date with the saved values filled and untouched rows still empty

### Requirement: Edit and delete like the log screen
The system SHALL let the user change or clear a day’s scores from the same log screen. Choosing a selected 1–4 value again SHALL clear that row immediately (missing, not a stored 0).

#### Scenario: Clear a row
- **WHEN** the user opens a day that has Sleep 2 and clears Sleep
- **THEN** Sleep is absent for that date and other scores for that date remain

### Requirement: Averages use scores only
Later analysis SHALL compute means from scored records only. Missing ids SHALL NOT enter those means as zeros or as scores.

#### Scenario: Missing ids do not change averages
- **WHEN** a date has no Hot flushes score
- **THEN** that date is omitted from a Hot flushes mean (it is not treated as 0)

### Requirement: Backup stays compatible
The system SHALL keep version-1 JSON export and import working. Older backups that have remarks and no symptom score list SHALL import. New exports SHALL include the symptom score list and the custom symptom list (id, name, and order). A version-1 backup with no custom symptom list SHALL import with no custom symptoms. The system SHALL NOT require a PeriMedi server to store scores. Import SHALL drop a score whose id is a custom symptom id that is not in the imported custom symptom list.

#### Scenario: Import older backup
- **WHEN** the user imports a valid version-1 backup that has remarks and no symptom scores
- **THEN** medications, periods, remarks, and other payload fields restore and symptom scores are empty

### Requirement: Import keeps listed custom scores
Catalog scores and scores for custom symptoms that are in that list SHALL remain.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** Catalog scores and scores for custom symptoms that are in that list SHALL remain.

### Requirement: Synced custom symptoms stay one list
When custom symptom rows are combined, the system SHALL keep one row for each name compared without regard to case. The kept row SHALL be the earlier order, and the lower id when the order is the same. Scores that used a removed row's id SHALL remain on the kept id. A score that arrives after a duplicate this device combined was removed SHALL stay on the kept symptom while that symptom remains, SHALL mark that day on Cycle and Month, and SHALL appear in an export on the kept id.

#### Scenario: Two devices add the same name
- **WHEN** combined rows include Fog with a score on 15 March and fog with a score on 16 March
- **THEN** one Fog symptom remains, both scores stay on that symptom, and the export lists that symptom and both scores

#### Scenario: Same day from both devices
- **WHEN** both rows scored that shared name on 15 March and the later logged time has severity 4
- **THEN** 15 March keeps severity 4 and does not keep a second score

#### Scenario: Same logged time and severity
- **WHEN** two scores for one day share a logged time and a severity, and the episode counts are 4 and 1
- **THEN** the day keeps count 4 whichever score is read first

#### Scenario: Same count
- **WHEN** those scores also share an episode count and the notes differ
- **THEN** the note that sorts later is kept

#### Scenario: Same note
- **WHEN** those scores also share a note and the original ids differ
- **THEN** the lower original id supplies the kept score

#### Scenario: Late score for a duplicate this device combined
- **WHEN** a duplicate this device combined is already gone and a score arrives for that removed id while the kept symptom remains
- **THEN** the score stays on the kept symptom, Cycle and Month mark the day, and the export includes it

#### Scenario: Late score on a device that never combined the pair
- **WHEN** a score arrives for a removed duplicate id and this device never combined that pair
- **THEN** the score stays hidden, Cycle and Month do not mark the day, and the export omits it

#### Scenario: Late score after the kept symptom is gone
- **WHEN** this device combined the duplicate, the kept symptom is also gone, and a score arrives for the removed id
- **THEN** that score does not mark the day and is absent from the export

#### Scenario: Late score follows a winner that later loses
- **WHEN** this device combined a duplicate into a kept symptom and later combined that symptom into an earlier row of the same name, and a score arrives for the first removed id while the earlier row remains
- **THEN** the score stays on that earlier row

#### Scenario: Score for a missing custom symptom
- **WHEN** a score uses a custom id that was never a removed duplicate and is not in the combined custom symptom list
- **THEN** that score does not mark the day on Cycle or Month and is absent from the export

#### Scenario: Import of that export
- **WHEN** the user imports the export of the combined rows
- **THEN** the custom symptoms and scores match the export

### Requirement: Remembered score rewrites
This device stores that pair under the key perimedi.rememberedScoreRewrites. A device that never combined the pair SHALL leave the score hidden, SHALL NOT mark the day, and SHALL omit the score from the export. When a kept id later loses to another row this device combines, a score for the earlier removed id SHALL stay on the symptom that remains. When that kept symptom is also gone, the score SHALL NOT mark the day and SHALL be absent from the export.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** This device stores that pair under the key perimedi.rememberedScoreRewrites. A device that never combined the pair SHALL leave the score hidden, SHALL NOT mark the day, and SHALL omit the score from the export. When a kept id later loses to another row this device combines, a score for the earlier removed id SHALL stay on the symptom that remains. When that kept symptom is also gone, the score SHALL NOT mark the day and SHALL be absent from the export.

### Requirement: One score per id per day
A calendar day SHALL keep one score for that id: the later logged time, then the higher severity, then the higher episode count (a missing count loses), then the note that sorts later (a missing note loses), then the lower original id. The system SHALL NOT remove a custom symptom with a distinct name because the list is past eight.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** A calendar day SHALL keep one score for that id: the later logged time, then the higher severity, then the higher episode count (a missing count loses), then the note that sorts later (a missing note loses), then the lower original id. The system SHALL NOT remove a custom symptom with a distinct name because the list is past eight.

### Requirement: Unknown custom scores stay off the export
A score whose custom id was never a removed duplicate and is not in the combined list SHALL NOT mark a symptom day on Cycle or Month and SHALL NOT appear in an export. An export of the combined rows SHALL contain the same custom symptoms and the same scores that an import of that export would keep.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** A score whose custom id was never a removed duplicate and is not in the combined list SHALL NOT mark a symptom day on Cycle or Month and SHALL NOT appear in an export. An export of the combined rows SHALL contain the same custom symptoms and the same scores that an import of that export would keep.
