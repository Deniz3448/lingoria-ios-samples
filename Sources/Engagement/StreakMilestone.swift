//
//  StreakMilestone.swift
//  Lingoria — code sample
//
//  Tiered streak celebrations that fire a full-screen animation when the
//  user lands EXACTLY on the threshold day (7 / 30 / 100 / 365 / 1000).
//  Designed for premium feel — backdrops darken and saturate as tiers
//  escalate so the bird-transformation animation reads more dramatic.
//
//  Pattern this demonstrates:
//    - Domain-modelled enum with per-case copy, animation timing, colors
//      and reward weights — keeps the celebration view dumb.
//    - Bilingual title/subtitle resolved through a single helper, no
//      string literals in the UI layer.
//

import SwiftUI

enum StreakMilestoneTier {
    case spark7
    case forged30
    case crystal100
    case legend365
    case mythic1000

    /// Map a streak day count to a tier, nil if not a milestone day.
    static func tier(for streakDays: Int) -> StreakMilestoneTier? {
        switch streakDays {
        case 7:    return .spark7
        case 30:   return .forged30
        case 100:  return .crystal100
        case 365:  return .legend365
        case 1000: return .mythic1000
        default:   return nil
        }
    }

    var days: Int {
        switch self {
        case .spark7: 7
        case .forged30: 30
        case .crystal100: 100
        case .legend365: 365
        case .mythic1000: 1000
        }
    }

    var titleTR: String {
        switch self {
        case .spark7:     return "Alev"
        case .forged30:   return "Demir Gibi"
        case .crystal100: return "Kristal"
        case .legend365:  return "Efsane"
        case .mythic1000: return "Mit"
        }
    }
    var titleEN: String {
        switch self {
        case .spark7:     return "Spark"
        case .forged30:   return "Forged"
        case .crystal100: return "Crystal"
        case .legend365:  return "Legend"
        case .mythic1000: return "Mythic"
        }
    }
    func title(_ lang: AppLanguage) -> String { lang == .tr ? titleTR : titleEN }

    var subtitleTR: String {
        switch self {
        case .spark7:     return "Bir hafta · Sen artık alevsin"
        case .forged30:   return "Bir ay üst üste · İrade demir gibi"
        case .crystal100: return "100 gün · Disiplinin kristal kadar net"
        case .legend365:  return "Bir yıl · Adın tarihe yazıldı"
        case .mythic1000: return "Bin gün · Mitleşen kişi"
        }
    }
    var subtitleEN: String {
        switch self {
        case .spark7:     return "Seven days · You're a spark now"
        case .forged30:   return "Thirty days · Will of iron"
        case .crystal100: return "100 days · Discipline crystal clear"
        case .legend365:  return "One year · Your name in the books"
        case .mythic1000: return "A thousand days · Now myth"
        }
    }
    func subtitle(_ lang: AppLanguage) -> String { lang == .tr ? subtitleTR : subtitleEN }

    /// Animated backdrop gradient. Higher tiers darken at the edges and
    /// saturate at the center so the bird transformation reads more dramatic.
    var backdropColors: [Color] {
        switch self {
        case .spark7:
            return [Palette.amber500, Palette.gold500]
        case .forged30:
            return [Color(red: 0.55, green: 0.40, blue: 0.20),
                    Palette.amber500, Palette.gold500]
        case .crystal100:
            return [Color(red: 0.15, green: 0.45, blue: 0.65),
                    Color(red: 0.50, green: 0.75, blue: 0.95),
                    Palette.gold500]
        case .legend365:
            return [Color(red: 0.08, green: 0.06, blue: 0.30),
                    Color(red: 0.45, green: 0.20, blue: 0.65),
                    Palette.gold500]
        case .mythic1000:
            return [Color.black,
                    Color(red: 0.50, green: 0.10, blue: 0.10),
                    Palette.gold500]
        }
    }

    /// SF Symbol pinned above the bird — material upgrade per tier.
    var accessorySymbol: String? {
        switch self {
        case .spark7:     return nil
        case .forged30:   return "shield.fill"
        case .crystal100: return "diamond.fill"
        case .legend365:  return "crown.fill"
        case .mythic1000: return "infinity"
        }
    }

    /// How long the modal holds before auto-dismissing.
    var holdSeconds: Double {
        switch self {
        case .spark7: 2.0
        case .forged30: 2.4
        case .crystal100: 2.8
        case .legend365: 3.2
        case .mythic1000: 3.8
        }
    }

    /// Reward XP per tier (in addition to the milestone-tier freeze token).
    var rewardXP: Int {
        switch self {
        case .spark7: 50
        case .forged30: 200
        case .crystal100: 1000
        case .legend365: 5000
        case .mythic1000: 10000
        }
    }
}
