# ios-app Specification

## Purpose

Deliver PeriMedi as a native iOS application with Cycle, Month, and More tracking, runnable on the iOS Simulator without a custom backend.

## Requirements

### Requirement: iOS application is the product
The system SHALL present PeriMedi as a native iOS application that the user launches from the home screen (or Simulator) and SHALL NOT require a web browser or hosted origin to use core tracking features.

#### Scenario: Launch on Simulator
- **WHEN** a developer runs the iOS app on the iOS Simulator
- **THEN** the Cycle screen appears with the bottom navigation band and the app is usable without opening a browser

### Requirement: Same primary destinations
The system SHALL present Cycle, Month, and More as the only primary destinations, with Cycle as the default screen after launch.

#### Scenario: First launch destinations
- **WHEN** the user opens the iOS app
- **THEN** Cycle is shown and Month and More are available from the bottom navigation

#### Scenario: Switch among destinations
- **WHEN** the user activates Month or More
- **THEN** that primary screen is shown without requiring a modal as the only way to reach it

### Requirement: Bottom tab uses the full box
Each bottom-navigation destination SHALL be activatable by tapping anywhere in its tab box, not only the icon or the label text.

#### Scenario: More tab box
- **WHEN** the user taps the empty area of the More tab
- **THEN** More opens

### Requirement: Feature parity for tracking
The system SHALL allow the user to add and edit medications and schedules, log doses as taken or not taken, log periods and cycle settings, add symptoms and notes, and load sample data, using sheets rather than extra full-screen pages for those edits.

#### Scenario: Add medication on iOS
- **WHEN** the user saves a new medication with a valid name, default dose, and at least one take time
- **THEN** the medication and its primary schedule are persisted and appear on Cycle and Month

#### Scenario: Toggle a planned dose
- **WHEN** the user marks a planned dose taken and later marks it not taken
- **THEN** the stored status matches the last choice and both Cycle and Month reflect it

#### Scenario: Log a period and a symptom
- **WHEN** the user logs a period span and structured symptom scores on a date
- **THEN** those marks appear on Cycle and Month for that date

### Requirement: Shared selected date
The system SHALL keep a shared selected calendar date across Cycle and Month so a day chosen on one screen remains selected when the user switches tabs.

#### Scenario: Month pick then Cycle
- **WHEN** the user selects a date on Month and then opens Cycle
- **THEN** the cycle chart and day-context area reflect that selected date

### Requirement: iPhone layout and safe areas
The system SHALL keep Cycle, Month, More, and sheets usable on an iPhone-class Simulator viewport, including the home-indicator and status-bar safe areas, without requiring the user to pan the whole screen horizontally to reach primary controls. The brand header SHALL extend into the status-bar region and the bottom navigation SHALL extend into the home-indicator region so those bands are app chrome, not empty margins.

#### Scenario: iPhone SE-class Simulator
- **WHEN** the user uses the app on a narrow iPhone Simulator
- **THEN** bottom navigation, header actions, and sheet close controls remain reachable and are not permanently covered by system insets

#### Scenario: Notch and home indicator chrome
- **WHEN** the user opens Cycle on a device with a status-bar island and a home indicator
- **THEN** the header’s background fills the status-bar band without covering the island or status icons, the wordmark and header art sit below the island, and Cycle / Month / Trends / More sit on the bottom edge just above the home indicator

#### Scenario: Keyboard over a dialog
- **WHEN** the user types in a dialog field on an iPhone
- **THEN** the dialog panel sits above the software keyboard so the field and close control remain usable

### Requirement: Controls clear the status bar and home indicator
Tappable controls SHALL stay clear of the status-bar island and the home indicator.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** Tappable controls SHALL stay clear of the status-bar island and the home indicator.

### Requirement: English and German chrome
The system SHALL provide English and German product chrome on iOS and SHALL keep user-entered text untranslated.

#### Scenario: German chrome on iOS
- **WHEN** the active language is German
- **THEN** primary actions, navigation labels, and sheet titles are in German and user-entered medication names stay as typed

#### Scenario: Home Screen widget chrome
- **WHEN** the active language is German and the Home Screen widget of today's untaken medications is shown
- **THEN** the PeriMedi title, today's empty copy, "Heute alles genommen" when today's doses are finished, the helper "Heute noch einnehmen" while a medication is still to take, and Nehmen are in German, and the medication name and dose stay as typed

### Requirement: Visual family
The system SHALL present Cycle, Month, Trends, and More with a blush/peach background, the brand header photograph with the PeriMedi wordmark, rounded card surfaces, and a pill-style bottom navigation. The system SHALL NOT use stock system-gray chrome as the primary look. The header artwork SHALL include the portrait and the drop/pill atmosphere as part of the banner.

#### Scenario: Cycle chrome
- **WHEN** the user opens Cycle
- **THEN** the PeriMedi wordmark in the brand header, blush/peach surfaces, rounded cards, and pill-style Cycle / Month / Trends / More navigation are visible

#### Scenario: Header uses the brand photograph
- **WHEN** the user views the brand header
- **THEN** the banner shows the peach portrait artwork with the PeriMedi wordmark and tagline readable, the portrait is fully visible from hair through chin, the lower edge of the photograph fades into the page background, and there is no second title overlay or toolbar of small icons

### Requirement: Cycle layout
The Cycle screen SHALL use these regions in this order: wordmark; selected-day pager (previous, day/date, next) with Today and compact medication, period, and symptom actions; a cycle-day strip with period drops and symptom marks; sticky medication labels beside horizontally scrolling multi-day dose bands; and a highlight on the selected day’s column.

#### Scenario: Cycle regions with sample data
- **WHEN** the user views Cycle with medications and a logged cycle
- **THEN** the day pager, action controls, cycle-day strip, sticky med labels, and multi-day dose bands are all present and the selected day is highlighted as a column

### Requirement: Month layout
The Month screen SHALL use these regions: month title with previous / Today / next; a legend for cycle start, cycle end, cycle day, period, predicted period, symptom, taken, and not taken; a seven-column calendar with cycle-day badges, period-day tint, period drops, symptom marks, and taken marks; and a clear outline on the selected day.

#### Scenario: Month regions with sample data
- **WHEN** the user views Month with sample or imported data
- **THEN** the pager, legend, seven-column grid, cycle-day badges, and period/symptom/taken marks are visible and the selected day is outlined

### Requirement: More layout
The More screen SHALL present a Language block (English and German as selectable pills), a Reminders block with a master switch for dose reminders and a sound picker, a Doctor visit block with one action that opens a cycle picker then an in-app visit PDF preview, a Backup block with sample, export, import, and clear, and a Privacy Policy control that opens the published privacy policy in the system browser.

#### Scenario: More sections
- **WHEN** the user opens More at the default text size
- **THEN** language pills appear first, then the reminders switch beside its title and subtitle, then the visit PDF action under its title and subtitle, then backup rows with each action under its title and subtitle, then a Privacy Policy control

#### Scenario: Reminders switch at the largest text size
- **WHEN** the active language is German and the user reads More at the largest text size
- **THEN** the reminders title Erinnerungen stays on one line and the master switch sits on a line below the reminders subtitle

#### Scenario: German More rows at default size
- **WHEN** the active language is German and the user reads More at the default text size
- **THEN** the visit, sample, export, import, clear, and reminders titles and subtitles do not split a word with an inserted hyphen

#### Scenario: Largest text size
- **WHEN** the user reads those titles and subtitles at the largest text size
- **THEN** each word stays whole unless that word is wider than the text, and a split word has no added hyphen

### Requirement: Visit row on More
The visit, sample, export, import, and clear rows SHALL show the title and subtitle across the full row, with the action on the next line. The reminders title and subtitle SHALL stay beside the master switch when that title fits on one line beside the switch. When the title does not fit, the switch SHALL move to the next line under the subtitle so the title uses the full row width. Those titles and subtitles SHALL wrap on word boundaries in one layout at every text size.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** The visit, sample, export, import, and clear rows SHALL show the title and subtitle across the full row, with the action on the next line. The reminders title and subtitle SHALL stay beside the master switch when that title fits on one line beside the switch. When the title does not fit, the switch SHALL move to the next line under the subtitle so the title uses the full row width. Those titles and subtitles SHALL wrap on word boundaries in one layout at every text size.

### Requirement: Words do not split across a hyphen
The system SHALL NOT insert a hyphen to split a word. A word SHALL move to the next line when it does not fit. A word SHALL split only when it is wider than that text, and the split SHALL NOT add a hyphen.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** The system SHALL NOT insert a hyphen to split a word. A word SHALL move to the next line when it does not fit. A word SHALL split only when it is wider than that text, and the split SHALL NOT add a hyphen.

### Requirement: Dialog layout
The medication, period-settings, and symptom editors SHALL use an inset rounded panel over the current screen (not a full-bleed gray system form as the primary look), a header with a fully visible title (not truncated) and a dedicated close control, and grouped fields. The add-medication dialog title SHALL read New medication in English and Neues Medikament in German. Its create action SHALL read Save in English and Speichern in German.

#### Scenario: Add medication dialog
- **WHEN** the user opens add medication
- **THEN** the panel shows a close control, a fully visible title (English “New medication”, German “Neues Medikament”), name, form, dose, a Color-labeled single-row palette, start/end dates, compact take times, the reminder switch, then a Type dropdown sized to its selected label, Cancel on the left and a create action that reads Save (German: Speichern) on the right, and it does not show a second medication heading under the title

#### Scenario: Dose-from date next to dose
- **WHEN** the user types a dose on add medication
- **THEN** a dose-from date sits next to the dose field so it is clear when that dose starts

#### Scenario: Shared dates stay above the schedule dropdown
- **WHEN** the user switches among every day, specific days, and cyclic
- **THEN** start/end and take times remain above the dropdown, and only weekday chips or apply/pause day counts appear below it

#### Scenario: Cyclic shows custom day counts
- **WHEN** the user chooses cyclic
- **THEN** apply-days and pause-days controls are shown, pause days start at 1 (not 0), and no cyclic preset list is shown

#### Scenario: Closed menus show ink
- **WHEN** the user views a closed day-count or flow menu in the medication or period dialog
- **THEN** the value shows ink, not system blue

#### Scenario: A chosen weekday stays named and selected
- **WHEN** the user chooses specific days and a weekday chip is on
- **THEN** that chip is reported as selected and its label stays the weekday name

#### Scenario: Extra take times wrap
- **WHEN** the user adds more take times than fit beside Take at on a narrow phone
- **THEN** additional time chips and the add control move to the next row and each time stays on one line

#### Scenario: Date fields open a date chooser
- **WHEN** the user activates a start or end date field in a medication or period editor
- **THEN** a calendar date chooser is shown instead of a text keyboard, with Done in the active language, and Clear when that date may be empty

#### Scenario: Time fields open a time chooser
- **WHEN** the user activates a take-time field in the medication editor
- **THEN** a time chooser is shown instead of a text keyboard, with Done in the active language

#### Scenario: Period and symptom dialogs
- **WHEN** the user opens period settings or the symptom editor
- **THEN** each is an inset closable panel (period: settings, an Add control, then history whose underlined range opens one card for a new or existing period; symptoms: the eleven 1–4 rows in Body / Mood / Intimacy groups with words that fit each name, then a Custom group (Eigene in German) whose underlined names and a control labeled New symptom (German: Neues Symptom) open one name card, no daily note, and Done, which dismisses it, as does the header close control)

#### Scenario: Dialog actions are capsule buttons
- **WHEN** the user sees add, save, or cancel in a medication, period, or symptom dialog
- **THEN** those actions are capsule buttons whose type size matches field labels, and save is the filled blush action

#### Scenario: Period history opens one card
- **WHEN** the user views period history and activates a date range or Add
- **THEN** one card opens on top of the settings, titled Edit period or New period (German: Periode bearbeiten or Neue Periode), with Cancel on the left and Save on the right, and a closed period uses the same date-range format as a cycle in the doctor’s visit dialog

#### Scenario: Dialog backdrop
- **WHEN** a medication, period, or symptom dialog is open
- **THEN** the screen behind the panel is dimmed by a light veil so the Cycle screen remains faintly recognizable, the panel is only as tall as its content (up to a maximum), and there is no solid gray rounded sheet behind it

### Requirement: Edit medication title and dose-from date
The edit title SHALL stay Edit medication (German: Medikament bearbeiten) and its save action SHALL read Save (German: Speichern), the same label as the create action. The medication dialog SHALL NOT repeat a second medication heading under the title. The medication color palette SHALL be a single row of swatches with no horizontal scrolling.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** The edit title SHALL stay Edit medication (German: Medikament bearbeiten) and its save action SHALL read Save (German: Speichern), the same label as the create action. The medication dialog SHALL NOT repeat a second medication heading under the title. The medication color palette SHALL be a single row of swatches with no horizontal scrolling.

### Requirement: Take times wrap
Take times SHALL sit on a compact row with the Take at label and SHALL wrap onto additional rows when they no longer fit, without shrinking a time chip so its digits stack. Field order under the schedule heading SHALL be start and end dates, then take times, then the reminder switch, then a labeled Type dropdown (every day, specific days, cyclic) that is only as wide as its selected label. Explanations of outside reminder blocks SHALL sit directly under that switch, not in the footer.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** Take times SHALL sit on a compact row with the Take at label and SHALL wrap onto additional rows when they no longer fit, without shrinking a time chip so its digits stack. Field order under the schedule heading SHALL be start and end dates, then take times, then the reminder switch, then a labeled Type dropdown (every day, specific days, cyclic) that is only as wide as its selected label. Explanations of outside reminder blocks SHALL sit directly under that switch, not in the footer.

### Requirement: App-reminders action in the dialog
The app-reminders action SHALL turn app reminders on and SHALL leave the dialog open. Cancel SHALL NOT turn app reminders back off. Mode-specific extras SHALL appear only after that dropdown: weekday chips for specific days, and apply/pause day counts for cyclic (no cyclic preset list). A closed menu in the medication or period dialog SHALL show ink, not system blue. A chosen weekday chip SHALL be reported as selected, and its label SHALL stay the weekday name.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** The app-reminders action SHALL turn app reminders on and SHALL leave the dialog open. Cancel SHALL NOT turn app reminders back off. Mode-specific extras SHALL appear only after that dropdown: weekday chips for specific days, and apply/pause day counts for cyclic (no cyclic preset list). A closed menu in the medication or period dialog SHALL show ink, not system blue. A chosen weekday chip SHALL be reported as selected, and its label SHALL stay the weekday name.

### Requirement: Dialog Cancel and Save
The medication dialog SHALL pin Cancel on the left and Save on the right in a footer that stays in place while the fields scroll. Cancel SHALL dismiss without saving. When editing, Delete SHALL sit between Cancel and Save and SHALL open the delete confirmation.

#### Scenario: Stated behavior
- **WHEN** the case this requirement names occurs
- **THEN** The medication dialog SHALL pin Cancel on the left and Save on the right in a footer that stays in place while the fields scroll. Cancel SHALL dismiss without saving. When editing, Delete SHALL sit between Cancel and Save and SHALL open the delete confirmation.

### Requirement: Empty-to-tracking journey
The iOS app SHALL support a first-use empty-to-tracking journey: start empty, log a recent period, add mixed medications, mark a dose taken, look back through the week and return to today, add a symptom, and confirm Month agrees. Instrumented UI-element verification from a cleared store SHALL be the proof that a user can perform those steps.

#### Scenario: Empty start
- **WHEN** the user opens Cycle with no medications and no periods
- **THEN** the empty medications card and the intro card are shown and no dose tracks appear

#### Scenario: Add a period
- **WHEN** the user logs a period from Cycle
- **THEN** that span is marked as period on Cycle and Month

#### Scenario: Add mixed medications
- **WHEN** the user adds at least two medications with different forms and different schedule styles (for example every day versus cyclic or a dated range)
- **THEN** each appears as its own lane and dose track on Cycle

#### Scenario: Edit and delete a medication
- **WHEN** the user edits one medication’s name or dose and deletes another
- **THEN** Cycle and Month show the edited fields and no longer show the deleted medication

#### Scenario: Pager previous and next
- **WHEN** the user activates previous day and then next day on Cycle
- **THEN** the selected day, pager label, and highlighted column move backward and then forward

#### Scenario: Mark taken
- **WHEN** the user marks a planned dose taken on the selected day
- **THEN** the lane status shows taken and remains taken after leaving Cycle and returning

#### Scenario: Instrumented journey from empty
- **WHEN** an instrumented suite starts from a cleared store and drives the journey through the real controls
- **THEN** each step’s outcome is present as UI elements and values, including Month after the last Cycle step
