# medications Specification

## Purpose

Let the user define medications with form, default dose, and color so they can be scheduled, shown on the cycle chart, and distinguished visually.

## Requirements

### Requirement: Unified medication dialog
The system SHALL allow the user to add and edit a medication including form, default dose, color, primary schedule, and whether reminders fire at take times, in a single dialog without requiring a separate primary-schedule-only flow.

#### Scenario: Add medication with schedule
- **WHEN** the user saves a new medication with a valid name, default dose, and at least one take time
- **THEN** the medication and its primary schedule are persisted and the dialog closes

#### Scenario: Edit existing medication
- **WHEN** the user opens an existing medication and saves changes
- **THEN** the medication fields and primary schedule are updated

#### Scenario: Remind at take times
- **WHEN** the user saves a medication with reminders on
- **THEN** pending take times for that medication are eligible for dose reminders

#### Scenario: Remind off
- **WHEN** the user saves a medication with reminders off
- **THEN** that medication does not produce dose reminders until reminders are turned on again

### Requirement: Reminder switch and outside blocks
The per-medication reminder switch SHALL be labeled "Remind me" (German: "Erinnere mich"). It SHALL sit after take times and before the Type picker. A new medication SHALL start with that switch on. Under the switch, not in the footer, and only while that switch is on, the dialog SHALL show one muted line and one action for each outside block that is stopping reminders. It SHALL show nothing under the switch when that switch is off.

#### Scenario: Medication switch off
- **WHEN** the reminder switch is off
- **THEN** the dialog shows no line under it, even if app reminders are off or iOS has denied notifications

#### Scenario: Both gates
- **WHEN** the reminder switch is on, app reminders are off, and iOS has denied notifications
- **THEN** the dialog shows the app line first, then the iOS line

### Requirement: Reminder switch shows nothing new when on
The medication reminder switch SHALL show nothing new when it is on, app reminders are on, and iOS has not denied notifications. When that switch is on and app reminders are off, the muted line SHALL read "App reminders are off." (German: "Erinnerungen in der App sind aus.") and the action SHALL read "Turn on" (German: "Einschalten").

#### Scenario: App reminders off
- **WHEN** the user opens Add or Edit medication with the reminder switch on while app reminders are off
- **THEN** the dialog shows "App reminders are off." (German: "Erinnerungen in der App sind aus.") and "Turn on" (German: "Einschalten") under the reminder switch

#### Scenario: Nothing to explain
- **WHEN** the reminder switch is on, app reminders are on, and iOS has not denied notifications
- **THEN** the dialog shows the reminder switch and no extra line under it

### Requirement: Turn on uses the More reminders path
Turn on SHALL turn app reminders on through the same path as the More Reminders switch, including the permission request, and SHALL leave the dialog open with the typed fields unchanged. If app reminders end up on and iOS has not denied notifications, the app line SHALL be gone. If iOS denies notifications, or had already denied them, the dialog SHALL show the iOS line instead. Cancel SHALL NOT turn app reminders back off.

#### Scenario: Turn on keeps the dialog
- **WHEN** the user chooses Turn on on that line
- **THEN** the dialog stays open, the typed fields are unchanged, app reminders are on, and the app line is gone

#### Scenario: Cancel leaves app reminders on
- **WHEN** the user chooses Cancel after Turn on
- **THEN** app reminders stay on

### Requirement: Denied notifications show the settings line
When that switch is on and iOS has denied notifications, the muted line SHALL read "Notifications are off in iOS." (German: "Mitteilungen sind in iOS aus.") and the action SHALL read "Open Settings" (German: "Einstellungen öffnen"). Open Settings SHALL open the page for this app in iOS Settings and SHALL NOT ask for permission again. When both blocks apply and the switch is on, the dialog SHALL show the app line first and the iOS line second.

#### Scenario: Turn on when iOS has denied notifications
- **WHEN** the user chooses Turn on and iOS has denied notifications
- **THEN** the dialog stays open and shows "Notifications are off in iOS." with "Open Settings"

#### Scenario: iOS denied
- **WHEN** the reminder switch is on, iOS has denied notifications, and the user opens Add or Edit medication
- **THEN** the dialog shows "Notifications are off in iOS." (German: "Mitteilungen sind in iOS aus.") and "Open Settings" (German: "Einstellungen öffnen"), and choosing Open Settings opens the page for this app in iOS Settings without asking for permission again

### Requirement: Medication forms and icons
The system SHALL support medication forms pill, cream, drops, injection, and other, each with an icon that fills the medication avatar circle.

#### Scenario: Form selection
- **WHEN** the user selects a form type for a medication
- **THEN** the avatar icon matches that form and fills the circle

### Requirement: Medication color
The system SHALL allow the user to choose a color from a single-row palette of mid and deep tones (not powder-light swatches) and SHALL apply that color to the medication icon ring, dose bands, and taken-day fills. Each swatch SHALL keep its color. The chosen swatch SHALL have a dark ring. Every other swatch SHALL have a visible blush edge. While the dialog is open, picking a swatch SHALL tint only the circle around the medication icon, not the icon artwork.

#### Scenario: Color choice
- **WHEN** the user selects a palette color and saves the medication
- **THEN** the cycle chart uses that color for the med’s icon ring, dose bands, and taken marks

#### Scenario: Dialog icon ring follows the palette
- **WHEN** the user picks a palette color while the medication dialog is open
- **THEN** the colored circle around the medication icon updates to that color and the icon artwork itself is unchanged

#### Scenario: Unselected swatches keep a blush edge
- **WHEN** the medication dialog shows the color palette
- **THEN** the chosen swatch has a dark ring and every other swatch keeps its fill with a visible blush edge

#### Scenario: Default color by form
- **WHEN** a medication has no custom color stored
- **THEN** a form-based default color is used for display

### Requirement: Effective date when dose or schedule changes
When the user is saving a medication whose default dose or primary schedule actually changed, the system SHALL allow choosing an effective date for that change. That control SHALL sit next to the dose field and SHALL say when this dose starts, not a vague “since” after the schedule. If the user does not choose another date, the effective date SHALL be the save day. The control SHALL remain available whenever a dose or schedule change would be recorded, including a new medication with a dose.

#### Scenario: Default effective date
- **WHEN** the user changes the default dose and saves without picking another date
- **THEN** the stored change is effective on the save day

#### Scenario: Chosen effective date
- **WHEN** the user changes the default dose, picks an earlier date as since-when, and saves
- **THEN** the stored change is effective on that chosen date

#### Scenario: Dose-from sits next to the dose
- **WHEN** the user types a dose on add medication
- **THEN** a dose-from date appears next to the dose field, not after the schedule block

### Requirement: Free-text dose stays free text
The medication dose field SHALL remain free text. The system SHALL parse a recognized amount and unit for display and SHALL NOT rewrite a stored dose label. Under the dose field, the dialog MAY show the recognized dose. The user SHALL NOT be required to enter the dose in a different form.

#### Scenario: Recognized dose appears under the field
- **WHEN** the user types a dose the system can read, such as `1 Hub (0,75 mg)`
- **THEN** a small line under the dose field shows that recognized dose and the stored text stays what the user typed

#### Scenario: Unreadable dose stays as typed
- **WHEN** the user types dose text the system cannot read
- **THEN** the dialog does not invent an amount and the stored text stays what the user typed

### Requirement: Dose text is parsed for amount and unit
The system SHALL recognize pump/Hub, spray/Sprühstoß, tablet/Tablette, capsule/Kapsel, patch/Pflaster, drop/Tropfen, sachet/Beutel, ring/Ring, mg, µg/mcg, g, IU/I.E., and ml. It SHALL accept comma and period decimals and common words such as ein, eine, one, halb, and half. A strength MAY sit beside the amount as `1 Hub 0,75 mg`, `1 Hub (0,75 mg)`, or `1 Hub – 0,75 mg`. Those forms SHALL be the same dose.

#### Scenario: Strength beside the amount is the same dose
- **WHEN** one log reads `1 Hub` and another reads `1 Hub (0,75 mg)`
- **THEN** both name the same amount and unit, and the second also names the strength

### Requirement: Compact units and Hübe are recognized
The system SHALL recognize a unit written immediately after a digit, such as `1mg`, `0,75mg`, and `1Hub`. It SHALL recognize the German plural Hübe as Hub.

#### Scenario: A unit after a digit is readable
- **WHEN** a stored dose is `1mg`, `0,75mg`, or `1Hub`
- **THEN** the system reads that amount and unit

#### Scenario: Hübe is Hub
- **WHEN** a stored dose is `2 Hübe`
- **THEN** the system reads two Hub

### Requirement: Adding a strength is a clarification
Adding a strength to the same amount and unit SHALL NOT be a dose change. That strength SHALL apply for display to earlier days of that same dose of that medication. Stored dose text SHALL stay unchanged.

#### Scenario: Clarifying Hub with mg is not a dose change
- **WHEN** the stored dose `1,5 Hub` is saved as `1,5 Hub (1,5 mg)`
- **THEN** no dose-change marker is recorded and earlier days logged as `1,5 Hub` display that strength

### Requirement: A clarified strength scales a different amount
If earlier days of the same medication use the same count unit with a different amount, the system SHALL scale that clarified strength.

#### Scenario: Two pumps use twice the clarified strength
- **WHEN** `1 Hub` is later clarified as `1 Hub (0,75 mg)` and an earlier day of that medication is logged as `2 Hub`
- **THEN** that earlier day displays twice the clarified milligram strength

### Requirement: Conflicting strengths are not backfilled
If the same amount has conflicting recorded strengths, the system SHALL NOT backfill across that conflict.

#### Scenario: Two recorded strengths for one amount stay distinct
- **WHEN** the same amount of one medication is recorded once as `1 Hub (0,75 mg)` and once as `1 Hub (1,5 mg)`
- **THEN** earlier days of that amount do not take either strength from the other record

### Requirement: Amount and strength changes are dose changes
A change in amount SHALL be a dose change. A change in the recorded strength of the same amount SHALL be a dose change.

#### Scenario: A different amount is a dose change
- **WHEN** the stored dose `1 Hub` is saved as `2 Hub`
- **THEN** a dose-change marker is recorded

#### Scenario: A different strength of the same amount is a dose change
- **WHEN** the stored dose `1 Hub (0,75 mg)` is saved as `1 Hub (1,5 mg)`
- **THEN** a dose-change marker is recorded

### Requirement: A unit switch is not a silent conversion
If `1 Hub` becomes `0,75 mg` and Hub is removed, that SHALL be a unit switch. The system SHALL NOT silently convert between pumps, tablets, patches, and mg. mg, µg, and g MAY be compared with each other.

#### Scenario: A unit switch is not a silent conversion
- **WHEN** the dose changes from `1 Hub` to `0,75 mg` and Hub is removed
- **THEN** the system treats that as a unit switch and does not convert pumps into mg

#### Scenario: Mass units compare with each other
- **WHEN** one dose is `0,75 mg` and another is `750 µg`
- **THEN** the system treats those mass amounts as comparable

### Requirement: Unreadable dose text stays a mark
Unreadable text SHALL stay a logged-dose mark, not a guessed number. Existing stored dose-change markers SHALL be re-evaluated with this rule for display.

#### Scenario: Unreadable text is not a guessed number
- **WHEN** a stored dose label cannot be read as an amount and unit
- **THEN** display keeps a logged-dose mark and does not invent a number

#### Scenario: Stored clarification markers are re-evaluated
- **WHEN** a stored dose-change marker records `1,5 Hub` becoming `1,5 Hub (1,5 mg)`
- **THEN** display does not treat that marker as a dose change
