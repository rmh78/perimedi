enum TrendsStrings {
    static let table: [AppLanguage: [String: String]] = [
        .en: en,
        .de: de,
    ]

    static let en: [String: String] = [
        "trends.needCyclesTitle": "Need more cycles",
        "trends.needCycles": "Trends needs at least two logged cycles. Log a period on Cycle, then come back.",
        "trends.noScoresTitle": "No scores yet",
        "trends.noScores": "No symptom scores in these cycles yet.",
        "trends.axis": "Bar height = Strength 1–4",
        "trends.dayOne": "Day 1",
        "trends.dayBadge": "Day {{day}}",
        "trends.markKey": "Dose or schedule change",
        "trends.cycles.one": "1 cycle",
        "trends.cycles.many": "{{count}} cycles",
        "trends.change": "Choose Symptoms",
        "trends.sheet": "Show on chart",
        "trends.detail": "{{name}} · {{start}} · day {{day}} · strength {{strength}}",
        "trends.detail.gap": "{{name}} · {{start}} · day {{day}}",
        "trends.tick.dose": "Dose change on {{date}}: {{name}}, {{value}}. Context only, not a cause.",
        "trends.tick.schedule": "Schedule change on {{date}}: {{name}}, {{value}}. Context only, not a cause.",
    ]

    static let de: [String: String] = [
        "trends.needCyclesTitle": "Mehr Zyklen nötig",
        "trends.needCycles": "Verlauf braucht mindestens zwei erfasste Zyklen. Trag eine Periode unter Zyklus ein, dann komm zurück.",
        "trends.noScoresTitle": "Noch keine Werte",
        "trends.noScores": "Noch keine Symptomwerte in diesen Zyklen.",
        "trends.axis": "Balkenhöhe = Stärke 1 bis 4",
        "trends.dayOne": "Tag 1",
        "trends.dayBadge": "Tag {{day}}",
        "trends.markKey": "Dosis- oder Schemawechsel",
        "trends.cycles.one": "1 Zyklus",
        "trends.cycles.many": "{{count}} Zyklen",
        "trends.change": "Symptome wählen",
        "trends.sheet": "Im Diagramm zeigen",
        "trends.detail": "{{name}} · {{start}} · Tag {{day}} · Stärke {{strength}}",
        "trends.detail.gap": "{{name}} · {{start}} · Tag {{day}}",
        "trends.tick.dose": "Dosiswechsel am {{date}}: {{name}}, {{value}}. Nur Kontext, keine Ursache.",
        "trends.tick.schedule": "Schemawechsel am {{date}}: {{name}}, {{value}}. Nur Kontext, keine Ursache.",
    ]
}
