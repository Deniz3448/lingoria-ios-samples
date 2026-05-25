//
//  Typography.swift
//  Lingoria — code sample
//
//  Type ramp. SwiftUI `.system(...)` keeps the user's accessibility size
//  intact while letting us pin the weight + design (rounded for numerics).
//

import SwiftUI

enum AppFont {
    static func hero()     -> Font { .system(size: 40, weight: .bold,     design: .default) }
    static func display()  -> Font { .system(size: 32, weight: .bold,     design: .default) }
    static func title1()   -> Font { .system(size: 28, weight: .semibold, design: .default) }
    static func title2()   -> Font { .system(size: 22, weight: .semibold, design: .default) }
    static func headline() -> Font { .system(size: 18, weight: .semibold, design: .default) }
    static func bodyLg()   -> Font { .system(size: 17, weight: .regular,  design: .default) }
    static func body()     -> Font { .system(size: 16, weight: .regular,  design: .default) }
    static func bodyBold() -> Font { .system(size: 16, weight: .semibold, design: .default) }
    static func callout()  -> Font { .system(size: 15, weight: .regular,  design: .default) }
    static func subhead()  -> Font { .system(size: 14, weight: .regular,  design: .default) }
    static func footnote() -> Font { .system(size: 13, weight: .regular,  design: .default) }
    static func caption()  -> Font { .system(size: 12, weight: .medium,   design: .default) }

    static func numberXL() -> Font { .system(size: 56, weight: .bold,     design: .rounded) }
    static func numberL()  -> Font { .system(size: 32, weight: .bold,     design: .rounded) }
    static func numberM()  -> Font { .system(size: 24, weight: .bold,     design: .rounded) }
}
