# More

Settings: language, reminders, doctor-visit PDF, backup, privacy policy link.

## Sub-features

- Language (en / de) — `more.lang.en` / `more.lang.de`
- Master reminders toggle
- Reminder sound picker + preview (`more.reminderSoundPreview`). Choosing a sound in the menu, including Default, plays it once and mixes with audio that is already playing. Stopping a preview before the next one releases that session. The speaker plays the selected sound again the same way. Its accessible name is Play sound (German: Ton abspielen). The menu stays usable while the Reminders switch is off.
- Extra reminders Off / 2× / 3× (`more.reminderFollowUps`). Three pills. Default Off. Title is Remind me again (German: Nochmal erinnern). Off shows no helper. 2× or 3×: that many more reminders, 10 minutes apart, and they stop if the user taps Taken or Snooze 10 min (German names Genommen and 10 Min. später). The German helper fits on at most two lines at normal text size. The number and the unit stay on one line. The row stays visible. While the master switch is off, the row is dimmed and disabled.
- Doctor visit PDF — View PDF opens a cycle picker, then an in-app preview (see [doctor-visit.md](doctor-visit.md))
- Backup: sample, export, import, clear (see [backup.md](backup.md))
- Denied-notifications settings row (`more.remindersSettings`)
- Privacy Policy link (`more.privacyPolicy`) → https://rmh78.github.io/perimedi/app-store/privacy

## How to get to it (user POV)

Bottom bar → More.

## Driving it with A11yID / AppRobot

| Control | ID | Proof |
|---|---|---|
| More tab | `tab.more` | Exists on launch. |
| English language pill | `more.lang.en` | The user flow does not wait for it. Catalog taps it after the German More picture. |
| German language pill | `more.lang.de` | The user flow does not tap it. Catalog writes `more-sample-de.png`. |
| Reminders master switch | `more.reminders` | Toggle. On by default (`DoseReminderCenter.masterKey`). Catalog waits for it before the More picture. The user flow does not wait for it. |
| Reminder sound menu | `more.reminderSound` | Picker. Selecting a sound plays it once. The user flow does not wait for it. It stays enabled when the master switch is off. `testReminderCard` opens the menu and does not tap a sound. |
| Reminder sound preview | `more.reminderSoundPreview` | Speaker button. Accessible name Play sound (German: Ton abspielen). Plays the selected sound again. The user flow does not tap it. |
| Extra reminders | `more.reminderFollowUps` | Pill row (Off, 2×, 3×) on a container. Stays on screen when the master switch is off, dimmed and disabled so it does not accept a change. The user flow does not tap these pills. |
| Open Settings (denied) | `more.remindersSettings` | Only visible when `notifyDenied`. Do not tap it. It opens iOS Settings. |
| Privacy Policy | `more.privacyPolicy` | Opens the published privacy page in Safari. The user flow does not wait for it. |
| Share visit PDF | `more.sharePdf` | See [doctor-visit.md](doctor-visit.md). |
| Backup rows | `more.sample` / `more.export` / `more.import` / `more.clear` | See [backup.md](backup.md). |

`testUserFlow` opens More after Trends, scrolls to `more.sharePdf`, continues to the preview, waits for `visit.pdf.share`, taps `visit.pdf.back`, sees `visit.range`, then closes so `visit.range` is gone. It does not switch language, wait for `more.lang.en`, tap reminder controls, tap Share, or wait for `more.sample`. German nav strings stay `check-l10n-layout.py`. Catalog waits for `more.reminders` before the More picture and for `more.sample` after its preview closes.

`testReminderCard` launches English, then German. Each launch opens More, scrolls to Reminders, and keeps three screenshots: the card with Off and no helper, the card with 2×, and the open sound menu. Names are `reminders-off-en`, `reminders-2x-en`, `reminders-sound-en`, and the same three with `-de`. It does not tap a sound and does not assert playback. A pull request runs it beside `testUserFlow`, `testImportConfirm`, `testCustomSymptomCopy`, `testTrendsCharts`, and `testMoreCopyAndEffectLine`. The `ui` job copies every keepAlways attachment into the `ui-screenshots` artifact under the attachment name. That includes these six, plus import-confirm-en.png, import-confirm-de.png, symptom-duplicate-en.png, symptom-duplicate-de.png, symptom-cap-en.png, symptom-cap-de.png, more-default-en.png, more-default-de.png, cycle-effect-xxl-en.png, cycle-effect-xxl-de.png, trends-charts-en.png, trends-charts-de.png, trends-charts-12-en.png, trends-charts-12-de.png, trends-day-sheet-en.png, and trends-day-sheet-de.png. A missing one of those PNGs fails the export.

`testMoreCopyAndEffectLine` launches English, then German, at the default text size with sample data. Each launch opens More and keeps one picture: `more-default-en` and `more-default-de`. It then launches English and German at XXL with that sample, waits for `cycle.effect`, and keeps `cycle-effect-xxl-en` and `cycle-effect-xxl-de`. The German effect line reads Hitzewallungen as one word. Those four pictures go to the `ui-screenshots` artifact and are not committed.

Language pills call `LocaleController`. Preference is `AppStorage` `perimedi.locale`. Default German if device preferred languages include German. The user flow forces English with `-en` and does not switch. The whole More tab box is tappable, not only the ellipsis or the word More.

Disclaimer copy is a personal companion, not a demo.

If notification permission is denied and the master switch is on, More shows `more.remindersDenied` copy and a settings button (`more.remindersSettings`). Fresh install with the master switch on (default) asks for permission once; UI tests launch `-uiTesting` and do not show the system dialog.

## Gotchas

- Visit, sample, export, import, and clear put the title and subtitle on their own lines and the pill on the next line. The reminders switch stays beside its title and subtitle when that title fits on one line beside the switch. When it does not, the switch moves under the subtitle.
- Those titles and subtitles wrap at spaces through the shared whole-word text (`WholeWordText`, title or subtitle role, or an explicit text style for another screen). They do not add a hyphen. A word splits only when it is wider than that text, and a forced split stays on a grapheme boundary.
- Backup row IDs and journey rules live in [backup.md](backup.md).
- Language control lives here, not in Cycle. User-entered text is never translated.
- Reminder delivery proof is the in-app banner on Cycle (`reminders.md`), not this toggle alone.
- `med.remind.turnOn` stays on the medication sheet and turns `more.reminders` on. Do not tap `med.remind.iosSettings`.
