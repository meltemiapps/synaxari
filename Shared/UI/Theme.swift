// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import ImageIO
import SwiftUI
import SynaxariCore

extension Color {
    init(hex: UInt32) { self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255) }
    static let soft = Color.white.opacity(0.86)
}
extension ThemeID {
    var light: Color { Color(hex: colors.light) }
    var middle: Color { Color(hex: colors.middle) }
    var deep: Color { Color(hex: colors.deep) }
    var accent: Color { Color(hex: colors.accent) }
    var gradient: LinearGradient { LinearGradient(colors: [light, middle, deep], startPoint: .topLeading, endPoint: .bottomTrailing) }
    var rim: LinearGradient { LinearGradient(colors: [.white.opacity(0.65), .white.opacity(0.10), accent.opacity(0.35), .white.opacity(0.30)], startPoint: .topLeading, endPoint: .bottomTrailing) }
}
extension EnvironmentValues { @Entry var look: ThemeID = .aegean }

/// Water, stone or forest light in the colours of a place, with waves at the foot. It stands still, so it costs no battery.
struct PlaceBackground: View {
    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceTransparency) private var plain
    var body: some View {
        ZStack(alignment: .bottom) {
            if plain { look.middle } else {
                look.gradient
                RadialGradient(colors: [look.accent.opacity(0.20), .clear], center: .topTrailing, startRadius: 0, endRadius: 420)
                Canvas { g, s in
                    for i in 0..<3 {
                        let y = s.height * (0.80 + 0.07 * Double(i)), h = s.height * 0.022, phase = Double(i) * 1.9
                        var p = Path(); p.move(to: CGPoint(x: 0, y: s.height)); p.addLine(to: CGPoint(x: 0, y: y))
                        for x in stride(from: 0, through: s.width + 8, by: 8) { p.addLine(to: CGPoint(x: x, y: y + sin(x / s.width * 2 * .pi * 1.3 + phase) * h)) }
                        p.addLine(to: CGPoint(x: s.width + 8, y: s.height)); p.closeSubpath()
                        g.fill(p, with: .color(look.deep.opacity(0.28)))
                    }
                }
            }
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}

/// A pane of glass: system Liquid Glass from version 26, a frosted material before that, a solid colour when the person asks for less transparency or more contrast.
struct GlassCard: ViewModifier {
    var padding: CGFloat = 16
    var radius: CGFloat = 26
    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceTransparency) private var solid
    @Environment(\.colorSchemeContrast) private var contrast
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let inner = content.padding(padding).frame(maxWidth: .infinity, alignment: .leading)
        Group {
            if solid || contrast == .increased { inner.background(look.deep, in: shape) }
            else if #available(iOS 26, watchOS 26, *) { inner.glassEffect(.regular.tint(look.deep.opacity(0.5)), in: shape) }
            else { inner.background { shape.fill(.ultraThinMaterial).overlay { shape.fill(look.deep.opacity(0.5)) } } }
        }
        .overlay { shape.strokeBorder(look.rim, lineWidth: 0.8).allowsHitTesting(false) }
    }
}
extension View {
    func glassCard(padding: CGFloat = 16, radius: CGFloat = 26) -> some View { modifier(GlassCard(padding: padding, radius: radius)) }
}

/// The cross, book and wave of the app icon.
struct LogoView: View {
    var size: CGFloat = 40
    var body: some View {
        Image(size > 56 ? "Logo" : "LogoSmall").resizable().scaledToFit().frame(width: size, height: size)
            .clipShape(.rect(cornerRadius: size * 0.225, style: .continuous)).accessibilityHidden(true)
    }
}

/// Stands in for a picture: a gold halo with the sign of the saint's calling. It never pretends to be a portrait.
/// The saint's artwork in its glass tile when the app has one, otherwise the gold medallion.
struct SaintBadge: View {
    let saint: Saint?
    let symbol: String
    var size: CGFloat = 52
    var body: some View {
        if let url = saint?.art, let image = Thumbnail.make(url, pixels: Int(size * 3)) {
            Image(decorative: image, scale: 1).resizable().scaledToFill().frame(width: size, height: size)
                .clipShape(.rect(cornerRadius: size * 0.2, style: .continuous)).accessibilityHidden(true)
        } else {
            Medallion(symbol: symbol, size: size)
        }
    }
}
/// Small, memory-friendly copies for lists, widgets and the Watch.
enum Thumbnail {
    static func make(_ url: URL, pixels: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: pixels, kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
    }
}

struct Medallion: View {
    let symbol: String
    var size: CGFloat = 52
    @Environment(\.look) private var look
    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [look.light, look.deep], center: .top, startRadius: 0, endRadius: size))
            Circle().strokeBorder(look.accent, lineWidth: max(1.5, size * 0.035))
            Circle().strokeBorder(look.accent.opacity(0.4), lineWidth: 1).padding(size * 0.08)
            Image(systemName: symbol).font(.system(size: size * 0.36, weight: .medium)).foregroundStyle(look.accent)
        }
        .frame(width: size, height: size).accessibilityHidden(true)
    }
}
