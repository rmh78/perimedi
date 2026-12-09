# Symptom sheet

Structured scores (1–4). Untouched catalog ids stay missing (not stored as 0). Presented over Cycle. No note field in the sheet.

## Sub-features

- Per-symptom score buttons (tap again clears; persist on each tap)
- Close and Done dismiss the log. Neither reverts a score. Each score tap already saved. There is no Cancel and no Save for the day’s scores.
- Create pill `symptom.custom.create` reads New symptom (German: Neues Symptom) and opens one dialog titled New symptom. The name field in that dialog is `symptom.custom.add`. The commit button on that id reads Save. Custom and catalog names share one 108pt column. A long custom name wraps in that column at full size. Their 1–4 numbers share one column
- Underlined custom name `symptom.custom.name.{id}` opens the same dialog titled Edit symptom. Save is `symptom.custom.save.{id}`. Delete is `symptom.custom.delete.{id}`
- `symptom.body` / `symptom.save` exist on the `A11yID` enum only — **not attached**

## How to get to it (user POV)

Cycle → + Symptom (`cycle.action.symptom`).

## Driving it with A11yID / AppRobot

| Control | ID | Proof |
|---|---|---|
| Sheet | `sheet.symptom` | Present after `cycle.action.symptom`. |
| Close | `sheet.close` | First-use path: tap scores, then close. Sheet gone. |
| Score | `symptom.score.{id}.{1-4}` | `testUserFlow` taps `symptom.score.hot_flash.3` and waits for `cycle.chip.score.hot_flash`. Custom rows use the same id shape. |
| Add | `symptom.custom.create` | Secondary pill below the custom names. Its label is New symptom (German: Neues Symptom). The test asserts that label, taps it, types Brain fog into `symptom.custom.add`, and taps Save on the same `symptom.custom.create` id. The dialog title is New symptom. The field stays above the keyboard. `symptom.score.vaginal_dryness.1` and the custom row’s `.1` share `minX`, and so do the `.4` buttons. Catalog `sheet-symptom-wrap-en` shows a 40-character custom name wrapping in the 108pt column. |
| Custom name field | `symptom.custom.add` | In the dialog on top of the sheet, for a new name and for a rename. There is no separate visible Name label. The field uses the same white rounded field as medication and period. The empty placeholder stays New symptom (German: Neues Symptom). |
| Custom name | `symptom.custom.name.{id}` | Underlined name on the row. The test taps it to open the same dialog, then types Fog. |
| Rename save | `symptom.custom.save.{id}` | Primary pill in that dialog. The dialog title is Edit symptom. The chip then contains Fog. |
| Delete | `symptom.custom.delete.{id}` | Delete sits on the edit card's button row, between Cancel and Save. That row matches the period card (equal-width pills). The labels share one type size. If one must shrink, they all shrink together. The row grows with the text size. A label never drops below half size. When one would, every label on the row wraps to two lines at that shared half size. The break is a space between words, or a hyphen at a real hyphenation point. VoiceOver reads the whole word. The add card is Cancel and Save only, with no Delete. German Abbrechen, Löschen, and Speichern use that same size. The delete question uses the same row, Cancel on the left and Delete on the right (`confirm.delete`). The user flow does not open a custom symptom and does not tap `symptom.custom.delete.{id}`. Catalog types a long name and does not delete. |
| Body / note | `symptom.body` | On the `A11yID` enum only; the sheet has no note field (`persist` always passes `note: nil`). Do not drive it. |
| Save | `symptom.save` | On the `A11yID` enum only. First-use uses `sheet.close`. Do not drive it. |

After logging, Cycle shows `cycle.chip.score.{id}` via `A11yID.chipScore(_:)`. Hot flash 3 in en: value contains `strong`.

Saving a name that matches a custom symptom, ignoring letter case, stays on Save and shows `You already have {{name}}.` (German: `Du hast {{name}} schon.`). `{{name}}` is the stored name, so `brain fog` against stored Brain fog reads `You already have Brain fog.` At eight custom symptoms the New symptom control is absent. `symptom.custom.cap` reads `Delete one of your own symptoms to add another. Renaming does not free a slot.` (German: `Lösche eines deiner eigenen Symptome, um ein weiteres hinzuzufügen. Umbenennen macht keinen Platz frei.`). `testCustomSymptomCopy` seeds one symptom, saves `brain fog`, and keeps `symptom-duplicate-en` and `symptom-duplicate-de`. It then seeds eight symptoms and keeps `symptom-cap-en` and `symptom-cap-de`. A pull request runs it. Those four pictures go to the `ui-screenshots` artifact and are not committed.

`testUserFlow` taps one score and closes. It does not open the card. That test is the pull request smoke run. The full suite opens the name card in `testImmediateActionsKeepWhatTheyShow` and `testNestedDimKeepsParent` and does not assert a Name label, because that label is not on the card. `testWriteDialogFooters` opens the card only when `DIALOG_SHOTS=1`. Catalog types a long name on `symptom.custom.add` and does not assert a Name label.

## Gotchas

- The name card is its own layer on the log. A tap on the dim, including the page above the sheet, drops the card and leaves the log. It does not save. Cancel on the editor does the same. On the delete question, Cancel returns to the editor and focuses the name. A dim tap on that question drops the card and does not delete. `testNestedDimKeepsParent` types Fog, opens that question, taps Cancel, then taps the page above the sheet. The name is still on the log and the sheet is still open. A tap on the dim above that tall sheet closes the log. `testImmediateActionsKeepWhatTheyShow` checks that the name field stays above the keyboard.
- Catalog ids are snake_case (`hot_flash`), not the display name.
- Combined custom rows with the same name, ignoring case, become one symptom. The earlier order wins, then the lower id. Scores from the removed id stay on the kept id. A shared day keeps the later log, then the higher severity, then the higher count, then the note that sorts later, then the lower original id. The sheet layout does not change. A custom score whose id is absent from that list does not mark the day. `CustomSymptomSyncTests` builds Cycle and Month with that score and asserts the day is unmarked. A score that arrives after a duplicate this device combined was removed stays on the kept symptom while it remains, so Cycle and Month mark the day and the export includes it. This device stores that pair under `perimedi.rememberedScoreRewrites`. A device that never combined the pair leaves the score hidden. When the kept symptom is also gone, the day stays unmarked and the score is omitted. `SymptomDirectoryTests.testPairWhoseWinnerIsAbsentStaysOutOfScores` covers that case. `CustomSymptomSyncTests.testLateScoreForDeletedDuplicateLandsOnKeptSymptom` checks the kept id, both marks, and the export for a duplicate this device combined.
- `CustomSymptomSyncTests.testApplyKeepsBothDaysWhenScoresShareEmptyRecordId` keeps both days when two scores share an empty record id. `testReplaceAllPersistsRememberedRewriteForDuplicateNames` stores the pair after an import folds two names, and a later score for the removed id stays on the kept symptom.
- Severity 1–4. Do not write 0 for "untouched".
- Keep the `cycle.chip.score.` literal in this map so `check-features.py` still sees `A11yID.chipScore`.
