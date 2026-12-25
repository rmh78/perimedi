import Foundation

public enum DoseUnit: String, Equatable, Sendable, CaseIterable {
    case pump
    case spray
    case tablet
    case capsule
    case patch
    case drop
    case sachet
    case ring
    case mg
    case mcg
    case g
    case iu
    case ml

    public var isCount: Bool {
        switch self {
        case .pump, .spray, .tablet, .capsule, .patch, .drop, .sachet, .ring:
            return true
        case .mg, .mcg, .g, .iu, .ml:
            return false
        }
    }

    public var isMass: Bool {
        switch self {
        case .mg, .mcg, .g:
            return true
        default:
            return false
        }
    }
}

public struct DoseStrength: Equatable, Sendable {
    public var amount: Double
    public var unit: DoseUnit

    public init(amount: Double, unit: DoseUnit) {
        self.amount = amount
        self.unit = unit
    }
}

public struct ParsedDose: Equatable, Sendable {
    public var amount: Double
    public var unit: DoseUnit
    public var strength: DoseStrength?

    public init(amount: Double, unit: DoseUnit, strength: DoseStrength? = nil) {
        self.amount = amount
        self.unit = unit
        self.strength = strength
    }
}

public enum DoseRelation: Equatable, Sendable {
    case same
    case clarification
    case change
    case unitSwitch
}

public enum DoseParse {
    public static func parsedDose(_ raw: String) -> ParsedDose? {
        let text = normalize(raw)
        guard !text.isEmpty else { return nil }
        let pairs = amountUnitPairs(in: text)
        guard !pairs.isEmpty else { return nil }
        let leftover = leftoverTokens(in: text, pairs: pairs)
        guard leftover.isEmpty else { return nil }

        let counts = pairs.filter(\.unit.isCount)
        let measures = pairs.filter { !$0.unit.isCount }
        if counts.count == 1, measures.count <= 1 {
            let count = counts[0]
            let strength = measures.first.map { DoseStrength(amount: $0.amount, unit: $0.unit) }
            return ParsedDose(amount: count.amount, unit: count.unit, strength: strength)
        }
        if counts.isEmpty, measures.count == 1 {
            let measure = measures[0]
            return ParsedDose(amount: measure.amount, unit: measure.unit, strength: nil)
        }
        return nil
    }

    public static func relation(from previous: String, to next: String) -> DoseRelation {
        let left = previous.trimmingCharacters(in: .whitespacesAndNewlines)
        let right = next.trimmingCharacters(in: .whitespacesAndNewlines)
        if left == right { return .same }
        guard let a = parsedDose(left), let b = parsedDose(right) else { return .change }
        if a.unit != b.unit {
            if a.unit.isMass, b.unit.isMass,
               let left = milligrams(DoseStrength(amount: a.amount, unit: a.unit)),
               let right = milligrams(DoseStrength(amount: b.amount, unit: b.unit))
            {
                return amountsEqual(left, right) ? .same : .change
            }
            return .unitSwitch
        }
        if !amountsEqual(a.amount, b.amount) { return .change }
        switch (a.strength, b.strength) {
        case (nil, nil):
            return .same
        case (nil, .some):
            return .clarification
        case (.some, nil):
            return .change
        case let (.some(old), .some(new)):
            return strengthsEqual(old, new) ? .same : .change
        }
    }

    public static func isClarification(from previous: String, to next: String) -> Bool {
        relation(from: previous, to: next) == .clarification
    }

    public static func recognizedCopy(_ raw: String, languageCode: String) -> String? {
        guard let parsed = parsedDose(raw) else { return nil }
        return format(parsed, languageCode: languageCode)
    }

    public static func format(_ parsed: ParsedDose, languageCode: String) -> String {
        var parts = [
            formatAmount(parsed.amount, languageCode: languageCode)
                + " "
                + unitName(parsed.unit, amount: parsed.amount, languageCode: languageCode),
        ]
        if let strength = parsed.strength {
            parts.append(
                formatAmount(strength.amount, languageCode: languageCode)
                    + " "
                    + unitName(strength.unit, amount: strength.amount, languageCode: languageCode)
            )
        }
        return parts.joined(separator: " · ")
    }

    public static func unitName(_ unit: DoseUnit, amount: Double, languageCode: String) -> String {
        let plural = abs(amount - 1) > 0.000_000_1
        switch unit {
        case .pump:
            return languageCode == "de" ? "Hub" : (plural ? "pumps" : "pump")
        case .spray:
            return languageCode == "de" ? (plural ? "Sprühstöße" : "Sprühstoß") : (plural ? "sprays" : "spray")
        case .tablet:
            return languageCode == "de" ? (plural ? "Tabletten" : "Tablette") : (plural ? "tablets" : "tablet")
        case .capsule:
            return languageCode == "de" ? (plural ? "Kapseln" : "Kapsel") : (plural ? "capsules" : "capsule")
        case .patch:
            return languageCode == "de" ? "Pflaster" : (plural ? "patches" : "patch")
        case .drop:
            return languageCode == "de" ? "Tropfen" : (plural ? "drops" : "drop")
        case .sachet:
            return languageCode == "de" ? "Beutel" : (plural ? "sachets" : "sachet")
        case .ring:
            return languageCode == "de" ? (plural ? "Ringe" : "Ring") : (plural ? "rings" : "ring")
        case .mg:
            return "mg"
        case .mcg:
            return "µg"
        case .g:
            return "g"
        case .iu:
            return languageCode == "de" ? "I.E." : "IU"
        case .ml:
            return "ml"
        }
    }

    public static func milligrams(_ strength: DoseStrength) -> Double? {
        switch strength.unit {
        case .mg:
            return strength.amount
        case .mcg:
            return strength.amount / 1000
        case .g:
            return strength.amount * 1000
        default:
            return nil
        }
    }

    public static func strengthsEqual(_ a: DoseStrength, _ b: DoseStrength) -> Bool {
        if let left = milligrams(a), let right = milligrams(b) {
            return amountsEqual(left, right)
        }
        return a.unit == b.unit && amountsEqual(a.amount, b.amount)
    }

    public static func amountsEqual(_ a: Double, _ b: Double) -> Bool {
        abs(a - b) < 0.000_000_1
    }

    public static func formatAmount(_ value: Double, languageCode: String) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: languageCode)
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.roundingMode = .halfUp
        formatter.maximumFractionDigits = 3
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? ""
    }

    static func normalize(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let replacements: [(String, String)] = [
            ("µg", "mcg"),
            ("μg", "mcg"),
            ("i.e.", "iu"),
            ("i. e.", "iu"),
            ("sprühstöße", "sprühstoss"),
            ("sprühstosse", "sprühstoss"),
            ("sprühstoß", "sprühstoss"),
            ("spruehstoesse", "sprühstoss"),
            ("spruehstosse", "sprühstoss"),
            ("spruehstoss", "sprühstoss"),
        ]
        for (source, dest) in replacements {
            text = text.replacingOccurrences(of: source, with: dest)
        }
        text = text.replacingOccurrences(of: ",", with: ".")
        let separators = CharacterSet(charactersIn: "()[]{}–—−-/,;:+")
        text = text.components(separatedBy: separators).joined(separator: " ")
        while text.contains("  ") {
            text = text.replacingOccurrences(of: "  ", with: " ")
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private struct Pair {
        var amount: Double
        var unit: DoseUnit
        var range: Range<String.Index>
    }

    private static func amountUnitPairs(in text: String) -> [Pair] {
        var pairs: [Pair] = []
        var index = text.startIndex
        while index < text.endIndex {
            if text[index] == " " {
                index = text.index(after: index)
                continue
            }
            if let number = readAmount(in: text, from: index) {
                let cursor = skipSpaces(in: text, from: number.end)
                if let unit = readUnit(in: text, from: cursor) {
                    pairs.append(Pair(amount: number.value, unit: unit.unit, range: index..<unit.end))
                    index = unit.end
                    continue
                }
            }
            index = skipToken(in: text, from: index)
        }
        return pairs
    }

    private static func leftoverTokens(in text: String, pairs: [Pair]) -> [String] {
        var covered = Array(repeating: false, count: text.count)
        let chars = Array(text)
        for pair in pairs {
            let start = text.distance(from: text.startIndex, to: pair.range.lowerBound)
            let end = text.distance(from: text.startIndex, to: pair.range.upperBound)
            for i in start..<end {
                covered[i] = true
            }
        }
        var leftover: [String] = []
        var current = ""
        for (i, ch) in chars.enumerated() {
            if covered[i] || ch == " " {
                if !current.isEmpty {
                    leftover.append(current)
                    current = ""
                }
                continue
            }
            current.append(ch)
        }
        if !current.isEmpty { leftover.append(current) }
        return leftover
    }

    private static func readAmount(in text: String, from start: String.Index) -> (value: Double, end: String.Index)? {
        if let word = readWordAmount(in: text, from: start) {
            return word
        }
        var index = start
        var sawDigit = false
        var sawDot = false
        while index < text.endIndex {
            let ch = text[index]
            if ch >= "0" && ch <= "9" {
                sawDigit = true
                index = text.index(after: index)
                continue
            }
            if ch == ".", !sawDot {
                sawDot = true
                index = text.index(after: index)
                continue
            }
            break
        }
        guard sawDigit, let value = Double(text[start..<index]) else { return nil }
        return (value, index)
    }

    private static func readWordAmount(in text: String, from start: String.Index) -> (value: Double, end: String.Index)? {
        let words: [(String, Double)] = [
            ("half", 0.5),
            ("halb", 0.5),
            ("eine", 1),
            ("one", 1),
            ("ein", 1),
        ]
        for (word, value) in words {
            if let end = matchWord(word, in: text, from: start) {
                return (value, end)
            }
        }
        return nil
    }

    private static func readUnit(in text: String, from start: String.Index) -> (unit: DoseUnit, end: String.Index)? {
        let aliases: [(String, DoseUnit)] = [
            ("sprühstoss", .spray),
            ("capsules", .capsule),
            ("capsule", .capsule),
            ("tablets", .tablet),
            ("tabletten", .tablet),
            ("tablette", .tablet),
            ("tablet", .tablet),
            ("pflaster", .patch),
            ("patches", .patch),
            ("patch", .patch),
            ("kapseln", .capsule),
            ("kapsel", .capsule),
            ("tropfen", .drop),
            ("drops", .drop),
            ("drop", .drop),
            ("sachets", .sachet),
            ("sachet", .sachet),
            ("beutel", .sachet),
            ("sprays", .spray),
            ("spray", .spray),
            ("pumps", .pump),
            ("pump", .pump),
            ("ringe", .ring),
            ("rings", .ring),
            ("ring", .ring),
            ("hübe", .pump),
            ("hub", .pump),
            ("mcg", .mcg),
            ("i.e", .iu),
            ("iu", .iu),
            ("mg", .mg),
            ("ml", .ml),
            ("g", .g),
        ]
        for (alias, unit) in aliases {
            if let end = matchUnit(alias, in: text, from: start) {
                return (unit, end)
            }
        }
        return nil
    }

    private static func matchWord(_ word: String, in text: String, from start: String.Index) -> String.Index? {
        guard start < text.endIndex else { return nil }
        guard text[start...].hasPrefix(word) else { return nil }
        let end = text.index(start, offsetBy: word.count)
        if end < text.endIndex {
            let next = text[end]
            if next.isLetter || (next >= "0" && next <= "9") {
                return nil
            }
        }
        if start > text.startIndex {
            let prev = text[text.index(before: start)]
            if prev.isLetter || (prev >= "0" && prev <= "9") {
                return nil
            }
        }
        return end
    }

    private static func matchUnit(_ word: String, in text: String, from start: String.Index) -> String.Index? {
        guard start < text.endIndex else { return nil }
        guard text[start...].hasPrefix(word) else { return nil }
        let end = text.index(start, offsetBy: word.count)
        if end < text.endIndex {
            let next = text[end]
            if next.isLetter || (next >= "0" && next <= "9") {
                return nil
            }
        }
        if start > text.startIndex {
            let prev = text[text.index(before: start)]
            if prev.isLetter {
                return nil
            }
        }
        return end
    }

    private static func skipSpaces(in text: String, from start: String.Index) -> String.Index {
        var index = start
        while index < text.endIndex, text[index] == " " {
            index = text.index(after: index)
        }
        return index
    }

    private static func skipToken(in text: String, from start: String.Index) -> String.Index {
        var index = start
        while index < text.endIndex, text[index] != " " {
            index = text.index(after: index)
        }
        return index
    }
}
