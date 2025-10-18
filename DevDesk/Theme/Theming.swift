import SwiftUI
import AppKit

enum ThemeStyle: String, CaseIterable, Identifiable { case plain, hybrid, glass; var id: String { rawValue } }

struct ThemedBackground<Content: View>: View {
    @AppStorage("themeStyle") private var style: String = ThemeStyle.hybrid.rawValue
    let content: Content
    init(@ViewBuilder _ content: () -> Content) { self.content = content() }
    var body: some View {
        switch ThemeStyle(rawValue: effectiveStyle()) ?? .hybrid {
        case .plain:
            content
        case .hybrid:
            content.background(.regularMaterial)
        case .glass:
            content.background(.ultraThinMaterial)
        }
    }

    private func effectiveStyle() -> String {
        if NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency { return ThemeStyle.plain.rawValue }
        return style
    }
}

struct GlassCard<Content: View>: View {
    @AppStorage("themeStyle") private var style: String = ThemeStyle.hybrid.rawValue
    @AppStorage("glassIntensity") private var intensity: Double = 0.8
    let content: Content
    init(@ViewBuilder _ content: () -> Content) { self.content = content() }
    var body: some View {
        let resolved = ThemeStyle(rawValue: style) ?? .hybrid
        let mat: Material = (resolved == .glass) ? .ultraThinMaterial : .thinMaterial
        content
            .padding(12)
            .background(mat.opacity(intensity))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.08)))
            .shadow(color: .black.opacity(0.25), radius: 12, y: 8)
    }
}

private struct GlassCardModifier: ViewModifier {
    func body(content: Content) -> some View { GlassCard { content } }
}

extension View {
    func glassCard() -> some View { modifier(GlassCardModifier()) }
}


