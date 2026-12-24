import SwiftUI
import UIKit
import PeriMediDomain
import PeriDesign

struct RootView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var locale: LocaleController
    @Environment(\.accessibilityLanguage) private var a11yLang
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var launchBeatVisible = LaunchBeat.shouldPlay

    var body: some View {
        VStack(spacing: 0) {
            BrandHeader()
                .zIndex(0)
            ZStack {
                tabPane(CycleView(), tab: .cycle)
                if app.selectedTab == .trends {
                    TrendsView()
                }
                if app.selectedTab == .month {
                    MonthView()
                }
                if app.selectedTab == .more {
                    MoreView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .zIndex(1)
            PillTabBar()
                .zIndex(2)
        }
        .background(Theme.pageBackground)
        .ignoresSafeArea(edges: [.top, .bottom])
        .overlay {
            if app.medSheet != nil || app.showPeriod || app.showSymptom || app.showTrendsPicker
                || app.visit != nil {
                Group {
                    if let state = app.medSheet {
                        MedicationSheet(isNew: state.isNew, medication: state.medication)
                    } else if app.showPeriod {
                        PeriodSheet(startInAddEditor: app.launchPeriodEditor)
                    } else if app.showSymptom {
                        SymptomSheet(dateKey: app.selectedDate)
                    } else if app.showTrendsPicker {
                        TrendsPickerSheet()
                    } else {
                        switch app.visit {
                        case .picking:
                            DoctorVisitRangeSheet()
                        case .preview(let url, _):
                            DoctorVisitPreviewSheet(url: url)
                        case nil:
                            EmptyView()
                        }
                    }
                }
                .periDialog(onClose: { app.closeDialog() })
            }
        }
        .overlay {
            if let prompt = app.confirm {
                ConfirmCard(prompt: prompt)
                    .periDialog(onClose: { app.dismissConfirm() })
            }
        }
        .overlay {
            if let reminder = app.pendingReminder {
                ReminderCard(reminder: reminder)
                    .periDialog(onClose: { app.pendingReminder = nil })
            }
        }
        .environment(\.locale, locale.language.locale)
        .id(locale.language)
        .overlay {
            if launchBeatVisible {
                LaunchBrandOverlay()
                    .transition(.opacity)
            }
        }
        .onAppear {
            if !app.didApplyLaunchFlags {
                applyLaunchFlags()
                app.didApplyLaunchFlags = true
                if ProcessInfo.processInfo.arguments.contains("-clear") {
                    DoseReminderCenter.shared.clearAll()
                }
            }
            DoseReminderCenter.shared.attach(store: store, app: app)
            UIAccessibility.post(notification: .layoutChanged, argument: nil)
            dismissLaunchBeatIfNeeded()
        }
        .overlay(alignment: .top) {
            if let persistError = store.lastError {
                Text(app.t(persistError == .saveFailed ? "persist.saveFailed" : "persist.refreshFailed"))
                    .font(.caption)
                    .foregroundStyle(PeriColor.blush700)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(PeriColor.cream.opacity(0.96))
                    .onTapGesture { store.dismissError() }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            DoseWidgetBridge.applyInbox()
            app.refreshSelectedDay()
            store.refresh()
            DoseReminderCenter.shared.refresh()
            DoseWidgetBridge.publish()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            app.refreshSelectedDay()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            app.refreshSelectedDay()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
            DoseWidgetBridge.publish()
        }
        .onChange(of: app.locale.language) { _, _ in
            DoseReminderCenter.shared.registerCategories()
        }
        .accessibilityHint(a11yLang)
        .overlay(alignment: .topLeading) {
            if ProcessInfo.processInfo.arguments.contains("-uiTesting") {
                WidgetTakeTraceProbe()
                    .allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder
    private func tabPane<Content: View>(_ view: Content, tab: AppModel.Tab) -> some View {
        let selected = app.selectedTab == tab
        view
            .opacity(selected ? 1 : 0)
            .allowsHitTesting(selected)
            .accessibilityHidden(!selected)
            .zIndex(selected ? 1 : 0)
    }

    private func dismissLaunchBeatIfNeeded() {
        guard launchBeatVisible else { return }
        if reduceMotion {
            launchBeatVisible = false
            return
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(80))
            withAnimation(.easeOut(duration: 0.45)) {
                launchBeatVisible = false
            }
        }
    }

    private func applyLaunchFlags() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-uiTesting") {
            UIView.setAnimationsEnabled(false)
        }
        if args.contains("-en") {
            app.locale.language = .en
        }
        if args.contains("-de") {
            app.locale.language = .de
        }
        if let today = pinnedToday(from: args) {
            DateKeys.pinnedTodayKey = today
            app.selectDay(today)
        }
        if args.contains("-clear") {
            try? store.clearAll()
            UserDefaults.standard.removeObject(forKey: TrendsSelectionStorage.selectedKey)
            UserDefaults.standard.removeObject(forKey: TrendsSelectionStorage.medicationKey)
            UserDefaults.standard.removeObject(forKey: TrendsSelectionStorage.cycleCountKey)
            UserDefaults.standard.removeObject(forKey: DoseReminderCenter.masterKey)
            UserDefaults.standard.removeObject(forKey: FollowUpCount.storageKey)
            WidgetTakeTrace.reset()
        }
        #if DEBUG
        seedUiTestingStore(args)
        #endif
        if args.contains("-loadSample") {
            try? store.loadSample()
        }
        if args.contains("-fixture=trends-noscores") {
            try? store.loadTrendsNoScoresFixture()
        } else if args.contains("-fixture=trends") {
            try? store.loadTrendsFixture()
        }
        if let step = journeyStep(from: args) {
            let snap = JourneyScript.apply(store: store, step: step)
            app.selectDay(snap.selectedDate)
            app.selectedTab = snap.tab
            app.launchSheet = snap.launchSheet
            app.launchPeriodEditor = snap.openPeriodEditor
        }
        if args.contains("-tabTrends") { app.selectedTab = .trends }
        if args.contains("-tabMonth") { app.selectedTab = .month }
        if args.contains("-tabMore") { app.selectedTab = .more }
    }

    #if DEBUG
    private func seedUiTestingStore(_ args: [String]) {
        guard args.contains("-uiTesting") else { return }
        guard let raw = ProcessInfo.processInfo.environment["PERIMEDI_UI_SEED"], !raw.isEmpty else { return }
        guard let payload = try? BackupCodec.decode(Data(raw.utf8)) else { return }
        try? store.replaceAll(with: payload)
    }
    #endif

    private func journeyStep(from args: [String]) -> Int? {
        intArg("-journeyStep", from: args)
    }

    private func pinnedToday(from args: [String]) -> String? {
        stringArg("-today", from: args).flatMap { raw in
            DateKeys.parseDateKey(raw).map { DateKeys.toDateKey($0) }
        }
    }

    private func stringArg(_ name: String, from args: [String]) -> String? {
        if let raw = args.first(where: { $0.hasPrefix("\(name)=") }) {
            return String(raw.dropFirst(name.count + 1))
        }
        if let idx = args.firstIndex(of: name), args.indices.contains(idx + 1) {
            return args[idx + 1]
        }
        return nil
    }

    private func intArg(_ name: String, from args: [String]) -> Int? {
        stringArg(name, from: args).flatMap(Int.init)
    }

}
