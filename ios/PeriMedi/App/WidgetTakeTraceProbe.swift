import SwiftUI
import UIKit

/// One-point probe, present only while UI testing, so a failure can read the take trace.
struct WidgetTakeTraceProbe: UIViewRepresentable {
    func makeUIView(context: Context) -> TraceView {
        TraceView()
    }

    func updateUIView(_ uiView: TraceView, context: Context) {}

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: TraceView, context: Context) -> CGSize? {
        CGSize(width: 1, height: 1)
    }

    final class TraceView: UIView {
        override init(frame: CGRect) {
            super.init(frame: frame)
            isAccessibilityElement = true
            isUserInteractionEnabled = false
            backgroundColor = .clear
            isOpaque = false
            accessibilityTraits = .staticText
            accessibilityIdentifier = A11yID.widgetTakeTrace
            accessibilityLabel = "widget-take-trace"
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            nil
        }

        override var accessibilityValue: String? {
            get {
                MainActor.assumeIsolated {
                    let body = WidgetTakeTrace.text()
                    return body.isEmpty ? "-" : body
                }
            }
            set { _ = newValue }
        }
    }
}
