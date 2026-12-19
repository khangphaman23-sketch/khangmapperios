import SwiftUI

struct AppSettings: Codable {
    var profile = "Default"
    var profiles = ["Default", "Rush", "Balanced"]
    var graphics = "BALANCED"
    var sensitivity = 50.0
    var selectedKey = ""
    var bindings: [String: String] = [
        "Nhảy": "SPACE", "Chạy": "SHIFT", "Nạp đạn": "R",
        "Tương tác": "F", "Bắn": "LMB", "Ngắm": "RMB"
    ]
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
