//
//  WeaknessAggregator.swift
//  Lingoria — code sample
//
//  Pure function over the user's WordStat history → top-N weakest words
//  and weakest CEFR bands. Drives the Practice Hub's "you should review
//  these" suggestions. Cached for 24 h so the user sees stable picks
//  across a day's sessions; regenerated on the next foreground after
//  midnight.
//
//  Pattern this demonstrates:
//    - Plain enum + pure static methods (no side effects, milliseconds
//      for the realistic 2 000-word-stat upper bound).
//    - Composite weakness score: miss-rate × recency-decay × CEFR-
//      difficulty × error-count cap. The cap is the important bit — one
//      pathological word with 50 attempts shouldn't drown the top-5.
//    - Per-band aggregation when per-chapter mapping is loose: gives the
//      UI a meaningful "topic" breakdown without a perfect schema.
//
//  Internal dependency: `VocabularyContent.all` resolves a word id back to
//  its CEFR level and translation. In the production app that's a static
//  curated catalog; in this sample it would be a protocol-supplied lookup.
//

import Foundation

/// Top-N weakest items snapshot — the data behind the Practice Hub.
struct WeaknessSnapshot: Codable, Equatable {
    var weakWords: [WeakWordEntry]
    var weakChapters: [WeakChapterEntry]
    var computedAt: Date

    /// Stale after 24 h — next foreground recomputes.
    func isFresh(now: Date = Date()) -> Bool {
        now.timeIntervalSince(computedAt) < 24 * 3600
    }
}

/// One weak vocabulary entry. Display columns are pre-resolved so the UI
/// can render without a second VocabularyContent lookup.
struct WeakWordEntry: Codable, Equatable, Identifiable {
    let id: String          // matches VocabularyEntry.id
    let english: String
    let turkish: String?
    let errorCount: Int     // total wrong answers ever
    let attempts: Int       // total attempts ever
    let lastSeenAt: Date?
    let weaknessScore: Double
}

/// One weak CEFR band — "topics you struggled with". Lower accuracy = weaker.
struct WeakChapterEntry: Codable, Equatable, Identifiable {
    let id: String          // "band_<CEFRLevel.rawValue>"
    let titleTR: String
    let titleEN: String
    let accuracy: Double    // 0...1
    let mistakeCount: Int
}

enum WeaknessAggregator {

    /// Build the top-5 weakest words + top-3 weakest CEFR bands from the
    /// current local state.
    @MainActor
    static func compute(from appState: AppState, now: Date = Date()) -> WeaknessSnapshot {
        let weakWords = computeWeakWords(stats: appState.wordStats, now: now)
        let weakChapters = computeWeakChapters(appState: appState)
        return WeaknessSnapshot(
            weakWords: weakWords,
            weakChapters: weakChapters,
            computedAt: now
        )
    }

    private static func computeWeakWords(stats: [String: WordStat], now: Date) -> [WeakWordEntry] {
        // ANY wrong answer counts as a weakness signal. Earlier we required
        // 2+ attempts before surfacing a word — that meant a user who only
        // saw a word once (and got it wrong) silently got NO suggestions,
        // even though they CLEARLY need to practice that word. Single-shot
        // wrong is the most actionable signal we have early on.
        let candidates = stats.compactMap { (id, stat) -> WeakWordEntry? in
            guard stat.attempts >= 1 else { return nil }
            guard let vocab = VocabularyContent.all.first(where: { $0.id == id }) else { return nil }
            let errors = stat.attempts - stat.correct
            guard errors >= 1 else { return nil }
            let score = weaknessScore(stat: stat, vocab: vocab, now: now)
            return WeakWordEntry(
                id: id,
                english: vocab.english,
                turkish: vocab.turkish,
                errorCount: errors,
                attempts: stat.attempts,
                lastSeenAt: stat.lastSeenAt,
                weaknessScore: score
            )
        }
        return candidates
            .sorted { $0.weaknessScore > $1.weaknessScore }
            .prefix(5)
            .map { $0 }
    }

    /// Composite weakness score. Bound to roughly [0, 2.0].
    private static func weaknessScore(stat: WordStat, vocab: VocabularyEntry, now: Date) -> Double {
        let errors = max(0, stat.attempts - stat.correct)
        guard stat.attempts > 0 else { return 0 }
        let missRate = Double(errors) / Double(stat.attempts)

        // Recency: more weight to recent mistakes (half-life 7 days). If
        // we've never seen the word, treat as far past so it falls off
        // the top list naturally.
        let daysSince: Double = {
            guard let last = stat.lastSeenAt else { return 30 }
            return now.timeIntervalSince(last) / 86400.0
        }()
        let recencyWeight = exp(-daysSince / 7.0)

        // CEFR difficulty bonus: a B2 word the user is missing is worth
        // more attention than a frequently-missed A1 word (advanced
        // vocabulary is genuinely harder). Bounded so an exotic C2 item
        // doesn't dominate the entire top-5.
        let difficultyWeight = 1.0 + Double(vocab.level.rawValue) * 0.12

        // Cap errors at 12 so one pathological word can't drown the list.
        return missRate * recencyWeight * difficultyWeight * Double(min(errors, 12))
    }

    /// Per-CEFR-band weakness. Aggregates WordStat misses by the vocab's
    /// CEFR level and surfaces the bands the user struggles with the most.
    @MainActor
    private static func computeWeakChapters(appState: AppState) -> [WeakChapterEntry] {
        var bandAttempts: [CEFRLevel: Int] = [:]
        var bandCorrect:  [CEFRLevel: Int] = [:]
        for (id, stat) in appState.wordStats where stat.attempts > 0 {
            guard let vocab = VocabularyContent.all.first(where: { $0.id == id }) else { continue }
            bandAttempts[vocab.level, default: 0] += stat.attempts
            bandCorrect[vocab.level, default: 0]  += stat.correct
        }
        // Surface a band as soon as we have ≥3 attempts and accuracy <0.9
        // ("polish opportunity" includes 85%+).
        let entries: [WeakChapterEntry] = CEFRLevel.allCases.compactMap { level in
            let attempts = bandAttempts[level] ?? 0
            let correct  = bandCorrect[level]  ?? 0
            guard attempts >= 3 else { return nil }
            let acc = Double(correct) / Double(attempts)
            guard acc < 0.9 else { return nil }
            return WeakChapterEntry(
                id: "band_\(level.rawValue)",
                titleTR: "\(level.code) seviye kelimeleri",
                titleEN: "\(level.code) vocabulary",
                accuracy: acc,
                mistakeCount: attempts - correct
            )
        }
        return entries.sorted { $0.accuracy < $1.accuracy }.prefix(3).map { $0 }
    }
}
