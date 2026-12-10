# dose-reminders Specification

## Purpose

Remind the user at each planned medication take time using on-device iOS notifications, without a PeriMedi server or Clock-app alarms.

## Requirements

### Requirement: Reminder at pending take times
The system SHALL schedule an on-device reminder for each future pending planned dose whose medication has reminders enabled and whose device master reminders switch is on. The system SHALL NOT schedule reminders for taken or skipped slots, inactive schedules, dates outside the schedule start/end range, or cyclic pause days. The system SHALL NOT send dose reminders through a PeriMedi server.

#### Scenario: Everyday take time
- **WHEN** a medication is scheduled every day at 08:00, reminders are on, and that slot is still pending
- **THEN** a reminder is scheduled for 08:00 on each upcoming applicable day

#### Scenario: Already taken
- **WHEN** the user has marked a planned slot taken
- **THEN** no reminder remains scheduled for that slot

#### Scenario: Taken from the widget clears reminders
- **WHEN** the user marks a medication taken from the Home Screen widget
- **THEN** no reminder remains scheduled for the planned slots that write records as taken, including a snooze for those slots

#### Scenario: Cyclic pause
- **WHEN** a cyclic plan is in a pause day
- **THEN** no reminder is scheduled for that day

#### Scenario: Reminders off for one medication
- **WHEN** the user turns reminders off for a medication and leaves the master switch on
- **THEN** that medication’s slots are not scheduled and other medications still are

#### Scenario: Master switch off
- **WHEN** the user turns the device reminders switch off
- **THEN** pending dose reminders are cleared

### Requirement: More reminders subtitle
The More reminders subtitle SHALL describe one reminder at each dose time. English SHALL read “A reminder at each dose time.” German SHALL read “Eine Erinnerung zu jeder Dosiszeit.”

#### Scenario: German reminders subtitle
- **WHEN** the active language is German and the user reads the reminders block on More
- **THEN** the subtitle is “Eine Erinnerung zu jeder Dosiszeit.”

#### Scenario: English reminders subtitle
- **WHEN** the active language is English and the user reads the reminders block on More
- **THEN** the subtitle is “A reminder at each dose time.”

### Requirement: Taken is visible before notification removal finishes
The system SHALL show a planned dose as taken before removal of that dose’s pending and delivered system notification finishes. That system notification MAY remain visible until the background removal returns. Take SHALL NOT wait for the removal. Putting the dose back SHALL show the dose as not taken without waiting, and SHALL NOT remove a notification that was already delivered. After that removal finishes, no reminder SHALL remain scheduled for that slot.

#### Scenario: Taken while a notification is on screen
- **WHEN** a planned dose’s system notification is on screen and the person marks that dose taken on Cycle
- **THEN** the dose shows as taken without waiting for notification removal to finish, and the notification may remain until that removal returns

#### Scenario: Put-back does not wait
- **WHEN** the person puts that dose back
- **THEN** it shows as not taken without waiting, and a notification that was already delivered is not removed by the put-back

### Requirement: Notification content and actions
The system SHALL present a reminder whose title is a dose prompt, whose subtitle is the medication name, and whose body names the dose label and planned take time and tells the user to choose Taken after taking it. English title SHALL be “Time for your dose”; German title SHALL be “Zeit für deine Dosis”.

#### Scenario: Notification copy
- **WHEN** a reminder fires for a medication named Estreva with dose 0.5 mg at 08:00 and the app language is English
- **THEN** the reminder title is “Time for your dose”, the subtitle is Estreva, and the body is “Take 0.5 mg · planned 08:00. Tap Taken when you’ve taken it.”

### Requirement: Notification body copy
English body SHALL be “Take {dose} · planned {time}. Tap Taken when you’ve taken it.”; German body SHALL be “Nimm {dose} · geplant {time}. Tippe auf Genommen, wenn erledigt.” The in-app reminder banner SHALL use the same title, medication name, and body. The system notification SHALL offer Taken (first) and Snooze actions. The in-app banner SHALL show Close on the left, Snooze in the middle, and Taken on the right.

#### Scenario: English and German body
- **WHEN** a reminder fires
- **THEN** the English body is “Take {dose} · planned {time}. Tap Taken when you’ve taken it.” and the German body is “Nimm {dose} · geplant {time}. Tippe auf Genommen, wenn erledigt.” The in-app banner uses the same title, medication name, and body. The system notification offers Taken first and Snooze. The in-app banner shows Close on the left, Snooze in the middle, and Taken on the right

### Requirement: Banner and notification actions
Close SHALL dismiss the banner without recording the dose, without snoozing, and without turning reminders off. Taken SHALL record that planned slot as taken. Snooze SHALL schedule one follow-up reminder about ten minutes later for the same slot. Activating the reminder (not an action) SHALL open Cycle on that slot’s date.

#### Scenario: Taken from the banner
- **WHEN** a reminder fires and the user chooses Taken
- **THEN** that planned slot is recorded as taken and Cycle shows it as taken

#### Scenario: Snooze
- **WHEN** a reminder fires and the user chooses Snooze
- **THEN** the pending reminder for that slot is cancelled, and one reminder for the same slot is scheduled about ten minutes later

#### Scenario: Open the day
- **WHEN** the user activates the reminder banner
- **THEN** Cycle is shown for that slot’s date

### Requirement: Reminder sound
The system SHALL let the user choose the reminder sound in More from a small list: the system default notification sound, or one of the short tones bundled with the app. The chosen sound SHALL be used for later reminders on this device. The system SHALL allow the user to preview a bundled tone before it is due.

#### Scenario: Choose a bundled tone
- **WHEN** the user selects a bundled reminder sound in More
- **THEN** subsequent dose reminders on this device play that sound

#### Scenario: Preview
- **WHEN** the user previews a reminder sound
- **THEN** that tone plays immediately without logging a dose

### Requirement: Sound plays when chosen
Selecting a sound in the More menu SHALL play that sound once, including the system default, and SHALL NOT log a dose. Each preview, including the system default, SHALL mix with other audio. Stopping a preview before the next sound SHALL release that session. The speaker control SHALL remain and SHALL play the selected sound again. Its accessible name SHALL be “Play sound” in English and “Ton abspielen” in German. The sound menu SHALL stay usable while the master reminders switch is off.

#### Scenario: Preview on selection
- **WHEN** the user selects a reminder sound in the menu, including the system default
- **THEN** that sound plays once immediately, no dose is logged, and audio that was already playing keeps playing

#### Scenario: Stopped preview releases audio
- **WHEN** a preview stops before the next sound starts
- **THEN** that preview releases the audio session before the next sound, and the next sound still mixes with audio that is already playing

#### Scenario: Replay from the speaker
- **WHEN** the user taps the speaker control
- **THEN** the selected sound plays again, and the control’s accessible name is “Play sound” in English and “Ton abspielen” in German

#### Scenario: Sound while reminders are off
- **WHEN** the master reminders switch is off
- **THEN** the sound menu still accepts a choice and plays that preview

### Requirement: Permission
The system SHALL ask for notification permission on first launch when the master reminders switch is on (the default) and permission has not yet been decided, and again when the user turns reminders on (master switch or saving a medication with reminders enabled) if permission is still undecided. The system SHALL NOT repeatedly prompt after the user denies. When permission is denied and the master switch is on, More SHALL explain that reminders need notification access in iOS Settings.

#### Scenario: Fresh install
- **WHEN** the user launches the app for the first time with reminders on and the system has not yet asked
- **THEN** the system permission prompt is shown

#### Scenario: First enable
- **WHEN** the user turns reminders on and the system has not yet asked
- **THEN** the system permission prompt is shown

#### Scenario: Denied
- **WHEN** notification permission is denied and reminders are on
- **THEN** More shows a short explanation pointing to iOS Settings and does not prompt again on launch

### Requirement: Medication dialog notification line
The medication dialog SHALL show its notification line only when iOS has denied notifications. It SHALL NOT show that line when permission is undecided, allowed, provisional, ephemeral, or unrecognized. That line SHALL NOT request permission. When the dialog is open and the app returns to the foreground after notifications are allowed, that line SHALL be gone. Scheduling SHALL stay as already specified. Opening the dialog SHALL NOT turn the app Reminders switch on or off.

#### Scenario: No notification line unless iOS denied
- **WHEN** the user opens the medication dialog and iOS has not denied notifications
- **THEN** the dialog does not show its notification line and does not request permission

#### Scenario: Foreground clears the notification line
- **WHEN** the medication dialog is open and the app returns to the foreground after notifications are allowed
- **THEN** the notification line is gone

#### Scenario: Dialog leaves the app switch alone
- **WHEN** the user opens the medication dialog
- **THEN** opening it does not turn the app Reminders switch on or off, and scheduling stays as already specified

### Requirement: Turn on from the medication switch
Turn on under the medication reminder switch SHALL turn app reminders on through the same path as More, including the permission request when permission is still undecided. Cancel SHALL NOT turn them back off. Instrumented UI tests SHALL NOT present the system permission dialog. They MAY fire the next pending reminder through a test launch flag and mark it Taken on a reminder card without asserting the system banner.

#### Scenario: Turn on uses the More switch path
- **WHEN** the user chooses Turn on under the medication reminder switch
- **THEN** app reminders turn on, the permission request follows the same rule as turning the More switch on, and Cancel does not turn them back off

### Requirement: Opt-in extra reminders
The system SHALL let the user choose Off, 2, or 3 extra reminders for a missed planned dose. The default SHALL be Off. The choice SHALL stay on this device and SHALL NOT be part of the backup. The control SHALL stay visible when the master reminders switch is off. While that switch is off, the control SHALL be dimmed and SHALL NOT accept a change. It SHALL have no effect until that switch is on and notification permission allows scheduling.

#### Scenario: Master switch off
- **WHEN** the master reminders switch is off
- **THEN** the extra-reminder control stays visible, is dimmed, and does not accept a change

#### Scenario: Off
- **WHEN** the user leaves extra reminders Off
- **THEN** the system schedules one planned reminder for a pending slot, and manual Snooze still schedules only one reminder about ten minutes later

#### Scenario: Taken, Snooze, or no longer pending
- **WHEN** the user marks the slot taken from the notification, the in-app banner, Cycle, or the Home Screen widget, chooses Snooze, or the slot is no longer pending
- **THEN** the extra reminders for that slot stop

#### Scenario: Snooze does not continue the chain
- **WHEN** the Snooze reminder fires
- **THEN** the chain does not continue after Snooze fires

#### Scenario: Stops at the chosen count
- **WHEN** the user chooses 2 or 3
- **THEN** the chain does not loop past that count

#### Scenario: Permission denied
- **WHEN** notification permission is denied
- **THEN** denied permission adds no other alert

### Requirement: Extra reminder helper
When extra reminders are Off, Remind me again SHALL show no helper. When the choice is 2 or 3, the helper SHALL say that many more reminders, 10 minutes apart, and that they stop if the user taps Taken or Snooze 10 min. At the normal text size the German helper SHALL fit on at most two lines. The space between 10 and minutes, and between 10 and Minuten, SHALL be a non-breaking space.

#### Scenario: Off shows no helper
- **WHEN** extra reminders are Off
- **THEN** Remind me again shows the pills and no helper sentence

#### Scenario: Two helpers
- **WHEN** the user selects 2 and the language is English
- **THEN** the helper is “2 more reminders, 10 minutes apart. They stop if you tap Taken or Snooze 10 min.” with a non-breaking space between 10 and minutes

#### Scenario: Two helpers in German
- **WHEN** the user selects 2 and the language is German
- **THEN** the helper is “2 weitere Erinnerungen, alle 10 Minuten. Sie enden bei Genommen oder 10 Min. später.” with a non-breaking space between 10 and Minuten, and at the normal text size it fits on at most two lines

#### Scenario: Three helpers
- **WHEN** the user selects 3 and the language is English
- **THEN** the helper is “3 more reminders, 10 minutes apart. They stop if you tap Taken or Snooze 10 min.” with a non-breaking space between 10 and minutes

#### Scenario: Three helpers in German
- **WHEN** the user selects 3 and the language is German
- **THEN** the helper is “3 weitere Erinnerungen, alle 10 Minuten. Sie enden bei Genommen oder 10 Min. später.” with a non-breaking space between 10 and Minuten, and at the normal text size it fits on at most two lines

### Requirement: Extra reminder copy and timing
Each extra reminder SHALL use the same title, medication name, body, Taken action, and Snooze action as the planned reminder. The body SHALL still name the planned take time. Extra reminder k SHALL fire at the planned time plus k times 10 minutes. The system SHALL omit a step whose time is already past and SHALL NOT move later steps earlier. The system SHALL NOT schedule more than the chosen count, and SHALL NOT schedule another extra after that count.

#### Scenario: Two or three extras
- **WHEN** the user chooses 2 or 3
- **THEN** the system schedules that many extra reminders 10 minutes apart, the first 10 minutes after the planned time

### Requirement: Extras stop at the chosen count
At most the four soonest pending slots that are not stopped and still have a future extra reminder SHALL receive every remaining step. Other pending slots SHALL receive only the planned reminder. When 2 or 3 is selected and more planned reminders are pending than fit alongside those extras, the later planned reminders are not scheduled. Off SHALL schedule the same planned reminders as before this choice existed, one per pending slot.

#### Scenario: Four soonest slots get the extras
- **WHEN** more planned reminders are pending than fit alongside 2 or 3 extra reminders
- **THEN** at most the four soonest pending slots that are not stopped and still have a future extra reminder receive every remaining step, other pending slots receive only the planned reminder, and the later planned reminders are not scheduled. Off schedules the same planned reminders as before this choice existed, one per pending slot
