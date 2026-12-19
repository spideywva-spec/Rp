import SwiftUI

private enum MenuTab: String, CaseIterable, Identifiable {
    case aim = "Aim", casino = "Casino", player = "Player", visuals = "Visuals", misc = "Misc"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .aim: "scope"
        case .casino: "sparkles"
        case .player: "person.crop.circle"
        case .visuals: "eye"
        case .misc: "slider.horizontal.3"
        }
    }
}

private struct MenuFeature: Identifiable {
    let id: Int
    let title: String
    let detail: String
    let tab: MenuTab
    var enabled = false
}

struct FeatureMenuView: View {
    @State private var selectedTab: MenuTab = .aim
    @State private var search = ""
    @State private var enabled = Set<Int>()
    @State private var showMenu = true

    private let features: [MenuFeature] = [
        .init(id: 1, title: "Aim Assist UI", detail: "Aim helper toggle (demo)", tab: .aim),
        .init(id: 2, title: "FOV Circle", detail: "Configurable reticle circle", tab: .aim),
        .init(id: 3, title: "Crosshair", detail: "Custom center reticle", tab: .aim),
        .init(id: 4, title: "Target Marker", detail: "Visual target marker", tab: .aim),
        .init(id: 5, title: "Aim Smoothness", detail: "Smoothness setting", tab: .aim),
        .init(id: 6, title: "Aim Radius", detail: "Radius configuration", tab: .aim),
        .init(id: 7, title: "Aim Sensitivity", detail: "Sensitivity preset", tab: .aim),
        .init(id: 8, title: "Recoil Display", detail: "Recoil indicator UI", tab: .aim),
        .init(id: 9, title: "Hit Feedback", detail: "Hit feedback overlay", tab: .aim),
        .init(id: 10, title: "Aim Profile", detail: "Save current aim settings", tab: .aim),
        .init(id: 11, title: "Lucky Mode", detail: "Luck feature placeholder", tab: .casino),
        .init(id: 12, title: "Casino Stats", detail: "Session statistics panel", tab: .casino),
        .init(id: 13, title: "Bet Calculator", detail: "Calculate bet and payout", tab: .casino),
        .init(id: 14, title: "Win/Loss Tracker", detail: "Track outcomes manually", tab: .casino),
        .init(id: 15, title: "Session Limit", detail: "Set play-session limit", tab: .casino),
        .init(id: 16, title: "Risk Meter", detail: "Risk visualization", tab: .casino),
        .init(id: 17, title: "Payout Notes", detail: "Personal payout notes", tab: .casino),
        .init(id: 18, title: "Quick Calculator", detail: "Fast odds calculations", tab: .casino),
        .init(id: 19, title: "History View", detail: "Local session history UI", tab: .casino),
        .init(id: 20, title: "Casino Theme", detail: "Neon casino accent style", tab: .casino),
        .init(id: 21, title: "Player Info", detail: "Player status widget", tab: .player),
        .init(id: 22, title: "Health HUD", detail: "Health display layout", tab: .player),
        .init(id: 23, title: "Armor HUD", detail: "Armor display layout", tab: .player),
        .init(id: 24, title: "Money HUD", detail: "Money display layout", tab: .player),
        .init(id: 25, title: "Player Coordinates", detail: "Coordinate panel placeholder", tab: .player),
        .init(id: 26, title: "Speed Display", detail: "Vehicle speed widget", tab: .player),
        .init(id: 27, title: "Vehicle Status", detail: "Vehicle information panel", tab: .player),
        .init(id: 28, title: "Wanted Level", detail: "Wanted level display", tab: .player),
        .init(id: 29, title: "Player Tag", detail: "Custom local player tag", tab: .player),
        .init(id: 30, title: "HUD Scale", detail: "HUD size configuration", tab: .player),
        .init(id: 31, title: "ESP Overlay", detail: "ESP toggle placeholder", tab: .visuals),
        .init(id: 32, title: "Name Tags", detail: "Name-tag display setting", tab: .visuals),
        .init(id: 33, title: "Distance Labels", detail: "Distance label setting", tab: .visuals),
        .init(id: 34, title: "Vehicle Labels", detail: "Vehicle label setting", tab: .visuals),
        .init(id: 35, title: "Object Highlight", detail: "Highlight style placeholder", tab: .visuals),
        .init(id: 36, title: "Night Filter", detail: "Screen color filter", tab: .visuals),
        .init(id: 37, title: "Color Boost", detail: "Display saturation option", tab: .visuals),
        .init(id: 38, title: "Minimal HUD", detail: "Reduce overlay clutter", tab: .visuals),
        .init(id: 39, title: "Visual Preset", detail: "Save visual preferences", tab: .visuals),
        .init(id: 40, title: "Overlay Opacity", detail: "Overlay transparency", tab: .visuals),
        .init(id: 41, title: "Floating Button", detail: "Show/hide menu launcher", tab: .misc),
        .init(id: 42, title: "Menu Animation", detail: "Animated menu transition", tab: .misc),
        .init(id: 43, title: "Compact Layout", detail: "Compact feature list", tab: .misc),
        .init(id: 44, title: "Haptic Feedback", detail: "UI haptics setting", tab: .misc),
        .init(id: 45, title: "Sound Feedback", detail: "UI sound setting", tab: .misc),
        .init(id: 46, title: "Save Config", detail: "Save local menu state", tab: .misc),
        .init(id: 47, title: "Load Config", detail: "Load local menu state", tab: .misc),
        .init(id: 48, title: "Reset Menu", detail: "Reset all switches", tab: .misc),
        .init(id: 49, title: "Hide Menu", detail: "Collapse menu panel", tab: .misc),
        .init(id: 50, title: "About", detail: "Black Russia iOS menu build", tab: .misc)
    ]

    private var filtered: [MenuFeature] {
        features.filter { $0.tab == selectedTab && (search.isEmpty || $0.title.localizedCaseInsensitiveContains(search)) }
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.035, green: 0.045, blue: 0.09), Color(red: 0.08, green: 0.025, blue: 0.13)], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            VStack(spacing: 16) {
                header
                HStack(spacing: 8) {
                    ForEach(MenuTab.allCases) { tab in
                        Button { selectedTab = tab } label: {
                            VStack(spacing: 7) {
                                Image(systemName: tab.icon).font(.system(size: 17, weight: .semibold))
                                Text(tab.rawValue).font(.system(size: 11, weight: .bold))
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .foregroundStyle(selectedTab == tab ? .white : .gray)
                            .background(selectedTab == tab ? Color.purple.opacity(0.7) : Color.white.opacity(0.045))
                            .clipShape(RoundedRectangle(cornerRadius: 13))
                        }.buttonStyle(.plain)
                    }
                }
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.gray)
                    TextField("Search features", text: $search).foregroundStyle(.white)
                    Spacer()
                    Text("\(filtered.count) ITEMS").font(.system(size: 10, weight: .heavy, design: .monospaced)).foregroundStyle(.purple)
                }.padding(13).background(Color.white.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius: 12))
                ScrollView {
                    LazyVStack(spacing: 9) {
                        ForEach(filtered) { feature in
                            HStack(spacing: 12) {
                                RoundedRectangle(cornerRadius: 4).fill(enabled.contains(feature.id) ? Color.mint : Color.purple.opacity(0.6)).frame(width: 4, height: 38)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(feature.title).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                                    Text(feature.detail).font(.system(size: 11)).foregroundStyle(.gray)
                                }
                                Spacer()
                                Toggle("", isOn: Binding(get: { enabled.contains(feature.id) }, set: { value in
                                    if value { enabled.insert(feature.id) } else { enabled.remove(feature.id) }
                                })).labelsHidden().tint(.mint)
                            }.padding(13).background(Color.white.opacity(0.055)).clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                footer
            }.padding(18)
        }.preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Circle().fill(Color.mint).frame(width: 6, height: 6)
                    Text("BR • IOS MOD MENU").font(.system(size: 10, weight: .black, design: .monospaced)).tracking(2).foregroundStyle(.mint)
                }
                Text("BLACK RUSSIA").font(.system(size: 25, weight: .black, design: .rounded)).foregroundStyle(.white)
                Text("CONTROL CENTER  /  50 FEATURES").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(.gray)
            }
            Spacer()
            Button { showMenu.toggle() } label: {
                Image(systemName: "power").font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 44, height: 44).background(Color.pink.opacity(0.22)).clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    private var footer: some View {
        HStack {
            Text("ENABLED  \(enabled.count) / 50").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(.mint)
            Spacer()
            Button("RESET ALL") { enabled.removeAll() }.font(.system(size: 10, weight: .bold)).foregroundStyle(.pink)
        }.padding(.horizontal, 4)
    }
}
