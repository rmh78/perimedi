# Backup, sample, clear

JSON backup (`ExportPayload` version 1), load sample, import, clear. Lives on More. Optional visual capture still uses `JourneyScript` / `ios/scripts/shot-journey.sh` (seeded snapshots) — that is **not** interaction proof.

## Sub-features

- Load sample (`SampleData.payload()` via More → Backup)
- Export `perimedi-backup.json`
- Import
- Clear all local data (confirm)

## How to get to it (user POV)

Bottom bar → More → Backup section.

## Driving it with A11yID / AppRobot

| Control | ID | Proof |
|---|---|---|
| Load sample | `more.sample` | Catalog scrolls to it after the visit preview and waits. It does not tap. The user flow does not wait for it. Sample confirm is not destructive (`confirm.action`, not `confirm.delete`). Do not tap `confirm.action`. |
| Export | `more.export` | The user flow does not wait for it. Do not tap. The system share sheet has no PeriMedi IDs. |
| Import | `more.import` | The user flow does not wait for it. `testImportConfirm` taps it. A valid file shows the sample confirm card (`confirm.action`; Cancel is `confirm.cancel`). Cancel leaves current entries. Confirm replaces them. The system document sheet has no PeriMedi IDs, so that test passes the backup in `PERIMEDI_UI_IMPORT` under `-uiTesting`. |
| Clear all | `more.clear` | The user flow does not wait for it. Do not tap. Confirm is destructive (`confirm.delete`). |

Catalog waits for `more.sample` after its visit preview closes. It does not confirm sample load or clear. The user flow does not open Backup.

Journey tests never pass `-loadSample`. Sample load is a user action on More, not a launch flag. `ScreenCatalogTests` may pass `-loadSample` to write populated pictures.

## Gotchas

- Clear and sample-load confirm. Destructive / wipes store. Tests cancel, never confirm, except `testImportConfirm`. That test launches once onto More with one existing medication from `PERIMEDI_UI_SEED` (Debug and `-uiTesting` only), cancels in English and in German, and checks that medication is still there and the backup medication is not. Then it confirms. It does not load sample data. The class name `SampleImportConfirmTests` only keeps it after `testUserFlow`. That order is a hypothesis for the widget Take flake, tracked in #203, not a proven fix.
- Import asks with the same cream card as sample data (primary confirm, not the red clear button) before anything is written. Cancel leaves every current entry. Confirm replaces them and shows `more.importDone`.
- Import and export go through the system document and share sheets (no PeriMedi IDs). `testImportConfirm` supplies the file with `PERIMEDI_UI_IMPORT` and the existing medication with `PERIMEDI_UI_SEED`, only in a Debug launch that includes `-uiTesting`. A normal Import tap still opens the document sheet.
- Invalid backup: existing data is left unchanged, the confirm card does not appear, and More shows `more.importFailed`. A failed local save/import write shows `persist.saveFailed` and does not publish a snapshot that disagrees with disk.
- `testImportConfirm` keeps `import-confirm-en` and `import-confirm-de` for the `ui-screenshots` artifact. It does not commit those PNGs.
- Domain codec: `ios/Sources/PeriMediDomain` (`ExportPayload` v1). Persistence is the only writer of logs. iCloud device-switch is `Store.refresh()` on remote import and foreground; JSON export is the fallback when iCloud is off.
- Custom symptoms travel in the same version-1 file under `customSymptoms` (id, name, sort). A file with no such key imports with none. A custom score whose id is missing from that list is dropped on import and omitted from export. Catalog scores stay. Two rows with the same name, ignoring case, export as one symptom, and the removed id's scores stay on the kept id. A late score for a duplicate this device combined is in the export on the kept symptom while that symptom remains, and is omitted when the kept symptom is also gone. This device stores that pair under `perimedi.rememberedScoreRewrites`. A device that never combined the pair leaves the score out of the export. `CustomSymptomSyncTests.testLateScoreForDeletedDuplicateLandsOnKeptSymptom` checks the export for a duplicate this device combined. `SymptomDirectoryTests.testRoundTripKeepsCustomsAndDropsOrphanScores` encodes a payload, decodes it, and checks both. `SymptomDirectoryTests.testSyncedFoldAndExportMatchesImport` checks the folded name, the merged day, and the export round trip. `CustomSymptomSyncTests.testExportPayloadFoldsNamesAndOmitsOrphan` calls `Store.exportPayload` on an in-memory store.
