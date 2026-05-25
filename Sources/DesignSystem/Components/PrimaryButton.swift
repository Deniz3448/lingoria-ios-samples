//
//  PrimaryButton.swift
//  Lingoria — code sample
//
//  Reusable CTA button with four visual styles and a built-in pressed
//  scale-down. Haptic on tap goes through `FeedbackKit` so the global
//  Settings toggle can disable it. Relies on the design-system tokens
//  (Spacing, AppFont, Radius, Palette, `appShadow` view modifier).
//

import SwiftUI

struct PrimaryButton: View {
    enum Style { case dark, amber, gold, ghost }

    let title: String
    var style: Style = .dark
    var icon: String? = nil
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            FeedbackKit.impact(.light)
            action()
        }) {
            HStack(spacing: Spacing.xs) {
                Text(title).font(AppFont.bodyBold())
                if let icon { Image(systemName: icon) }
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(foreground)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: Radius.xl, style: .continuous))
            .appShadow(style == .ghost ? .subtle : .md)
            .scaleEffect(isPressed ? 0.97 : 1)
            .animation(.snappy, value: isPressed)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }

    private var background: Color {
        switch style {
        case .dark:   return Palette.inkPrimary
        case .amber:  return Palette.amber500
        case .gold:   return Palette.gold500
        case .ghost:  return Palette.bgElevated
        }
    }

    private var foreground: Color {
        switch style {
        case .dark:   return Palette.bgCanvas
        case .amber:  return Palette.inkPrimary
        case .gold:   return Palette.inkPrimary
        case .ghost:  return Palette.inkSubtle
        }
    }
}
