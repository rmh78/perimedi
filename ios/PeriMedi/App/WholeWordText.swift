import CoreText
import SwiftUI
import UIKit
import PeriDesign

enum WholeWordRole {
    case title
    case subtitle

    var textStyle: UIFont.TextStyle {
        switch self {
        case .title: .subheadline
        case .subtitle: .caption1
        }
    }

    var weight: UIFont.Weight {
        switch self {
        case .title: .semibold
        case .subtitle: .regular
        }
    }

    var color: Color {
        switch self {
        case .title: PeriColor.ink
        case .subtitle: PeriColor.inkMuted
        }
    }
}

enum WholeWordFont {
    static func uiFont(
        textStyle: UIFont.TextStyle,
        weight: UIFont.Weight,
        compatibleWith traits: UITraitCollection
    ) -> UIFont {
        let asked = UIFont.preferredFont(forTextStyle: textStyle, compatibleWith: traits)
        if traits.legibilityWeight != .bold {
            if weight == .regular { return asked }
            return UIFont.systemFont(ofSize: asked.pointSize, weight: weight)
        }
        if weight == .regular {
            let plain = UIFont.preferredFont(
                forTextStyle: textStyle,
                compatibleWith: UITraitCollection(traitsFrom: [
                    traits,
                    UITraitCollection(legibilityWeight: .regular),
                ])
            )
            if axisWeight(asked) > axisWeight(plain) + 0.01
                || asked.fontDescriptor.symbolicTraits.contains(.traitBold) {
                return asked
            }
            return UIFont.systemFont(ofSize: asked.pointSize, weight: .semibold)
        }
        return UIFont.systemFont(ofSize: asked.pointSize, weight: emphasizedWeight(weight))
    }

    static func axisWeight(_ font: UIFont) -> CGFloat {
        let coreText = CTFontCopyTraits(font as CTFont) as NSDictionary
        if let number = coreText.object(forKey: kCTFontWeightTrait) as? NSNumber {
            return CGFloat(truncating: number)
        }
        let traits = font.fontDescriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any]
        if let number = traits?[.weight] as? NSNumber {
            return CGFloat(number.doubleValue)
        }
        if let value = traits?[.weight] as? CGFloat {
            return value
        }
        return UIFont.Weight.regular.rawValue
    }

    /// One named step heavier, so Bold Text changes a face that already has a weight.
    private static func emphasizedWeight(_ weight: UIFont.Weight) -> UIFont.Weight {
        let raw = weight.rawValue
        if raw < UIFont.Weight.medium.rawValue { return .semibold }
        if raw < UIFont.Weight.bold.rawValue { return .bold }
        if raw < UIFont.Weight.heavy.rawValue { return .heavy }
        return .black
    }
}

struct WholeWordText: UIViewRepresentable {
    var text: String
    var textStyle: UIFont.TextStyle
    var weight: UIFont.Weight
    var color: Color
    var accessibilityIdentifier: String?
    var accessibilityValue: String?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.legibilityWeight) private var legibilityWeight

    init(
        text: String,
        role: WholeWordRole,
        accessibilityIdentifier: String? = nil,
        accessibilityValue: String? = nil
    ) {
        self.init(
            text: text,
            textStyle: role.textStyle,
            weight: role.weight,
            color: role.color,
            accessibilityIdentifier: accessibilityIdentifier,
            accessibilityValue: accessibilityValue
        )
    }

    init(
        text: String,
        textStyle: UIFont.TextStyle,
        weight: UIFont.Weight,
        color: Color,
        accessibilityIdentifier: String? = nil,
        accessibilityValue: String? = nil
    ) {
        self.text = text
        self.textStyle = textStyle
        self.weight = weight
        self.color = color
        self.accessibilityIdentifier = accessibilityIdentifier
        self.accessibilityValue = accessibilityValue
    }

    func makeUIView(context: Context) -> WholeWordLabel {
        WholeWordLabel()
    }

    func updateUIView(_ label: WholeWordLabel, context: Context) {
        let category = Self.contentSizeCategory(dynamicTypeSize)
        let legibility: UILegibilityWeight = legibilityWeight == .bold ? .bold : .regular
        label.prepareTraits(
            text: text,
            textStyle: textStyle,
            weight: weight,
            color: UIColor(color),
            contentSize: category,
            legibility: legibility
        )
        label.traitOverrides.preferredContentSizeCategory = category
        label.traitOverrides.legibilityWeight = legibility
        label.rebuildFromTraits()
        label.accessibilityIdentifier = accessibilityIdentifier
        label.accessibilityValue = accessibilityValue
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: WholeWordLabel, context: Context) -> CGSize? {
        let oneLine = uiView.measuredSize(for: 10_000)
        let proposed = proposal.width ?? 0
        if !proposed.isFinite || proposed <= 0 || proposed >= oneLine.width {
            return oneLine
        }
        return CGSize(width: proposed, height: uiView.height(for: proposed))
    }

    private static func contentSizeCategory(_ size: DynamicTypeSize) -> UIContentSizeCategory {
        switch size {
        case .xSmall: .extraSmall
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .xLarge: .extraLarge
        case .xxLarge: .extraExtraLarge
        case .xxxLarge: .extraExtraExtraLarge
        case .accessibility1: .accessibilityMedium
        case .accessibility2: .accessibilityLarge
        case .accessibility3: .accessibilityExtraLarge
        case .accessibility4: .accessibilityExtraExtraLarge
        case .accessibility5: .accessibilityExtraExtraExtraLarge
        @unknown default: .large
        }
    }
}

final class WholeWordLabel: UIView {
    var measurementLayouts = 0
    private(set) var traitRedraws = 0

    private var text = ""
    private var font = UIFont.preferredFont(forTextStyle: .body)
    private var color = UIColor.label
    private var storedColor = UIColor.label
    private var textStyle: UIFont.TextStyle = .body
    private var weight: UIFont.Weight = .regular
    private var usesTraitFont = false
    private var pendingText = ""
    private var contentSizeOverride: UIContentSizeCategory?
    private var legibilityOverride: UILegibilityWeight?
    private var fullLine: CTLine?
    private var rangesByWidth: [CGFloat: [NSRange]] = [:]
    private var traitRegistrations: [UITraitChangeRegistration] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityTraits = .staticText
        backgroundColor = .clear
        isUserInteractionEnabled = false
        let onChange: (WholeWordLabel, UITraitCollection) -> Void = { view, _ in
            view.traitsDidChange()
        }
        let traits: [UITrait] = [
            UITraitPreferredContentSizeCategory.self,
            UITraitLegibilityWeight.self,
            UITraitUserInterfaceStyle.self,
        ]
        traitRegistrations = [
            registerForTraitChanges(traits, handler: onChange),
        ]
    }

    deinit {
        traitRegistrations.removeAll()
    }

    required init?(coder: NSCoder) { nil }

    func apply(text: String, font: UIFont, color: UIColor) {
        usesTraitFont = false
        contentSizeOverride = nil
        legibilityOverride = nil
        storedColor = color
        commit(text: text, font: font, color: color)
    }

    func prepareTraits(
        text: String,
        textStyle: UIFont.TextStyle,
        weight: UIFont.Weight,
        color: UIColor,
        contentSize: UIContentSizeCategory,
        legibility: UILegibilityWeight
    ) {
        usesTraitFont = true
        pendingText = text
        self.textStyle = textStyle
        self.weight = weight
        storedColor = color
        contentSizeOverride = contentSize
        legibilityOverride = legibility
    }

    func applyTraits(
        text: String,
        textStyle: UIFont.TextStyle,
        weight: UIFont.Weight,
        color: UIColor,
        contentSize: UIContentSizeCategory,
        legibility: UILegibilityWeight
    ) {
        prepareTraits(
            text: text,
            textStyle: textStyle,
            weight: weight,
            color: color,
            contentSize: contentSize,
            legibility: legibility
        )
        rebuildFromTraits()
    }

    func rebuildFromTraits() {
        guard usesTraitFont else { return }
        commit(text: pendingText, font: makeTraitFont(), color: storedColor)
    }

    var resolvedFont: UIFont { font }

    func lineStrings(width: CGFloat) -> [String] {
        let ns = text as NSString
        return wrapRanges(width: width).map { ns.substring(with: $0) }
    }

    func height(for width: CGFloat) -> CGFloat {
        measuredSize(for: width).height
    }

    func measuredSize(for width: CGFloat) -> CGSize {
        let ranges = wrapRanges(width: width)
        let used = ranges.map { lineAdvance($0) }.max() ?? 0
        return CGSize(width: ceil(used), height: ceil(font.lineHeight * CGFloat(ranges.count)))
    }

    override func draw(_ rect: CGRect) {
        guard bounds.width > 0, bounds.height > 0, let ctx = UIGraphicsGetCurrentContext() else { return }
        let ns = text as NSString
        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.translateBy(x: 0, y: bounds.height)
        ctx.scaleBy(x: 1, y: -1)
        var baseline = bounds.height - font.ascender
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color.resolvedColor(with: traitCollection),
        ]
        for range in wrapRanges(width: bounds.width) {
            let line = CTLineCreateWithAttributedString(
                NSAttributedString(string: ns.substring(with: range), attributes: attributes)
            )
            ctx.textPosition = CGPoint(x: 0, y: baseline)
            CTLineDraw(line, ctx)
            baseline -= font.lineHeight
        }
        ctx.restoreGState()
    }

    private func traitsDidChange() {
        traitRedraws += 1
        if usesTraitFont {
            commit(text: pendingText, font: makeTraitFont(), color: storedColor)
        }
        setNeedsDisplay()
    }

    private func makeTraitFont() -> UIFont {
        WholeWordFont.uiFont(textStyle: textStyle, weight: weight, compatibleWith: fontTraits())
    }

    private func fontTraits() -> UITraitCollection {
        let category = preferredCategory()
        if preferredLegibility() == .bold {
            return UITraitCollection(traitsFrom: [
                traitCollection,
                UITraitCollection(preferredContentSizeCategory: category),
                UITraitCollection(legibilityWeight: .bold),
            ])
        }
        return UITraitCollection(preferredContentSizeCategory: category)
    }

    private func preferredCategory() -> UIContentSizeCategory {
        if let contentSizeOverride, contentSizeOverride != .unspecified {
            return contentSizeOverride
        }
        let fromView = traitCollection.preferredContentSizeCategory
        if fromView != .unspecified {
            return fromView
        }
        return .large
    }

    private func preferredLegibility() -> UILegibilityWeight {
        if legibilityOverride == .bold || traitCollection.legibilityWeight == .bold {
            return .bold
        }
        return .regular
    }

    private func commit(text: String, font: UIFont, color: UIColor) {
        let sameText = self.text == text
        let sameFont = self.font == font
        self.text = text
        self.font = font
        self.color = color
        accessibilityLabel = text
        if !sameText || !sameFont {
            fullLine = nil
            rangesByWidth.removeAll()
        }
        invalidateIntrinsicContentSize()
        setNeedsDisplay()
    }

    private func wrapRanges(width: CGFloat) -> [NSRange] {
        let limit = width.isFinite && width > 0 ? width : 10_000
        if let cached = rangesByWidth[limit] {
            return cached
        }
        let ranges = computeRanges(limit: limit)
        rangesByWidth[limit] = ranges
        return ranges
    }

    private func computeRanges(limit: CGFloat) -> [NSRange] {
        let ns = text as NSString
        let count = ns.length
        guard count > 0 else { return [] }
        var ranges: [NSRange] = []
        var index = 0
        while index < count {
            let end = lineEnd(from: index, limit: limit, count: count, ns: ns)
            let safe = end > index ? end : min(count, index + 1)
            ranges.append(NSRange(location: index, length: safe - index))
            index = safe
        }
        return ranges
    }

    /// Break after spaces. A word that is wider than the line splits on grapheme boundaries.
    /// Word decisions use one line's advances. An overlong word is measured by grapheme, not by UTF-16 prefix.
    private func lineEnd(from start: Int, limit: CGFloat, count: Int, ns: NSString) -> Int {
        var pos = start
        var lastSpace: Int?
        while pos < count {
            if ns.character(at: pos) == 0x20 {
                let next = pos + 1
                if column(next) - column(start) <= limit {
                    lastSpace = next
                    pos = next
                    continue
                }
                return next
            }
            let wordEnd = endOfWord(from: pos, count: count, ns: ns)
            if column(wordEnd) - column(start) <= limit {
                pos = wordEnd
                continue
            }
            if let lastSpace, lastSpace > start {
                return lastSpace
            }
            return forcedEnd(from: start, wordEnd: wordEnd, limit: limit)
        }
        return count
    }

    private func endOfWord(from start: Int, count: Int, ns: NSString) -> Int {
        var index = start
        while index < count, ns.character(at: index) != 0x20 {
            index += 1
        }
        return index
    }

    private func forcedEnd(from start: Int, wordEnd: Int, limit: CGFloat) -> Int {
        let ends = graphemeEnds(from: start, to: wordEnd)
        guard let first = ends.first else { return min(wordEnd, start + 1) }
        if typographicWidth(from: start, to: first) > limit {
            return first
        }
        var low = 0
        var high = ends.count - 1
        while low < high {
            let mid = (low + high + 1) / 2
            if typographicWidth(from: start, to: ends[mid]) <= limit {
                low = mid
            } else {
                high = mid - 1
            }
        }
        return ends[low]
    }

    private func graphemeEnds(from start: Int, to end: Int) -> [Int] {
        guard end > start else { return [] }
        guard let range = Range(NSRange(location: start, length: end - start), in: text) else {
            return Array(start + 1 ... end)
        }
        var ends: [Int] = []
        var index = range.lowerBound
        while index < range.upperBound {
            let next = text.index(after: index)
            ends.append(next.utf16Offset(in: text))
            index = next
        }
        if ends.last != end {
            ends.append(end)
        }
        return ends
    }

    private func column(_ index: Int) -> CGFloat {
        ensureLine()
        guard let fullLine else { return 0 }
        let count = (text as NSString).length
        if index >= count {
            return CGFloat(CTLineGetTypographicBounds(fullLine, nil, nil, nil))
        }
        return CTLineGetOffsetForStringIndex(fullLine, index, nil)
    }

    private func ensureLine() {
        if fullLine != nil { return }
        let count = (text as NSString).length
        guard count > 0 else { return }
        let attributed = NSAttributedString(string: text, attributes: [.font: font])
        let typesetter = CTTypesetterCreateWithAttributedString(attributed)
        fullLine = CTTypesetterCreateLine(typesetter, CFRange(location: 0, length: count))
        measurementLayouts += 1
    }

    private func lineAdvance(_ range: NSRange) -> CGFloat {
        guard range.length > 0 else { return 0 }
        return column(range.location + range.length) - column(range.location)
    }

    private func typographicWidth(from start: Int, to end: Int) -> CGFloat {
        guard end > start else { return 0 }
        let slice = (text as NSString).substring(with: NSRange(location: start, length: end - start))
        let line = CTLineCreateWithAttributedString(
            NSAttributedString(string: slice, attributes: [.font: font])
        )
        measurementLayouts += 1
        return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    }
}
