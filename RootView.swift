import SwiftUI
import GameController

// MARK: - Theme
enum Theme {
    static let bg = Color(red: 0.03, green: 0.05, blue: 0.07)
    static let card = Color(red: 0.07, green: 0.12, blue: 0.16)
    static let line = Color(red: 0.12, green: 0.19, blue: 0.24)
    static let cyan = Color(red: 0.125, green: 0.85, blue: 0.91)
    static let muted = Color(red: 0.55, green: 0.64, blue: 0.68)
    static let green = Color(red: 0.33, green: 0.9, blue: 0.65)
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Theme.card)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line))
            .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

struct PageHeader: View {
    let eyebrow: String, title: String, sub: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(eyebrow).font(.caption2.weight(.heavy)).tracking(2).foregroundColor(Theme.cyan)
            Text(title).font(.largeTitle.weight(.bold))
            Text(sub).font(.subheadline).foregroundColor(Theme.muted)
        }
    }
}

struct Notice: View {
    let text: String
    var body: some View {
        Text(text).font(.footnote).foregroundColor(Color(red: 0.91, green: 0.85, blue: 0.6))
            .padding(13).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(red: 0.11, green: 0.11, blue: 0.07))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color(red: 0.32, green: 0.28, blue: 0.16)))
            .clipShape(RoundedRectangle(cornerRadius: 13))
    }
}

// MARK: - Input monitor (bàn phím / chuột Bluetooth qua GameController)
final class InputMonitor: ObservableObject {
    @Published var keyboardConnected = false
    @Published var mouseConnected = false
    @Published var lastKey = "Chưa có"
    @Published var heldKeys = "—"
    @Published var mouseDelta = "—"
    @Published var lastButton = "—"
    private var held = Set<String>()

    init() {
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
            name: .GCKeyboardDidConnect, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
            name: .GCKeyboardDidDisconnect, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
            name: .GCMouseDidConnect, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
            name: .GCMouseDidDisconnect, object: nil)
        refresh()
    }

    @objc func refresh() {
        DispatchQueue.main.async {
            self.keyboardConnected = GCKeyboard.coalesced != nil
            self.mouseConnected = !GCMouse.mice().isEmpty
            self.attachKeyboard()
            self.attachMouse()
        }
    }

    private func attachKeyboard() {
        GCKeyboard.coalesced?.keyboardInput?.keyChangedHandler = { [weak self] _, _, keyCode, pressed in
            guard let self else { return }
            let name = Self.name(for: keyCode)
            DispatchQueue.main.async {
                if pressed { self.held.insert(name); self.lastKey = name } else { self.held.remove(name) }
                self.heldKeys = self.held.isEmpty ? "—" : self.held.sorted().joined(separator: " + ")
            }
        }
    }

    private func attachMouse() {
        for mouse in GCMouse.mice() {
            guard let input = mouse.mouseInput else { continue }
            input.mouseMovedHandler = { [weak self] _, dx, dy in
                DispatchQueue.main.async { self?.mouseDelta = String(format: "Δ %.1f, %.1f", dx, dy) }
            }
            input.leftButton.pressedChangedHandler = { [weak self] _, _, p in
                if p { DispatchQueue.main.async { self?.lastButton = "Trái" } }
            }
            input.rightButton?.pressedChangedHandler = { [weak self] _, _, p in
                if p { DispatchQueue.main.async { self?.lastButton = "Phải" } }
            }
            input.middleButton?.pressedChangedHandler = { [weak self] _, _, p in
                if p { DispatchQueue.main.async { self?.lastButton = "Giữa" } }
            }
        }
    }

    static func name(for code: GCKeyCode) -> String {
        switch code {
        case .spacebar: return "SPACE"
        case .leftShift, .rightShift: return "SHIFT"
        case .leftControl, .rightControl: return "CTRL"
        case .leftAlt, .rightAlt: return "ALT"
        case .returnOrEnter: return "ENTER"
        case .escape: return "ESC"
        case .tab: return "TAB"
        default:
            let raw = code.rawValue
            if raw >= GCKeyCode.keyA.rawValue && raw <= GCKeyCode.keyZ.rawValue {
                let scalar = UnicodeScalar(UInt8(65 + raw - GCKeyCode.keyA.rawValue))
                return String(Character(scalar))
            }
            return "KEY \(raw)"
        }
    }
}

// MARK: - Root
struct RootView: View {
    @StateObject private var monitor = InputMonitor()
    @EnvironmentObject var store: AppStore

    var body: some View {
        TabView {
            HomeView().tabItem { Label("Home", systemImage: "house") }
            MappingView().tabItem { Label("Mapping", systemImage: "keyboard") }
            MouseView().tabItem { Label("Mouse", systemImage: "computermouse") }
            ProfilesView().tabItem { Label("Profiles", systemImage: "list.bullet.rectangle") }
            MoreView().tabItem { Label("Khác", systemImage: "ellipsis.circle") }
        }
        .tint(Theme.cyan)
        .environmentObject(monitor)
    }
}

struct Screen<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) { content }.padding(16)
            }
        }
    }
}

// MARK: - Home
struct HomeView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var monitor: InputMonitor

    var body: some View {
        Screen {
            PageHeader(eyebrow: "OVERVIEW", title: "Control Center",
                       sub: "Chào mừng đến với Khang Mapper cho iOS.")
            HStack(spacing: 12) {
                Card {
                    Text("PROFILE ĐANG DÙNG").font(.caption2).foregroundColor(Theme.muted)
                    Text(store.s.profile).font(.title2.weight(.heavy)).foregroundColor(Theme.cyan)
                }
                Card {
                    Text("GRAPHICS MODE").font(.caption2).foregroundColor(Theme.muted)
                    Text(store.s.graphics).font(.title2.weight(.heavy)).foregroundColor(Theme.cyan)
                }
            }
            Card {
                Text("Thiết bị đầu vào").font(.headline)
                deviceRow("Bàn phím", on: monitor.keyboardConnected)
                Divider().overlay(Theme.line)
                deviceRow("Chuột", on: monitor.mouseConnected)
                Button("Quét thiết bị") { monitor.refresh() }
                    .buttonStyle(.borderedProminent).tint(Theme.cyan.opacity(0.25))
            }
            Notice(text: "Giới hạn iOS: ứng dụng này có thể nhận diện và kiểm tra chuột/bàn phím khi đang mở, đồng thời lưu sơ đồ phím. iOS không cho app thông thường gửi thao tác chạm hoặc điều khiển con trỏ sang game khác. Các sơ đồ phím hiện là cấu hình tham khảo, chưa tự điều khiển Free Fire, PUBG, CrossFire hoặc Counterflame.")
        }
    }

    func deviceRow(_ name: String, on: Bool) -> some View {
        HStack {
            Circle().fill(on ? Theme.green : Color.gray).frame(width: 8, height: 8)
            Text(name)
            Spacer()
            Text(on ? "Đã kết nối" : "Chưa phát hiện").bold()
        }
    }
}

// MARK: - Mapping
struct MappingView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var monitor: InputMonitor
    @State private var editing: String?
    @State private var draft = ""

    var body: some View {
        Screen {
            PageHeader(eyebrow: "CONTROL LAYOUT", title: "Key Mapping",
                       sub: "Lưu bộ phím riêng cho từng game và từng profile.")
            Card {
                Text("Chọn game").font(.headline)
                Picker("Game", selection: $store.s.selectedGame) {
                    ForEach(AppSettings.games, id: \.self) { game in
                        Text(game).tag(game)
                    }
                }
                .pickerStyle(.menu)
                Text("Profile: \(store.s.profile)").font(.caption).foregroundColor(Theme.muted)
            }
            Card {
                Text("WASD Layout").font(.headline)
                VStack(spacing: 8) {
                    HStack(spacing: 8) { keyButton("W") }
                    HStack(spacing: 8) { keyButton("A"); keyButton("S"); keyButton("D") }
                }.frame(maxWidth: .infinity)
                Text("Phím đang chọn: \(store.s.selectedKey.isEmpty ? "Chưa chọn" : store.s.selectedKey)")
                    .foregroundColor(Theme.muted).frame(maxWidth: .infinity)
            }
            Card {
                Text("Action Mapping").font(.headline)
                ForEach(AppStore.actions, id: \.self) { name in
                    Button { editing = name; draft = store.s.bindings[name] ?? "" } label: {
                        HStack {
                            Text(name).foregroundColor(.white)
                            Spacer()
                            Text(store.s.bindings[name] ?? "—")
                                .font(.caption.bold()).foregroundColor(Theme.cyan)
                                .padding(.horizontal, 9).padding(.vertical, 5)
                                .background(Theme.cyan.opacity(0.15)).clipShape(Capsule())
                            Text("ĐỔI").font(.caption2).foregroundColor(Theme.cyan)
                        }
                    }
                    Divider().overlay(Theme.line)
                }
            }
            Card {
                Text("Input monitor").font(.headline)
                HStack { Text("Phím vừa nhấn").foregroundColor(Theme.muted); Spacer()
                    Text(monitor.lastKey).bold().foregroundColor(Theme.cyan) }
                HStack { Text("Phím đang giữ").foregroundColor(Theme.muted); Spacer()
                    Text(monitor.heldKeys).bold() }
                Text("Cắm hoặc ghép bàn phím Bluetooth để thử.")
                    .font(.footnote).foregroundColor(Theme.muted)
            }
        }
        .alert("Đổi phím: \(editing ?? "")", isPresented: Binding(
            get: { editing != nil }, set: { if !$0 { editing = nil } })) {
            TextField("Ví dụ: E, Q, SPACE", text: $draft)
            Button("Lưu") {
                let v = draft.trimmingCharacters(in: .whitespaces).uppercased()
                if let e = editing, !v.isEmpty { store.s.bindings[e] = String(v.prefix(12)) }
                editing = nil
            }
            Button("Dùng phím vừa nhấn: \(monitor.lastKey)") {
                if let e = editing, monitor.lastKey != "Chưa có" {
                    store.s.bindings[e] = monitor.lastKey
                }
                editing = nil
            }
            .disabled(monitor.lastKey == "Chưa có")
            Button("Hủy", role: .cancel) { editing = nil }
        }
    }

    func keyButton(_ k: String) -> some View {
        let on = store.s.selectedKey == k
        return Button { store.s.selectedKey = k } label: {
            Text(k).font(.headline).frame(width: 64, height: 54)
                .background(on ? Theme.cyan.opacity(0.2) : Color.white.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(on ? Theme.cyan : Theme.line))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .foregroundColor(on ? Theme.cyan : .white)
        }
    }
}

// MARK: - Mouse
struct MouseView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var monitor: InputMonitor

    var body: some View {
        Screen {
            PageHeader(eyebrow: "POINTER OPTIONS", title: "Mouse Settings",
                       sub: "Kiểm tra chuyển động và nút của chuột Bluetooth.")
            Card {
                Text("Mouse diagnostics").font(.headline)
                HStack { Text("Trạng thái").foregroundColor(Theme.muted); Spacer()
                    Text(monitor.mouseConnected ? "Đã kết nối" : "Chưa có chuột").bold().foregroundColor(Theme.cyan) }
                HStack { Text("Chuyển động").foregroundColor(Theme.muted); Spacer()
                    Text(monitor.mouseDelta).bold() }
                HStack { Text("Nút gần nhất").foregroundColor(Theme.muted); Spacer()
                    Text(monitor.lastButton).bold() }
            }
            Card {
                Text("Sensitivity").font(.headline)
                Text("\(Int(store.s.sensitivity))%").font(.title.weight(.heavy)).foregroundColor(Theme.cyan)
                Slider(value: $store.s.sensitivity, in: 1...100, step: 1).tint(Theme.cyan)
                Text("Giá trị lưu trong app; chưa thay đổi độ nhạy trong game.").font(.footnote).foregroundColor(Theme.muted)
            }
        }
    }
}

// MARK: - Profiles
struct ProfilesView: View {
    @EnvironmentObject var store: AppStore
    @State private var newName = ""

    var body: some View {
        Screen {
            PageHeader(eyebrow: "PRESETS", title: "Profiles", sub: "Tạo và chuyển đổi cấu hình.")
            Card {
                HStack {
                    TextField("Tên profile mới", text: $newName)
                        .textFieldStyle(.roundedBorder)
                    Button("Tạo") {
                        let n = newName.trimmingCharacters(in: .whitespaces)
                        guard !n.isEmpty else { return }
                        store.s.addProfile(n)
                        newName = ""
                    }.buttonStyle(.borderedProminent).tint(Theme.cyan)
                }
            }
            ForEach(store.s.profiles, id: \.self) { p in
                Card {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(p).bold()
                            Text(p == store.s.profile ? "Đang sử dụng" : "Profile đã lưu")
                                .font(.caption).foregroundColor(Theme.muted)
                        }
                        Spacer()
                        Button("Dùng") { store.s.profile = p }.buttonStyle(.bordered).tint(Theme.cyan)
                        if p != "Default" {
                            Button("×") {
                                store.s.removeProfile(p)
                            }.buttonStyle(.bordered).tint(.gray)
                        }
                    }
                }
                .overlay(RoundedRectangle(cornerRadius: 18)
                    .stroke(p == store.s.profile ? Theme.cyan : .clear))
            }
        }
    }
}

// MARK: - Graphics + Settings
struct MoreView: View {
    @EnvironmentObject var store: AppStore
    @State private var confirmReset = false

    private let modes = [
        ("LOW", "Ưu tiên độ ổn định, giảm hiệu ứng hình ảnh."),
        ("BALANCED", "Cân bằng hình ảnh và hiệu năng."),
        ("PERFORMANCE", "Ưu tiên hiệu năng và độ phản hồi.")
    ]

    var body: some View {
        Screen {
            PageHeader(eyebrow: "VISUAL PRESET", title: "Graphics Optimizer",
                       sub: "Chọn chế độ hướng dẫn thiết lập phù hợp.")
            Card {
                ForEach(modes, id: \.0) { m in
                    Button { store.s.graphics = m.0 } label: {
                        HStack(spacing: 12) {
                            Image(systemName: store.s.graphics == m.0 ? "largecircle.fill.circle" : "circle")
                                .foregroundColor(Theme.cyan)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(m.0).bold().foregroundColor(.white)
                                Text(m.1).font(.caption).foregroundColor(Theme.muted)
                            }
                            Spacer()
                        }
                    }
                    Divider().overlay(Theme.line)
                }
                Text("Chỉ là hướng dẫn. App không tự đổi đồ họa trong game.")
                    .font(.footnote).foregroundColor(Theme.muted)
            }
            PageHeader(eyebrow: "PREFERENCES", title: "Settings", sub: "")
            Card {
                HStack { Text("Phiên bản"); Spacer(); Text("iOS v1.7").bold().foregroundColor(Theme.cyan) }
                HStack { Text("Lưu cấu hình"); Spacer(); Text("Trên thiết bị").bold().foregroundColor(Theme.cyan) }
                Button("Đặt lại dữ liệu") { confirmReset = true }
                    .buttonStyle(.bordered).tint(Theme.cyan)
            }
        }
        .confirmationDialog("Xóa toàn bộ thiết lập đã lưu?", isPresented: $confirmReset,
                            titleVisibility: .visible) {
            Button("Đặt lại", role: .destructive) { store.reset() }
            Button("Hủy", role: .cancel) {}
        }
    }
}
