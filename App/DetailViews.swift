// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import AVKit
import MapKit
import SwiftUI
import SynaxariCore

struct SaintView: View {
    let saint: Saint
    var body: some View {
        let seed = Seed.shared, style = Settings.shared.style, lang = Lang.shared.code, local = seed.celebrations(of: saint)
        let next = saint.feasts.compactMap { f in f.date.next(from: Clock.today, style: style).map { Event(day: $0, item: .saint(saint, f)) } } // main feast first, as the Synaxaristis lists it
        Page(look: Settings.shared.look(for: saint)) {
            VStack(spacing: 12) {
                Gallery(saint: saint)
                Text(Texts.name(saint)).font(.system(.largeTitle, design: .serif).weight(.semibold)).multilineTextAlignment(.center).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader).accessibilityIdentifier("saint-name")
                Text("\(Texts.kind(saint.kind)) · \(Texts.century(saint.century))").font(.subheadline).foregroundStyle(Color.soft).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 10) {
                Heading(L("When"))
                ForEach(next) { e in if case .saint(_, let f) = e.item { Fact(title: Texts.feast(f.kind), value: Texts.long(e.day), note: f.date.isMovable ? L("The date depends on Pascha") : nil) } }
            }
            .glassCard()
            VStack(alignment: .leading, spacing: 10) {
                Heading(L("Life and story"))
                if !Languages.content.contains(lang) { Text(L("The story is available in Greek and English.")).font(.footnote).foregroundStyle(Color.soft).accessibilityIdentifier("content-language") }
                ForEach(saint.story(lang), id: \.self) { Text($0).lineSpacing(4).textSelection(.enabled) }
            }
            .glassCard().accessibilityElement(children: .contain).accessibilityIdentifier("story")
            if !saint.places.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Heading(L("Places"))
                    ForEach(saint.places, id: \.self) { l in
                        if let p = seed.place(l.place) { NavigationLink(value: Route.place(p.id)) { Row(symbol: "mappin.and.ellipse", title: Texts.name(p), detail: "\(Lang.shared.country(p.country)) · \(Texts.role(l.role))") }.buttonStyle(.plain).accessibilityIdentifier("place-\(p.id)") }
                    }
                }
                .glassCard()
            }
            if !local.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Heading(L("Where it is celebrated"))
                    ForEach(local) { c in if let d = c.date.next(from: Clock.today) { EventRow(event: Event(day: d, item: .celebration(c)), showsDay: true) } }
                }
                .glassCard()
            }
            if !saint.links.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Heading(L("Linked saints"))
                    ForEach(saint.links, id: \.self) { l in
                        if let s = seed.saint(l.saint) { NavigationLink(value: Route.saint(s.id)) { Row(symbol: Texts.symbol(s.kind), saint: s, title: Texts.name(s), detail: Texts.relation(l.relation)) }.buttonStyle(.plain).accessibilityIdentifier("link-\(s.id)") }
                    }
                }
                .glassCard()
            }
            if !saint.nameDays(lang).isEmpty { VStack(alignment: .leading, spacing: 8) { Heading(L("Name days")); Text(saint.nameDays(lang).joined(separator: ", ")) }.glassCard() }
            Sources(links: saint.sources, pending: saint.review == "pending")
        }
        .navigationTitle(Texts.name(saint)).navigationBarTitleDisplayMode(.inline)
        .toolbar { ShareLink(item: ([Texts.name(saint)] + next.prefix(1).map { Texts.long($0.day) } + saint.story(lang)).joined(separator: "\n\n")).accessibilityIdentifier("share") }
    }
}

private struct Fact: View {
    let title: String
    let value: String
    var note: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 2) { Text(title).font(.subheadline).foregroundStyle(Color.soft); Text(value).font(.headline); if let note { Text(note).font(.caption).foregroundStyle(Color.soft) } }
            .accessibilityElement(children: .combine)
    }
}

/// Pictures and films that ship with the app, each with its author and licence. Online ones are only offered as a link.
private struct Gallery: View {
    let saint: Saint
    @Environment(\.look) private var look
    var body: some View {
        VStack(spacing: 10) {
            let shown = saint.media.filter { if case .bundled = $0.availability { true } else { false } }
            if shown.isEmpty {
                Medallion(symbol: Texts.symbol(saint.kind), size: 150)
                if !saint.media.contains(where: { $0.type != .video }) { Text(L("No licensed picture yet")).font(.caption).foregroundStyle(Color.soft).accessibilityIdentifier("no-picture") }
            }
            ForEach(shown, id: \.self) { m in
                if case .bundled(let url) = m.availability {
                    switch m.type {
                    case .photo: if let i = UIImage(contentsOfFile: url.path(percentEncoded: false)) { Image(uiImage: i).resizable().scaledToFit().frame(maxHeight: 380).clipShape(.rect(cornerRadius: 22, style: .continuous)).overlay { RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(look.rim) }.accessibilityLabel(Texts.name(saint)) }
                    case .video: Film(url: url)
                    case .art: if let i = UIImage(contentsOfFile: url.path(percentEncoded: false)) { Image(uiImage: i).resizable().scaledToFit().frame(width: 300, height: 300).clipShape(.rect(cornerRadius: 60, style: .continuous)).shadow(color: .black.opacity(0.3), radius: 14, y: 6).accessibilityLabel(Texts.name(saint)).accessibilityIdentifier("saint-art") }
                    }
                    if m.type == .art { Text(L("Artistic depiction, not a historical icon")).font(.caption).foregroundStyle(Color.soft).multilineTextAlignment(.center).accessibilityIdentifier("art-note") }
                    else { Text("\(m.credit) · \(m.licence)").font(.caption2).foregroundStyle(Color.soft) }
                }
            }
            ForEach(saint.media, id: \.self) { m in
                if case .online(let url) = m.availability { Link(destination: url) { Label(m.type == .video ? L("Film on the web") : L("Picture on the web"), systemImage: m.type == .video ? "play.rectangle" : "photo") }.buttonStyle(.bordered) }
            }
        }
    }
}
private struct Film: View {
    @State private var player: AVPlayer
    init(url: URL) { _player = State(initialValue: AVPlayer(url: url)) }
    var body: some View { VideoPlayer(player: player).aspectRatio(16 / 9, contentMode: .fit).clipShape(.rect(cornerRadius: 22, style: .continuous)).onDisappear { player.pause() } }
}

struct Sources: View {
    let links: [String]
    var pending = false
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Heading(L("Sources"))
            ForEach(links, id: \.self) { s in if let u = URL(string: s) { Link(u.host() ?? s, destination: u).font(.subheadline) } }
            if pending { Text(L("Sample entry. It still needs a historical review.")).font(.footnote).foregroundStyle(Color.soft).accessibilityIdentifier("pending-review") }
        }
        .glassCard()
    }
}

struct PlaceView: View {
    let place: Place
    @State private var map = false
    var body: some View {
        let seed = Seed.shared, saints = seed.saints(at: place), local = seed.celebrations(at: place)
        Page(look: Settings.shared.look(at: place)) {
            VStack(alignment: .leading, spacing: 6) {
                Text(Texts.name(place)).font(.system(.largeTitle, design: .serif).weight(.semibold)).accessibilityAddTraits(.isHeader).accessibilityIdentifier("place-name")
                Text(Lang.shared.country(place.country)).foregroundStyle(Color.soft)
            }
            if map {
                Map(initialPosition: .region(MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 1.5, longitudeDelta: 1.5)))) { Marker(Texts.name(place), coordinate: coordinate) }
                    .frame(height: 280).clipShape(.rect(cornerRadius: 26, style: .continuous))
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Button { map = true } label: { Label(L("Show on Apple Maps"), systemImage: "map") }.buttonStyle(.bordered).accessibilityIdentifier("show-map")
                    Text(L("The map is the only part that uses the internet. Apple then receives the area you look at.")).font(.footnote).foregroundStyle(Color.soft)
                }
                .glassCard()
            }
            if !local.isEmpty {
                VStack(alignment: .leading, spacing: 14) { Heading(L("Local celebrations")); ForEach(local) { c in if let d = c.date.next(from: Clock.today) { EventRow(event: Event(day: d, item: .celebration(c)), showsDay: true) } } }.glassCard()
            }
            if !saints.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Heading(L("Saints"))
                    ForEach(saints) { s in NavigationLink(value: Route.saint(s.id)) { Row(symbol: Texts.symbol(s.kind), saint: s, title: Texts.name(s), detail: s.places.first { $0.place == place.id }.map { Texts.role($0.role) } ?? "") }.buttonStyle(.plain) }
                }
                .glassCard()
            }
        }
        .navigationTitle(Texts.name(place)).navigationBarTitleDisplayMode(.inline)
    }
    private var coordinate: CLLocationCoordinate2D { .init(latitude: place.latitude, longitude: place.longitude) }
}

struct CelebrationView: View {
    let celebration: Celebration
    var body: some View {
        let c = celebration, seed = Seed.shared, place = seed.place(c.place), saint = seed.saint(c.saint)
        Page(look: Settings.shared.look(for: saint, at: place)) {
            VStack(spacing: 12) {
                Medallion(symbol: Texts.symbol(c.kind), size: 110)
                Text(Texts.name(c)).font(.system(.title, design: .serif).weight(.semibold)).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader).accessibilityIdentifier("celebration-name")
                Text(Texts.kind(c.kind)).foregroundStyle(Color.soft)
            }
            .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 10) {
                if let d = c.date.next(from: Clock.today) { Fact(title: L("When"), value: Texts.long(d), note: c.date.isMovable ? L("The date depends on Pascha") : nil) }
                Fact(title: L("Where"), value: Texts.where_(c))
                if c.publicHoliday { Label(L("Public holiday"), systemImage: "checkmark.seal.fill").font(.headline) }
            }
            .glassCard()
            if let saint { NavigationLink(value: Route.saint(saint.id)) { Row(symbol: Texts.symbol(saint.kind), saint: saint, title: Texts.name(saint), detail: Texts.kind(saint.kind)).glassCard() }.buttonStyle(.plain) }
            if let place { NavigationLink(value: Route.place(place.id)) { Row(symbol: "mappin.and.ellipse", title: Texts.name(place), detail: Lang.shared.country(place.country)).glassCard() }.buttonStyle(.plain) }
            Sources(links: c.sources)
        }
        .navigationTitle(Texts.kind(c.kind)).navigationBarTitleDisplayMode(.inline)
    }
}
