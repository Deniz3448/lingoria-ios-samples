//
//  StatePersistence.swift
//  Lingoria — code sample
//
//  Local persistence with a "previous good blob" backup. If the primary blob
//  fails to decode (failed migration, partial write, schema break), `load()`
//  falls back to the prior known-good snapshot instead of wiping the user's
//  progress. The backup slot is only updated when the prior primary still
//  decodes cleanly, so a corrupt primary can never overwrite a good backup.
//
//  Pattern this demonstrates:
//    - Defensive Codable migration: every key tolerates absence with a
//      sensible default, so adding a new field on the next release doesn't
//      break old saves.
//    - Backup fallback decoupled from the schema — no migration code paths,
//      just "is the bytes-blob decodable, yes/no".
//

import Foundation

/// Slim demo version of the real PersistedState. The production app's
/// PersistedState carries XP, streak, badges, completed-chapter ids, daily
/// quests, weakness snapshots, etc. — but the persistence pattern below is
/// identical at any scale.
struct PersistedState: Codable {
    var displayName: String          = "Sen"
    var preferredLanguage: AppLanguage = .tr
    var isSignedIn: Bool             = false
    var userId: String?              = nil
    var userEmail: String?           = nil

    var hasCompletedOnboarding: Bool = false

    var xp: Int                      = 0
    var streakDays: Int              = 0
    var totalStudyMinutes: Int       = 0
    var lastActiveDate: Date?        = nil
    var dailyGoalMinutes: Int        = 10

    var completedChapterIds: [String] = []
    var unlockedBadgeIds: [String]    = []
    var masteredWords: [String]       = []

    init() {}

    enum CodingKeys: String, CodingKey {
        case displayName, preferredLanguage
        case isSignedIn, userId, userEmail
        case hasCompletedOnboarding
        case xp, streakDays, totalStudyMinutes
        case lastActiveDate, dailyGoalMinutes
        case completedChapterIds, unlockedBadgeIds, masteredWords
    }

    /// Defensive decoder: every field falls back to a sensible default if
    /// the blob was written by an older app version. Lets us evolve the
    /// schema without ever invalidating a user's progress.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        displayName            = (try? c.decode(String.self, forKey: .displayName)) ?? "Sen"
        preferredLanguage      = (try? c.decode(AppLanguage.self, forKey: .preferredLanguage)) ?? .tr
        isSignedIn             = (try? c.decode(Bool.self, forKey: .isSignedIn)) ?? false
        userId                 =  try? c.decode(String.self, forKey: .userId)
        userEmail              =  try? c.decode(String.self, forKey: .userEmail)
        hasCompletedOnboarding = (try? c.decode(Bool.self, forKey: .hasCompletedOnboarding)) ?? false
        xp                     = (try? c.decode(Int.self,  forKey: .xp)) ?? 0
        streakDays             = (try? c.decode(Int.self,  forKey: .streakDays)) ?? 0
        totalStudyMinutes      = (try? c.decode(Int.self,  forKey: .totalStudyMinutes)) ?? 0
        lastActiveDate         =  try? c.decode(Date.self, forKey: .lastActiveDate)
        dailyGoalMinutes       = (try? c.decode(Int.self,  forKey: .dailyGoalMinutes)) ?? 10
        completedChapterIds    = (try? c.decode([String].self, forKey: .completedChapterIds)) ?? []
        unlockedBadgeIds       = (try? c.decode([String].self, forKey: .unlockedBadgeIds)) ?? []
        masteredWords          = (try? c.decode([String].self, forKey: .masteredWords)) ?? []
    }
}

enum StatePersistence {
    private static let key       = "lingoria.state.v1"
    private static let backupKey = "lingoria.state.v1.backup"

    /// Loads the persisted state. If the primary blob is corrupt (failed
    /// migration, partial write, schema break), falls back to the prior
    /// known-good backup. Returns nil only if BOTH copies are missing or
    /// unreadable — at which point the caller initializes from defaults.
    static func load() -> PersistedState? {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: key),
           let state = try? JSONDecoder().decode(PersistedState.self, from: data) {
            return state
        }
        // Primary failed — try the backup so a bad release doesn't wipe out
        // the user's progress on first launch after the regression.
        if let data = defaults.data(forKey: backupKey),
           let state = try? JSONDecoder().decode(PersistedState.self, from: data) {
            return state
        }
        return nil
    }

    /// Saves the new state. The previous blob is shuffled into the backup
    /// slot first so a single corrupted write can't lose more than the last
    /// 1-2 events — but ONLY when that prior blob still decodes cleanly, so
    /// a corrupt primary can never overwrite a known-good backup. Backup
    /// write skipped on the very first install (no prior blob).
    static func save(_ state: PersistedState) {
        let defaults = UserDefaults.standard
        if let prior = defaults.data(forKey: key),
           (try? JSONDecoder().decode(PersistedState.self, from: prior)) != nil {
            defaults.set(prior, forKey: backupKey)
        }
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
        UserDefaults.standard.removeObject(forKey: backupKey)
    }
}
