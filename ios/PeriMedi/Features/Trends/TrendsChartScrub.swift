import SwiftUI
import UIKit

/// One horizontal pan for the whole Trends chart stack, including the gaps
/// between cards. The representable does not hit-test, so taps still reach bars.
struct TrendsChartScrub: UIViewRepresentable {
    var plotMinX: CGFloat
    var slot: CGFloat
    var maxDay: Int
    var onDay: (Int) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(plotMinX: plotMinX, slot: slot, maxDay: maxDay, onDay: onDay)
    }

    func makeUIView(context: Context) -> Anchor {
        let view = Anchor()
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        view.accessibilityElementsHidden = true
        view.backgroundColor = .clear
        view.coordinator = context.coordinator
        context.coordinator.board = view
        return view
    }

    func updateUIView(_ uiView: Anchor, context: Context) {
        context.coordinator.plotMinX = plotMinX
        context.coordinator.slot = slot
        context.coordinator.maxDay = maxDay
        context.coordinator.onDay = onDay
        context.coordinator.board = uiView
        uiView.coordinator = context.coordinator
        uiView.installIfNeeded()
    }

    static func dismantleUIView(_ uiView: Anchor, coordinator: Coordinator) {
        uiView.detach()
        coordinator.board = nil
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var plotMinX: CGFloat
        var slot: CGFloat
        var maxDay: Int
        var onDay: (Int) -> Void
        weak var board: Anchor?

        init(plotMinX: CGFloat, slot: CGFloat, maxDay: Int, onDay: @escaping (Int) -> Void) {
            self.plotMinX = plotMinX
            self.slot = slot
            self.maxDay = maxDay
            self.onDay = onDay
        }

        @objc func panned(_ gesture: UIPanGestureRecognizer) {
            guard let board else { return }
            switch gesture.state {
            case .began, .changed:
                publish(gesture, in: board)
            default:
                break
            }
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard let board else { return false }
            let point = touch.location(in: board)
            return board.bounds.contains(point)
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: pan.view)
            return TrendsStyle.claimsHorizontalScrub(dx: velocity.x, dy: velocity.y)
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            false
        }

        private func publish(_ gesture: UIPanGestureRecognizer, in board: UIView) {
            let x = gesture.location(in: board).x
            onDay(TrendsStyle.scrubDay(fingerX: x, plotMinX: plotMinX, slot: slot, maxDay: maxDay))
        }
    }

    final class Anchor: UIView {
        weak var coordinator: Coordinator?
        private var pan: UIPanGestureRecognizer?
        private weak var host: UIView?

        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            nil
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if pan != nil, host !== Self.stackHost(from: self) {
                detach()
            }
            installIfNeeded()
        }

        override func didMoveToSuperview() {
            super.didMoveToSuperview()
            if pan != nil, host !== Self.stackHost(from: self) {
                detach()
            }
            installIfNeeded()
        }

        func installIfNeeded() {
            guard pan == nil, window != nil, let coordinator else { return }
            guard let host = Self.stackHost(from: self) else { return }
            let next = UIPanGestureRecognizer(target: coordinator, action: #selector(Coordinator.panned(_:)))
            next.delegate = coordinator
            next.cancelsTouchesInView = true
            next.delaysTouchesBegan = false
            next.delaysTouchesEnded = false
            next.maximumNumberOfTouches = 1
            host.addGestureRecognizer(next)
            pan = next
            self.host = host
        }

        func detach() {
            if let pan {
                pan.view?.removeGestureRecognizer(pan)
                self.pan = nil
            }
            host = nil
        }

        /// The chart-stack host is the nearest ancestor that is not the scroll view.
        /// Touches on cards and on the gaps between cards land in that host.
        static func stackHost(from view: UIView) -> UIView? {
            var current = view.superview
            var chosen: UIView? = current
            while let node = current {
                if node is UIScrollView { return chosen }
                chosen = node
                current = node.superview
            }
            return chosen
        }
    }
}
