import SwiftUI

struct AppSettings: Codable {
    static let games = ["Free Fire", "PUBG Mobile", "CrossFire", "Counterflame"]

    static let defaultGameBindings: [String: [String: String]] = [
        "Free Fire": [
            "Tiến": "W", "Trái": "A", "Lùi": "S", "Phải": "D",
            "Nhảy": "SPACE", "Chạy": "SHIFT", "Ngồi": "C",
            "Nạp đạn": "R", "Tương tác": "F", "Bắn": "LMB", "Ngắm": "RMB"
        ],
        "PUBG Mobile": [
            "Tiến": "W", "Trái": "A", "Lùi": "S", "Phải": "D",
            "Nhảy": "SPACE", "Chạy": "SHIFT", "Ngồi": "C",
            "Nằm": "Z", "Nạp đạn": "R", "Tương tác": "F", "Bắn": "LMB", "Ngắm": "RMB"
        ],
        "CrossFire": [
            "Tiến": "W", "Trái": "A", "Lùi": "S", "Phải": "D",
            "Nhảy": "SPACE", "Ngồi": "CTRL", "Nạp đạn": "R",
            "Bắn": "LMB", "Ngắm": "RMB"
        ],
        "Counterflame": [
            "Tiến": "W", "Trái": "A", "Lùi": "S", "Phải": "D",
            "Nhảy": "SPACE", "Chạy": "SHIFT", "Nạp đạn": "R",
            "Tương tác": "F", "Bắn": "LMB", "Ngắm": "RMB"
        ]
    ]

    var selectedGame = "Free Fire"
    var profile = "Default"
    var profiles = ["Default", "Rush", "Balanced"]
    var profileBindings: [String: [String: [String: String]]] = [
        "Default": defaultGameBindings,
        "Rush": defaultGameBindings,
        "Balanced": defaultGameBindings
    ]
    var graphics = "BALANCED"
    var sensitivity = 50.0
    var selectedKey = ""

    // Bindings are stored separately for each profile and game.
    var bindings: [String: String] {
        get {
            profileBindings[profile]?[selectedGame]
                ?? Self.defaultGameBindings[selectedGame]
                ?? Self.defaultGameBindings["Free Fire"]!
        }
        set {
            if profileBindings[profile] == nil { profileBindings[profile] = [:] }
            profileBindings[profile]?[selectedGame] = newValue
        }
    }

    mutating func addProfile(_ name: String) {
        guard !profiles.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) else { return }
        profiles.append(name)
        profileBindings[name] = profileBindings[profile] ?? Self.defaultGameBindings
        profile = name
    }

    mutating func removeProfile(_ name: String) {
        guard name != "Default" else { return }
        profiles.removeAll { $0 == name }
        profileBindings.removeValue(forKey: name)
        if profile == name { profile = "Default" }
    }
}

final class AppStore: ObservableObject {
    static let actions = ["Nhảy", "Chạy", "Nạp đạn", "Tương tác", "Bắn", "Ngắm"]
    private let storageKey = "km_ios_v16"

    @Published var s: AppSettings { didSet { save() } }

    init() {
        if let d = UserDefaults.standard.data(forKey: storageKey),
           let v = try? JSONDecoder().decode(AppSettings.self, from: d) {
            s = v
        } else {
            s = AppSettings()
        }
    }

    private func save() {
        if let d = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(d, forKey: storageKey)
        }
    }

    func reset() { s = AppSettings() }
}

@main
struct KhangMapperApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
