# backup-and-sample Specification

## Purpose

Let the user back up and restore local data, load a realistic sample dataset, or clear local data without a server.

## Requirements

### Requirement: Export and import local data
The system SHALL allow the user to export all app data as a JSON file and import a previously exported backup into the on-device store. Export SHALL produce a shareable or savable file. Import SHALL accept a valid version-1 PeriMedi JSON backup.

#### Scenario: Export
- **WHEN** the user exports data
- **THEN** a JSON backup file is produced containing medications, schedules, dose logs, remarks, symptom scores, custom symptoms, periods, cycle settings, and dose/schedule change events and the user can save or share that file

#### Scenario: Export matches a later import of custom symptoms
- **WHEN** the user exports after two custom symptoms with the same name, ignoring case, were combined, and a score remains whose custom id is not in that list
- **THEN** the file contains one of those symptoms, the scores kept for it, and not the unknown custom score, and importing that file yields those same custom symptoms and scores

#### Scenario: Export includes a late score for a duplicate this device combined
- **WHEN** a duplicate this device combined was already removed, the kept symptom remains, and a score then arrives for the removed id
- **THEN** the export includes that score on the kept symptom, and this device has stored the pair under the key perimedi.rememberedScoreRewrites

#### Scenario: Export omits a late score this device never combined
- **WHEN** a score arrives for a removed duplicate id and this device never combined that pair
- **THEN** the export omits that score

#### Scenario: Import
- **WHEN** the user imports a valid backup file
- **THEN** local data is replaced with the imported payload

#### Scenario: Import version-1 backup
- **WHEN** the user imports a valid version-1 JSON backup
- **THEN** local data is replaced with that payload

#### Scenario: Import older backup without change events
- **WHEN** the user imports a valid version-1 backup that has no change-event list
- **THEN** medications, periods, scores, and other payload fields restore and change events are empty

#### Scenario: Import older backup without a stored taken dose
- **WHEN** the user imports a valid version-1 backup whose dose logs have no stored taken dose
- **THEN** those dose logs restore and have no stored taken dose

### Requirement: Taken dose round-trips in backup
New exports SHALL include the stored taken dose when a dose log has one. Import SHALL restore that dose when present. Sample taken logs SHALL store the dose that applied when the sample was built.

#### Scenario: Export after a take
- **WHEN** the user records a planned dose as taken and exports
- **THEN** that dose log in the JSON includes the stored taken dose

#### Scenario: Sample taken logs store a dose
- **WHEN** the user loads sample data
- **THEN** each sample dose log recorded as taken includes the dose that applied for that slot

### Requirement: Import asks before it replaces entries
After the user picks a valid backup, and before any current entry is written over, the system SHALL show the same inset cream confirm card used for sample data, with Cancel on the left and one primary confirm action on the right. The card SHALL say that all current entries will be replaced. Cancel SHALL leave current entries unchanged. Confirm SHALL replace local data with that backup. An invalid file SHALL show the import failure, SHALL NOT ask, and SHALL NOT change current entries.

#### Scenario: A valid file shows the card before anything is replaced
- **WHEN** the user picks a valid backup file
- **THEN** the confirm card appears, says that this cannot be undone, and medications, schedules, dose logs, scores, custom symptoms, periods, and cycle settings are still the current entries

#### Scenario: Cancel keeps current entries
- **WHEN** the user picks a valid backup and cancels the card
- **THEN** those current entries stay as they were

#### Scenario: Confirm replaces entries
- **WHEN** the user confirms the card
- **THEN** local data is replaced with the imported payload

#### Scenario: An invalid file does not ask
- **WHEN** the user picks a file that is not a valid version-1 backup
- **THEN** the import failure is shown, the confirm card does not appear, and current entries stay as they were

### Requirement: Change events round-trip in backup
New exports SHALL include the dose/schedule change-event list. Import SHALL restore those events when present. The system SHALL NOT invent change events that were not in the backup or recorded from a medication save.

#### Scenario: Export after two dose changes
- **WHEN** the user changes a medication’s dose, changes it back, and exports
- **THEN** the JSON includes both change events

### Requirement: Sample data
The system SHALL provide a loadable sample dataset for a typical woman about 40 (35–45) in perimenopause: transdermal estradiol, cyclic micronized progesterone, local vaginal estradiol, common supplements, non-overlapping irregular periods (mixed short and long gaps, mixed flow), recent dose logs, and structured symptom scores. The sample SHALL include at least four logged cycles that each have symptom scores so Trends can show a multi-cycle picture.

#### Scenario: Load sample
- **WHEN** the user confirms loading sample data
- **THEN** local data is replaced with the sample set, cycle settings reflect the sample averages, the selected day is today, and Cycle shows the sample medications and the current cycle window

#### Scenario: Sample has four scored cycles
- **WHEN** the user loads sample data
- **THEN** at least four logged cycles contain symptom scores so Trends can plot more than two points

#### Scenario: Sample visit range has taken doses
- **WHEN** the user loads sample data and opens the default visit range
- **THEN** each medication listed for that range has at least one taken dose

#### Scenario: Sample and clear use a confirm card
- **WHEN** the user activates load sample or clear data
- **THEN** an inset cream confirm card appears over a light veil of the app (not a system action sheet), with Cancel on the left and one confirm action on the right. Clear uses the destructive confirm. Load sample uses the primary confirm.

### Requirement: Sample dose changes and dates on today
The sample SHALL include at least two stored dose changes. Sample dates SHALL be anchored on the app’s current today so Cycle shows the sample immediately. Loading sample SHALL move the selected day to today.

#### Scenario: Sample has two dose changes
- **WHEN** the user loads sample data
- **THEN** at least two stored dose-change events are present

### Requirement: Clear data
The system SHALL allow the user to clear local app data and restore default cycle settings.

#### Scenario: Clear all
- **WHEN** the user confirms clear data
- **THEN** medications, schedules, dose logs, remarks, symptom scores, and periods are removed and default cycle settings are restored

### Requirement: Backup and sample UI follows active language
The system SHALL present backup, sample-load, import, export, and clear-data UI chrome (titles, button labels, confirmations, status messages) in the active language.

#### Scenario: More backup section in German
- **WHEN** the active language is German and the user opens the More backup area
- **THEN** export, import, sample, and clear controls are labeled in German

#### Scenario: Import confirmation in German
- **WHEN** the active language is German and the user picks a valid backup
- **THEN** the confirm card is in German and says that all current entries will be replaced and that this cannot be undone

### Requirement: Backup payload is language-independent
The system SHALL export and import user data without translating stored field values; language preference MAY be stored separately from clinical domain data and MUST NOT rewrite user text on import.

#### Scenario: Import keeps user text
- **WHEN** the user imports a backup containing medication names and notes
- **THEN** those strings are restored exactly as stored in the backup

### Requirement: Sample dataset content is fixed demo data
The system SHALL load sample domain data (medications, periods, logs, remarks, symptom scores) as a fixed demo set; sample chrome and confirmations follow the active language, but sample entity text need not be dual-authored for every language.

#### Scenario: Load sample under German UI
- **WHEN** the active language is German and the user confirms loading sample data
- **THEN** local data is replaced with the sample set and the confirmation/success chrome is in German
