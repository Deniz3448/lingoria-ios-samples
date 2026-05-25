//
//  Colors.swift
//  Lingoria — code sample
//
//  Design-token palette. App is pinned to light mode (the palette is not
//  dark-adaptive by design — the warm cream + amber + gold theme reads
//  poorly inverted), so there are no -dark variants.
//

import SwiftUI

extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: .alphanumerics.inverted)
        var v: UInt64 = 0
        Scanner(string: h).scanHexInt64(&v)
        let r = Double((v >> 16) & 0xFF) / 255
        let g = Double((v >> 8) & 0xFF) / 255
        let b = Double(v & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}

enum Palette {
    static let bgCanvas    = Color(hex: "FAF7F0")
    static let bgElevated  = Color(hex: "FFFFFF")
    static let bgMuted     = Color(hex: "F0E9DC")

    static let inkPrimary  = Color(hex: "0B1929")
    static let inkBody     = Color(hex: "1F2937")
    static let inkSubtle   = Color(hex: "4B5563")
    static let inkFaint    = Color(hex: "94A3B8")

    static let amber500    = Color(hex: "F4A261")
    static let amber300    = Color(hex: "F8C690")
    static let amber700    = Color(hex: "D17F3D")

    static let gold500     = Color(hex: "D4AF37")
    static let gold300     = Color(hex: "E4C76A")
    static let gold700     = Color(hex: "A88826")

    static let success     = Color(hex: "2A9D8F")
    static let warning     = Color(hex: "E9C46A")
    static let error       = Color(hex: "E76F51")

    static let streakFlame     = Color(hex: "F4A261")
    static let streakLegendary = Color(hex: "D4AF37")
    static let streakMythic    = Color(hex: "38BDF8")
}
