import SwiftUI
import UIKit
import UniformTypeIdentifiers
import PeriMediDomain
import PeriDesign

struct MoreView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var locale: LocaleController

    @State private var status: String?
    @State private var error: String?
    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var showImporter = false
    @AppStorage(DoseReminderCenter.masterKey) private var remindersOn = true
    @AppStorage(ReminderSound.storageKey) private var reminderSoundRaw = ReminderSound.system.rawValue
    @AppStorage(FollowUpCount.storageKey) private var followUpRaw = FollowUpCount.off.rawValue
    @State private var notifyDenied = false

    private var followUpHelper: String? {
        let count = FollowUpCount.parsed(followUpRaw)
        switch count {
        case .off:
            return nil
        case .two, .three:
            return app.t("more.reminderFollowUpsBody.count", ["count": String(count.rawValue)])
        }
    }

    private var followUpItems: [EqualWidthPillRow.Item] {
        let selected = FollowUpCount.parsed(followUpRaw)
        return [
            EqualWidthPillRow.Item(
                id: "off",
                title: app.t("more.reminderFollowUps.off"),
                kind: selected == .off ? .primary : .secondary
            ) {
                followUpRaw = FollowUpCount.off.rawValue
            },
            EqualWidthPillRow.Item(
                id: "two",
                title: "2×",
                kind: selected == .two ? .primary : .secondary
            ) {
                followUpRaw = FollowUpCount.two.rawValue
            },
            EqualWidthPillRow.Item(
                id: "three",
                title: "3×",
                kind: selected == .three ? .primary : .secondary
            ) {
                followUpRaw = FollowUpCount.three.rawValue
            },
        ]
    }


    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                GlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionLabel(text: app.t("language.label"))
                        HStack(spacing: 8) {
                            ForEach(AppLanguage.allCases) { lang in
                                PillButton(
                                    title: app.t(lang == .en ? "language.en" : "language.de"),
                                    kind: locale.language == lang ? .primary : .secondary,
                                    identifier: lang == .en ? A11yID.moreLangEn : A11yID.moreLangDe
                                ) {
                                    locale.language = lang
                                }
                            }
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionLabel(text: app.t("more.reminders"))
                        RemindersSwitchLayout(textSpacing: 2, switchSpacing: 10) {
                            WholeWordText(text: app.t("more.reminders"), role: .title)
                            WholeWordText(text: app.t("more.remindersBody"), role: .subtitle)
                            Toggle("", isOn: $remindersOn)
                                .labelsHidden()
                                .tint(PeriColor.blush600)
                                .accessibilityIdentifier(A11yID.moreReminders)
                        }
                        HStack(alignment: .center, spacing: 10) {
                            Text(app.t("more.reminderSound"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(PeriColor.ink)
                            Spacer(minLength: 8)
                            HStack(spacing: 8) {
                                Picker("", selection: $reminderSoundRaw) {
                                    ForEach(ReminderSound.allCases) { sound in
                                        Text(app.t(sound.labelKey))
                                            .lineLimit(1)
                                            .tag(sound.rawValue)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.menu)
                                .tint(PeriColor.ink)
                                .fixedSize(horizontal: true, vertical: false)
                                .accessibilityIdentifier(A11yID.moreReminderSound)
                                Button {
                                    DoseReminderCenter.shared.previewSound(ReminderSound(rawValue: reminderSoundRaw) ?? .system)
                                } label: {
                                    Image(systemName: "speaker.wave.2")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(PeriColor.blush700)
                                        .frame(width: 36, height: 36)
                                        .background(Circle().fill(PeriColor.blush50))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(app.t("more.reminderSoundPreview"))
                                .accessibilityIdentifier(A11yID.moreReminderSoundPreview)
                            }
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text(app.t("more.reminderFollowUps"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(PeriColor.ink)
                            EqualWidthPillRow(items: followUpItems)
                            if let followUpHelper {
                                Text(followUpHelper)
                                    .font(.caption)
                                    .foregroundStyle(PeriColor.inkMuted)
                            }
                        }
                        .opacity(remindersOn ? 1 : 0.4)
                        .disabled(!remindersOn)
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier(A11yID.moreReminderFollowUps)
                        if remindersOn, notifyDenied {
                            Text(app.t("more.remindersDenied"))
                                .font(.caption)
                                .foregroundStyle(PeriColor.blush700)
                            PillButton(title: app.t("more.remindersSettings"), kind: .secondary, identifier: A11yID.moreRemindersSettings) {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .onChange(of: remindersOn) { _, on in
                    Task {
                        await DoseReminderCenter.shared.applyMasterEnabled(on)
                        if on {
                            notifyDenied = await DoseReminderCenter.shared.authorizationDenied()
                        }
                    }
                }
                .onChange(of: reminderSoundRaw) { _, newValue in
                    DoseReminderCenter.shared.refresh()
                    DoseReminderCenter.shared.previewSound(ReminderSound(rawValue: newValue) ?? .system)
                }
                .onChange(of: followUpRaw) { _, _ in
                    DoseReminderCenter.shared.refresh()
                }

                if let status {
                    Text(status).font(.caption).foregroundStyle(PeriColor.taken).padding(.horizontal, 4)
                }
                if let error {
                    Text(error).font(.caption).foregroundStyle(PeriColor.blush700).padding(.horizontal, 4)
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 0) {
                        SectionLabel(text: app.t("more.visit"))
                            .padding(.horizontal, 14)
                            .padding(.top, 14)
                            .padding(.bottom, 8)
                        backupRow(
                            title: app.t("more.visitTitle"),
                            body: app.t("more.visitBody"),
                            label: app.t("more.visitLabel"),
                            identifier: A11yID.moreSharePdf
                        ) {
                            app.openVisitPicker()
                            error = nil
                        }
                    }
                    .padding(.bottom, 8)
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 0) {
                        SectionLabel(text: app.t("more.tabBackup"))
                            .padding(.horizontal, 14)
                            .padding(.top, 14)
                            .padding(.bottom, 8)
                        backupRow(
                            title: app.t("more.sampleTitle"),
                            body: app.t("more.sampleBody"),
                            label: app.t("more.sampleLabel"),
                            identifier: A11yID.moreSample
                        ) {
                            app.askConfirm(
                                message: app.t("more.sampleConfirm"),
                                confirmLabel: app.t("more.sampleLabel"),
                                destructive: false
                            ) {
                                do {
                                    try store.loadSample()
                                    app.goToToday()
                                    status = app.t("more.sampleLoaded")
                                    error = nil
                                } catch is PersistenceError {
                                    self.error = app.t("persist.saveFailed")
                                } catch {
                                    self.error = app.t("more.importFailed")
                                }
                            }
                        }
                        divider
                        backupRow(title: app.t("more.exportTitle"), body: app.t("more.exportBody"), label: app.t("more.exportLabel"), identifier: A11yID.moreExport) {
                            do {
                                let data = try BackupCodec.encode(store.exportPayload())
                                let url = FileManager.default.temporaryDirectory.appendingPathComponent("perimedi-backup.json")
                                try data.write(to: url, options: .atomic)
                                shareURL = url
                                showShare = true
                                status = app.t("more.exportDone")
                                error = nil
                            } catch {
                                self.error = app.t("more.exportFailed")
                            }
                        }
                        divider
                        backupRow(title: app.t("more.importTitle"), body: app.t("more.importBody"), label: app.t("more.importLabel"), identifier: A11yID.moreImport) {
                            #if DEBUG
                            if let data = uiTestingImportData() {
                                stageImport(data)
                            } else {
                                showImporter = true
                            }
                            #else
                            showImporter = true
                            #endif
                        }
                        divider
                        backupRow(title: app.t("more.clearTitle"), body: app.t("more.clearBody"), label: app.t("more.clearLabel"), identifier: A11yID.moreClear, destructive: true) {
                            app.askConfirm(
                                message: app.t("more.clearConfirm"),
                                confirmLabel: app.t("more.clearLabel"),
                                destructive: true
                            ) {
                                do {
                                    try store.clearAll()
                                    status = app.t("more.cleared")
                                    error = nil
                                } catch {
                                    self.error = app.t("persist.saveFailed")
                                }
                            }
                        }
                    }
                    .padding(.bottom, 8)
                }

                Button {
                    if let url = URL(string: "https://rmh78.github.io/perimedi/app-store/privacy") {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Text(app.t("more.privacyPolicy"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PeriColor.blush700)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(A11yID.morePrivacyPolicy)
                .padding(.horizontal, 6)

                Text(app.t("more.disclaimer"))
                    .font(.caption2)
                    .foregroundStyle(PeriColor.inkMuted)
                    .padding(.horizontal, 6)
            }
            .padding(12)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            Task { notifyDenied = await DoseReminderCenter.shared.authorizationDenied() }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json, .plainText, .data]) { result in
            switch result {
            case .success(let url): importFile(url)
            case .failure: error = app.t("more.importFailed")
            }
        }
        .sheet(isPresented: $showShare) {
            if let shareURL { ShareSheet(items: [shareURL]) }
        }
    }

    private var divider: some View {
        Rectangle().fill(PeriColor.blush100).frame(height: 1).padding(.leading, 14)
    }

    private func backupRow(title: String, body: String, label: String, identifier: String, destructive: Bool = false, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                WholeWordText(text: title, role: .title)
                WholeWordText(text: body, role: .subtitle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            PillButton(title: label, kind: destructive ? .destructive : .secondary, identifier: identifier, action: action)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    #if DEBUG
    private func uiTestingImportData() -> Data? {
        let info = ProcessInfo.processInfo
        guard info.arguments.contains("-uiTesting") else { return nil }
        guard let raw = info.environment["PERIMEDI_UI_IMPORT"], !raw.isEmpty else { return nil }
        return Data(raw.utf8)
    }
    #endif

    private func importFile(_ url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        do {
            stageImport(try Data(contentsOf: url))
        } catch {
            self.error = app.t("more.importFailed")
        }
    }

    private func stageImport(_ data: Data) {
        do {
            let payload = try BackupCodec.decode(data)
            error = nil
            app.askConfirm(
                message: app.t("more.importConfirm"),
                confirmLabel: app.t("more.importTitle"),
                destructive: false
            ) {
                commitImport(payload)
            }
        } catch {
            self.error = app.t("more.importFailed")
        }
    }

    private func commitImport(_ payload: ExportPayload) {
        do {
            try store.replaceAll(with: payload)
            status = app.t("more.importDone")
            error = nil
        } catch is PersistenceError {
            self.error = app.t("persist.saveFailed")
        } catch {
            self.error = app.t("more.importFailed")
        }
    }
}

private struct RemindersSwitchLayout: Layout {
    var textSpacing: CGFloat
    var switchSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        arrangement(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        let placed = arrangement(proposal: proposal, subviews: subviews)
        for (index, frame) in placed.frames.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(width: frame.width, height: frame.height)
            )
        }
    }

    private func arrangement(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        let title = subviews[0]
        let subtitle = subviews[1]
        let toggle = subviews[2]
        let titleIdeal = title.sizeThatFits(.unspecified)
        let toggleIdeal = toggle.sizeThatFits(.unspecified)
        let offered = proposal.width
        let finite = offered?.isFinite == true && (offered ?? 0) > 0
        let rowWidth = finite ? offered! : titleIdeal.width + switchSpacing + toggleIdeal.width
        let stacks = finite && titleIdeal.width + switchSpacing + toggleIdeal.width > rowWidth
        if stacks {
            let titleSize = title.sizeThatFits(ProposedViewSize(width: rowWidth, height: nil))
            let subtitleSize = subtitle.sizeThatFits(ProposedViewSize(width: rowWidth, height: nil))
            let subtitleY = titleSize.height + textSpacing
            let toggleY = subtitleY + subtitleSize.height + switchSpacing
            let frames = [
                CGRect(x: 0, y: 0, width: rowWidth, height: titleSize.height),
                CGRect(x: 0, y: subtitleY, width: rowWidth, height: subtitleSize.height),
                CGRect(x: 0, y: toggleY, width: toggleIdeal.width, height: toggleIdeal.height),
            ]
            return (CGSize(width: rowWidth, height: toggleY + toggleIdeal.height), frames)
        }
        let textWidth = max(0, rowWidth - switchSpacing - toggleIdeal.width)
        let titleSize = title.sizeThatFits(ProposedViewSize(width: textWidth, height: nil))
        let subtitleSize = subtitle.sizeThatFits(ProposedViewSize(width: textWidth, height: nil))
        let textHeight = titleSize.height + textSpacing + subtitleSize.height
        let height = max(textHeight, toggleIdeal.height)
        let textY = (height - textHeight) / 2
        let frames = [
            CGRect(x: 0, y: textY, width: textWidth, height: titleSize.height),
            CGRect(x: 0, y: textY + titleSize.height + textSpacing, width: textWidth, height: subtitleSize.height),
            CGRect(
                x: rowWidth - toggleIdeal.width,
                y: (height - toggleIdeal.height) / 2,
                width: toggleIdeal.width,
                height: toggleIdeal.height
            ),
        ]
        return (CGSize(width: rowWidth, height: height), frames)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
