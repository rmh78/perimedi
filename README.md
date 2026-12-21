# PeriMedi

**A personal iOS companion for perimenopause.** Log medication doses, periods, and symptoms on the phone, then look back across cycles before an appointment.

Data stays on the device (SwiftData). Optional iCloud uses the same Apple ID; if iCloud is unavailable, the app stays local-only. There is no PeriMedi account, server, analytics, or website. PeriMedi does not diagnose, treat, or recommend a medication change. It is not a medical device.

PeriMedi is open source under the MIT License. See [LICENSE](LICENSE).

## Screens

English App Store frames. German frames are in [`docs/app-store/screenshots/de/`](docs/app-store/screenshots/de/).

<table>
  <tr>
    <td align="center" width="33%"><img src="docs/app-store/screenshots/en/01-cycle.png" alt="Cycle: medications for the day, taken and not-taken doses, the period band, and symptom marks" width="220"><br><sub>Cycle</sub></td>
    <td align="center" width="33%"><img src="docs/app-store/screenshots/en/05-month.png" alt="Month calendar with cycle days, period days, and dose marks" width="220"><br><sub>Month</sub></td>
    <td align="center" width="33%"><img src="docs/app-store/screenshots/en/02-trends.png" alt="Trends stacked mini-strips per symptom, with cycle day across, strength from 1 to 4, and the selected-day inspector" width="220"><br><sub>Trends</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/app-store/screenshots/en/03-symptoms.png" alt="Symptom sheet: scores from 1 to 4 for body, mood, and intimacy, plus a custom symptom" width="220"><br><sub>Symptoms</sub></td>
    <td align="center"><img src="docs/app-store/screenshots/en/04-visit.png" alt="Visit summary PDF of recent cycles, medications, periods, and symptom averages" width="220"><br><sub>Visit summary</sub></td>
    <td align="center"><img src="docs/app-store/screenshots/en/06-more.png" alt="More: English or German, dose reminders, visit PDF, and JSON backup" width="220"><br><sub>More</sub></td>
  </tr>
</table>

## What it does

- **Cycle** is home. Save a medication with a dose and a schedule (every day, specific weekdays, or cyclic apply and pause). Mark a planned dose Taken or Not taken. A Home Screen widget shows today's remaining doses and can record them.
- **Periods** mark bleed days. Day 1 of a cycle is the first period day.
- **Symptoms** score eleven defaults from 1 to 4, or add names of your own. A blank score is not stored. An optional note can sit on the day.
- **Month** is the same days as a calendar. **Trends** shows one chart per symptom: cycle day across, strength from 1 to 4, stacked strips per logged cycle. A dose or schedule change is a mark for context, not a cause.
- **More** switches English and German, sets dose reminders, builds a visit PDF that stays on the phone until you share it, and exports or imports a JSON backup. Sample data is fictional.

## Stack

SwiftUI, SwiftData, and CloudKit. Schedule, cycle, and backup math live in the `PeriMediDomain` package. Visual tokens live in `PeriDesign`. The UI calls that domain code; it does not reimplement the math.

## Repository

```
ios/PeriMedi/                 SwiftUI app (Cycle, Month, Trends, More)
ios/PeriMediDoseWidget/       Home Screen dose widget
ios/Sources/                  PeriMediDomain
ios/Packages/PeriDesign/      design tokens
ios/PeriMediTests/            app unit tests
ios/PeriMediUITests/          UI journey
openspec/specs/               product behavior
docs/app-store/               listing and screenshots
```

Product behavior is specified in `openspec/specs/<capability>/spec.md`. Notes for working in this repo are in [`AGENTS.md`](AGENTS.md). Build, signing, and UI-test detail are in [`ios/README.md`](ios/README.md).

## Build

macOS with Xcode. Prefer the **iPhone 17e** simulator. If `xcode-select -p` still points at Command Line Tools, `source ios/env.sh` first.

```bash
source ios/env.sh
swift test --package-path ios
xcodebuild -project ios/PeriMedi.xcodeproj -scheme PeriMedi \
  -destination 'platform=iOS Simulator,name=iPhone 17e' \
  -derivedDataPath ios/DerivedData CODE_SIGNING_ALLOWED=NO build
```

Open `ios/PeriMedi.xcodeproj` and Run. In the app, **More → Load sample** fills the screens with fictional data.

## License

PeriMedi is open source under the MIT License. See [`LICENSE`](LICENSE). The name "PeriMedi", the app icon and the App Store listing are not licensed under MIT and stay with the owner.
