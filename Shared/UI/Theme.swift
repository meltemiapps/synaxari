// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import ImageIO
import SwiftUI
import SynaxariCore

extension Color {
    init(hex: UInt32, opacity: Double = 1) { self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, opacity: opacity) }
    /// One colour by day and another by night.
    init(light: UInt32, dark: UInt32) {
        #if os(watchOS)
        self.init(hex: dark)
        #else
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
        #endif
    }
    /// Secondary text.
    static let soft = Sky.soft
}

/// Aegean Sky, as in the other Meltemi apps: a bright sky over a warm horizon by day, a deep blue night with gold by night.
/// Navy text on clear glass by day, light text by night. Every pair here keeps a contrast of at least 4.5:1 on its glass.
enum Sky {
    static let ink = Color(light: 0x12304B, dark: 0xF3F7FB)
    static let soft = Color(light: 0x3B526B, dark: 0xC6D5E4)
    /// Gold for text, headings and symbols.
    static let gold = Color(light: 0x7A5410, dark: 0xF2CF85)
    /// Text on the gold buttons.
    static let onGold = Color(hex: 0x3D2B07)
    static let goldFill = LinearGradient(colors: [Color(hex: 0xF7E7BC), Color(hex: 0xDDB869), Color(hex: 0xC99A45)], startPoint: .top, endPoint: .bottom)
    /// The edge of every pane of glass: light from the top left, a touch of gold at the bottom.
    static let rim = LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.25), Color(hex: 0xE8C77E, opacity: 0.55), .white.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let glassTint = Color(light: 0xFFFFFF, dark: 0x0C2445)
}

extension ThemeID {
    var light: Color { Color(hex: colors.light) }
    var middle: Color { Color(hex: colors.middle) }
    var deep: Color { Color(hex: colors.deep) }
    /// Gold, darker by day so that it reads on the bright sky.
    var accent: Color { Sky.gold }
    /// The warm band at the horizon takes the colour of the place.
    var horizon: Color { Color(hex: colors.accent) }
    /// The night sky of the Watch and of solid panes.
    var gradient: LinearGradient { LinearGradient(colors: [Color(hex: 0x081834), Color(hex: 0x123362), Color(hex: 0x2A4A78), horizon.opacity(0.55)], startPoint: .top, endPoint: .bottom) }
    var rim: LinearGradient { Sky.rim }
}
extension EnvironmentValues { @Entry var look: ThemeID = .aegean }

/// The sky behind every screen: blue above, soft clouds and a warm horizon in the colour of the place. By night, deep blue with a few stars.
/// It stands still, so it costs no battery.
struct PlaceBackground: View {
    @Environment(\.look) private var look
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var plain
    var body: some View {
        let night = scheme == .dark
        ZStack {
            if plain { night ? Color(hex: 0x0E2444) : Color(hex: 0xDCE9F3) } else {
                LinearGradient(stops: night
                               ? [.init(color: Color(hex: 0x061229), location: 0), .init(color: Color(hex: 0x0E2850), location: 0.45), .init(color: Color(hex: 0x23406B), location: 0.8), .init(color: look.horizon.opacity(0.45), location: 1)]
                               : [.init(color: Color(hex: 0x5C9BD0), location: 0), .init(color: Color(hex: 0x95C3E6), location: 0.38), .init(color: Color(hex: 0xD3E5F0), location: 0.72), .init(color: look.horizon.mix(with: .white, by: 0.35), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                // The sun, high on the right.
                RadialGradient(colors: [.white.opacity(night ? 0.10 : 0.55), Color(hex: 0xFFE7B0, opacity: night ? 0 : 0.18), .clear], center: UnitPoint(x: 0.85, y: 0.02), startRadius: 0, endRadius: 380)
                Canvas { g, s in
                    if night {
                        for i in 0..<46 {
                            let x = s.width * Self.unit(i, 1), y = s.height * 0.6 * Self.unit(i, 2), r = 0.6 + 1.1 * Self.unit(i, 3)
                            g.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.white.opacity(0.25 + 0.5 * Self.unit(i, 4))))
                        }
                    } else {
                        g.addFilter(.blur(radius: 22))
                        for (x, y, w, h, o) in [(-0.12, 0.30, 0.55, 0.07, 0.85), (0.02, 0.27, 0.32, 0.06, 0.7), (0.72, 0.21, 0.5, 0.06, 0.75), (0.86, 0.18, 0.3, 0.05, 0.6),
                                                (0.70, 0.70, 0.55, 0.07, 0.7), (-0.10, 0.82, 0.6, 0.08, 0.6), (0.55, 0.88, 0.7, 0.07, 0.55)] {
                            g.fill(Path(ellipseIn: CGRect(x: s.width * x, y: s.height * y, width: s.width * w, height: s.height * h)), with: .color(.white.opacity(o)))
                        }
                    }
                }
            }
        }
        .ignoresSafeArea().accessibilityHidden(true).allowsHitTesting(false)
    }
    /// The same scatter on every draw.
    private static func unit(_ i: Int, _ k: Int) -> Double { let v = sin(Double(i * 7919 + k * 104_729)) * 43_758.5453; return v - v.rounded(.down) }
}

/// A pane of glass: system Liquid Glass from version 26, a frosted material before that, a solid colour when the person asks for less transparency or more contrast.
struct GlassCard: ViewModifier {
    var padding: CGFloat = 16
    var radius: CGFloat = 26
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var solid
    @Environment(\.colorSchemeContrast) private var contrast
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous), night = scheme == .dark
        let inner = content.padding(padding).frame(maxWidth: .infinity, alignment: .leading)
        Group {
            if solid || contrast == .increased { inner.background(night ? Color(hex: 0x0C2445) : Color(hex: 0xF7FAFD), in: shape) }
            else if #available(iOS 26, watchOS 26, *) { inner.glassEffect(.regular.tint(Sky.glassTint.opacity(night ? 0.55 : 0.42)), in: shape) }
            else { inner.background { shape.fill(.ultraThinMaterial).overlay { shape.fill(Sky.glassTint.opacity(night ? 0.5 : 0.45)) } } }
        }
        .overlay { shape.strokeBorder(Sky.rim, lineWidth: 1).opacity(night ? 0.45 : 1).allowsHitTesting(false) }
        .shadow(color: Color(hex: 0x0B2A4A, opacity: night ? 0.3 : 0.10), radius: 14, y: 6)
    }
}
extension View {
    func glassCard(padding: CGFloat = 16, radius: CGFloat = 26) -> some View { modifier(GlassCard(padding: padding, radius: radius)) }
    /// A small round or capsule pane of glass for buttons and chips.
    @ViewBuilder func glassPill<S: Shape>(_ shape: S) -> some View {
        if #available(iOS 26, watchOS 26, *) { self.glassEffect(.regular.tint(Sky.glassTint.opacity(0.35)).interactive(), in: shape).overlay { shape.stroke(Sky.rim, lineWidth: 0.8).allowsHitTesting(false) } }
        else { self.background { shape.fill(.ultraThinMaterial).overlay { shape.fill(Sky.glassTint.opacity(0.4)) }.overlay { shape.stroke(Sky.rim, lineWidth: 0.8) } } }
    }
}

/// The gold capsule of the main action on a screen.
struct GoldButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(Sky.onGold)
            .padding(.horizontal, 18).padding(.vertical, 11)
            .background { Capsule().fill(Sky.goldFill).overlay { Capsule().strokeBorder(.white.opacity(0.7), lineWidth: 1) } }
            .shadow(color: Color(hex: 0x8A6418, opacity: 0.3), radius: 8, y: 3)
            .opacity(configuration.isPressed ? 0.8 : 1).scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

/// The cross, book and wave of the app icon.
struct LogoView: View {
    var size: CGFloat = 40
    var body: some View {
        Image(size > 56 ? "Logo" : "LogoSmall").resizable().scaledToFit().frame(width: size, height: size)
            .clipShape(.rect(cornerRadius: size * 0.225, style: .continuous)).accessibilityHidden(true)
    }
}

/// The saint's artwork in its glass tile when the app has one, otherwise the gold medallion. It never pretends to be a portrait.
struct SaintBadge: View {
    let saint: Saint?
    let symbol: String
    var size: CGFloat = 52
    var body: some View {
        if let url = saint?.art, let image = Thumbnail.make(url, pixels: Int(size * 3)) {
            Image(decorative: image, scale: 1).resizable().scaledToFill().frame(width: size, height: size)
                .clipShape(.rect(cornerRadius: size * 0.22, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: size * 0.22, style: .continuous).strokeBorder(Sky.rim, lineWidth: 1) }
                .accessibilityHidden(true)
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

/// A gold ring with the sign of a saint's calling, on glass.
struct Medallion: View {
    let symbol: String
    var size: CGFloat = 52
    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [.white.opacity(0.75), Color(hex: 0xF3E4C0, opacity: 0.55)], center: .top, startRadius: 0, endRadius: size))
            Circle().strokeBorder(Sky.goldFill, lineWidth: max(1.5, size * 0.04))
            Image(systemName: symbol).font(.system(size: size * 0.38, weight: .medium)).foregroundStyle(Color(hex: 0x7A5410))
        }
        .frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// An icon in a tall arch, as in an iconostasis, with a gold frame.
struct ArchIcon: View {
    let saint: Saint?
    var symbol = "cross.fill"
    var width: CGFloat = 132
    var body: some View {
        let shape = Capsule(style: .continuous), height = width * 1.38
        Group {
            if let url = saint?.art, let image = Thumbnail.make(url, pixels: Int(height * 3)) { Image(decorative: image, scale: 1).resizable().scaledToFill() }
            else { Medallion(symbol: symbol, size: width * 0.7).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(hex: 0xF6EBD0)) }
        }
        .frame(width: width, height: height).clipShape(shape)
        .overlay { shape.strokeBorder(Sky.goldFill, lineWidth: 4) }
        .overlay { shape.inset(by: 6).strokeBorder(.white.opacity(0.55), lineWidth: 1) }
        .shadow(color: Color(hex: 0x8A6418, opacity: 0.35), radius: 14, y: 6)
        .accessibilityHidden(true)
    }
}
