import SwiftUI

@main
struct AimlockCriperApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

enum FeatureType: String, CaseIterable, Identifiable {
    case aimlock = "Aimlock"
    case nheTam = "Nhẹ tâm"
    case tangNhay = "Tăng nhạy"
    case giamRung = "Giảm rung"
    case giamLo = "Giảm lố"
    case bamDau = "Bám đầu"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .aimlock: return "scope"
        case .nheTam: return "dot.scope"
        case .tangNhay: return "bolt.fill"
        case .giamRung: return "waveform.path.ecg"
        case .giamLo: return "target"
        case .bamDau: return "viewfinder"
        }
    }

    var description: String {
        switch self {
        case .aimlock: return "C++ tự kéo tâm về mục tiêu trong sân tập"
        case .nheTam: return "C++ giảm lực cản khi kéo tâm ngắm"
        case .tangNhay: return "C++ nhân hệ số độ nhạy cảm ứng"
        case .giamRung: return "C++ triệt tiêu 80% độ giật khi bắn thử"
        case .giamLo: return "C++ hãm tốc độ để không kéo vượt tâm"
        case .bamDau: return "C++ khóa vùng đầu mục tiêu trong sân tập"
        }
    }
}

final class GamingSimulatorViewModel: ObservableObject {
    private let cppEngine = AimEngineBridge()

    @Published var states: [FeatureType: Bool] = Dictionary(
        uniqueKeysWithValues: FeatureType.allCases.map { ($0, false) }
    )
    @Published var soundEnabled: Bool = true {
        didSet { SoundManager.shared.isMuted = !soundEnabled }
    }

    @Published var simulatedSensitivity: Double = 1.0
    @Published var simulatedStability: Int = 50
    @Published var simulatedPrecision: Int = 50

    // Trạng thái sân tập mô phỏng 2D (kích thước chuẩn 300 x 170)
    @Published var crosshair: CGPoint = CGPoint(x: 90, y: 110)
    @Published var targetCenter: CGPoint = CGPoint(x: 210, y: 95)
    @Published var lastHitLabel: String = "Kéo tâm & bấm BẮN THỬ"
    @Published var hitsCount: Int = 0
    @Published var headshotsCount: Int = 0
    @Published var logs: [String] = ["[C++ Engine] Đã nạp AimEngine.cpp + Âm thanh"]

    private var lastDragLocation: CGPoint?

    var targetHead: CGPoint {
        CGPoint(x: targetCenter.x, y: targetCenter.y - 26)
    }

    var activeCount: Int {
        states.values.filter { $0 }.count
    }

    func toggle(_ feature: FeatureType, isOn: Bool) {
        states[feature] = isOn
        syncCppFlags()
        SoundManager.shared.playToggle(isOn: isOn)
        appendLog(isOn ? "[C++ \(feature.rawValue)] Đã kích hoạt" : "[\(feature.rawValue)] Đã tắt")
    }

    func setAll(_ enabled: Bool) {
        for feature in FeatureType.allCases {
            states[feature] = enabled
        }
        syncCppFlags()
        SoundManager.shared.playToggle(isOn: enabled)
        appendLog(enabled ? "[C++ Engine] Bật toàn bộ 6 chức năng" : "[C++ Engine] Tắt toàn bộ")
    }

    func handleDrag(location: CGPoint, arenaSize: CGSize) {
        if let prev = lastDragLocation {
            let delta = CGPoint(x: location.x - prev.x, y: location.y - prev.y)
            let updated = cppEngine.processMove(
                from: crosshair,
                delta: delta,
                targetBody: targetCenter,
                targetHead: targetHead
            )
            crosshair = CGPoint(
                x: min(max(updated.x, 12), arenaSize.width - 12),
                y: min(max(updated.y, 12), arenaSize.height - 12)
            )
        }
        lastDragLocation = location
    }

    func endDrag() {
        lastDragLocation = nil
    }

    func fireShot(arenaSize: CGSize) {
        SoundManager.shared.playFire()

        let headDist = hypot(crosshair.x - targetHead.x, crosshair.y - targetHead.y)
        let bodyDist = hypot(crosshair.x - targetCenter.x, crosshair.y - targetCenter.y)

        if headDist <= 16 {
            headshotsCount += 1
            hitsCount += 1
            lastHitLabel = "HEADSHOT! (Trúng đầu)"
            SoundManager.shared.playHit(headshot: true)
            appendLog("[Bắn thử] HEADSHOT! Tổng: \(headshotsCount)")
            moveTargetRandomly(arenaSize: arenaSize)
        } else if bodyDist <= 28 {
            hitsCount += 1
            lastHitLabel = "HIT! (Trúng thân)"
            SoundManager.shared.playHit(headshot: false)
            appendLog("[Bắn thử] Trúng thân mục tiêu")
            moveTargetRandomly(arenaSize: arenaSize)
        } else {
            lastHitLabel = "TRƯỢT MỤC TIÊU"
        }

        // Tính độ giật bằng C++ Engine
        let rawX = Double.random(in: -18...18)
        let rawY = Double.random(in: -26...(-10))
        let recoiled = cppEngine.processRecoil(from: crosshair, jitterX: rawX, jitterY: rawY)
        crosshair = CGPoint(
            x: min(max(recoiled.x, 12), arenaSize.width - 12),
            y: min(max(recoiled.y, 12), arenaSize.height - 12)
        )
    }

    private func moveTargetRandomly(arenaSize: CGSize) {
        let rx = CGFloat.random(in: 55...(max(60, arenaSize.width - 55)))
        let ry = CGFloat.random(in: 55...(max(60, arenaSize.height - 40)))
        targetCenter = CGPoint(x: rx, y: ry)
    }

    private func syncCppFlags() {
        cppEngine.updateFlags(
            aimlock: states[.aimlock] ?? false,
            nheTam: states[.nheTam] ?? false,
            tangNhay: states[.tangNhay] ?? false,
            giamRung: states[.giamRung] ?? false,
            giamLo: states[.giamLo] ?? false,
            bamDau: states[.bamDau] ?? false
        )
        simulatedSensitivity = cppEngine.sensitivityMultiplier()
        simulatedStability = cppEngine.stabilityScore()
        simulatedPrecision = cppEngine.precisionScore()
    }

    private func appendLog(_ message: String) {
        logs.insert(message, at: 0)
        if logs.count > 6 {
            logs.removeLast()
        }
    }
}

struct ContentView: View {
    @StateObject private var vm = GamingSimulatorViewModel()

    private let bgDark = Color(red: 0.05, green: 0.06, blue: 0.10)
    private let cardDark = Color(red: 0.10, green: 0.12, blue: 0.19)
    private let neonCyan = Color(red: 0.0, green: 0.90, blue: 1.0)
    private let neonRed = Color(red: 1.0, green: 0.22, blue: 0.42)

    var body: some View {
        ZStack {
            bgDark.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 14) {
                    headerView
                    arenaView
                    metricsBar
                    quickActions
                    featureList
                    logConsole
                }
                .padding()
            }
        }
        .preferredColorScheme(.dark)
    }

    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("AIMLOCK CRIPER")
                    .font(.system(size: 23, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [neonCyan, neonRed], startPoint: .leading, endPoint: .trailing)
                    )
                Text("Creator: đình nguywwn • C++ Engine")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            Spacer()
            Button(action: { vm.soundEnabled.toggle() }) {
                Image(systemName: vm.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .font(.title3)
                    .foregroundColor(vm.soundEnabled ? neonCyan : .gray)
                    .padding(10)
                    .background(bgDark)
                    .cornerRadius(10)
            }
        }
        .padding(14)
        .background(cardDark)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(LinearGradient(colors: [neonCyan.opacity(0.6), neonRed.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5)
        )
        .cornerRadius(16)
    }

    // Sân tập tương tác trực tiếp để cảm nhận tác dụng của C++ Engine
    private var arenaView: some View {
        VStack(spacing: 8) {
            HStack {
                Text("SÂN TẬP MÔ PHỎNG (C++)")
                    .font(.caption.bold())
                    .foregroundColor(neonCyan)
                Spacer()
                Text("HS: \(vm.headshotsCount) | Hit: \(vm.hitsCount)")
                    .font(.caption2.monospaced())
                    .foregroundColor(.yellow)
            }

            GeometryReader { geo in
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.black.opacity(0.65))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(neonCyan.opacity(0.4), lineWidth: 1))

                    // Mục tiêu thân + đầu
                    Circle()
                        .fill(Color.orange.opacity(0.35))
                        .overlay(Circle().stroke(Color.orange, lineWidth: 1.5))
                        .frame(width: 44, height: 44)
                        .position(vm.targetCenter)

                    Circle()
                        .fill(neonRed.opacity(0.55))
                        .overlay(Circle().stroke(neonRed, lineWidth: 1.5))
                        .frame(width: 22, height: 22)
                        .position(vm.targetHead)

                    // Tâm ngắm
                    ZStack {
                        Circle()
                            .stroke(neonCyan, lineWidth: 1.8)
                            .frame(width: 24, height: 24)
                        Circle()
                            .fill(neonCyan)
                            .frame(width: 4, height: 4)
                    }
                    .position(vm.crosshair)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            vm.handleDrag(location: value.location, arenaSize: geo.size)
                        }
                        .onEnded { _ in
                            vm.endDrag()
                        }
                )
                .overlay(alignment: .bottomTrailing) {
                    Button(action: { vm.fireShot(arenaSize: geo.size) }) {
                        Text("BẮN THỬ")
                            .font(.caption.bold())
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(neonRed)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                    .padding(8)
                }
                .overlay(alignment: .topLeading) {
                    Text(vm.lastHitLabel)
                        .font(.caption2.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.6))
                        .cornerRadius(6)
                        .padding(8)
                }
            }
            .frame(height: 170)
        }
        .padding(12)
        .background(cardDark)
        .cornerRadius(14)
    }

    private var metricsBar: some View {
        HStack(spacing: 10) {
            metricBox(title: "Độ nhạy", value: String(format: "x%.2f", vm.simulatedSensitivity), color: neonCyan)
            metricBox(title: "Ổn định", value: "\(vm.simulatedStability)%", color: .green)
            metricBox(title: "Chính xác", value: "\(vm.simulatedPrecision)%", color: neonRed)
        }
    }

    private func metricBox(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundColor(color)
            Text(title)
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(cardDark)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(color.opacity(0.35), lineWidth: 1))
    }

    private var quickActions: some View {
        HStack(spacing: 12) {
            Button(action: { vm.setAll(true) }) {
                Text("BẬT TẤT CẢ")
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(neonCyan.opacity(0.2))
                    .foregroundColor(neonCyan)
                    .cornerRadius(10)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(neonCyan, lineWidth: 1))
            }
            Button(action: { vm.setAll(false) }) {
                Text("TẮT TẤT CẢ")
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(neonRed.opacity(0.2))
                    .foregroundColor(neonRed)
                    .cornerRadius(10)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(neonRed, lineWidth: 1))
            }
        }
    }

    private var featureList: some View {
        VStack(spacing: 10) {
            ForEach(Array(FeatureType.allCases.enumerated()), id: \.element.id) { index, feature in
                let isOn = Binding<Bool>(
                    get: { vm.states[feature] ?? false },
                    set: { vm.toggle(feature, isOn: $0) }
                )
                HStack(spacing: 12) {
                    Image(systemName: feature.icon)
                        .font(.title3)
                        .foregroundColor(isOn.wrappedValue ? neonCyan : .gray)
                        .frame(width: 36, height: 36)
                        .background(bgDark)
                        .cornerRadius(10)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(index + 1). \(feature.rawValue)")
                            .font(.headline)
                            .foregroundColor(.white)
                        Text(feature.description)
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                    Spacer()
                    Toggle("", isOn: isOn)
                        .labelsHidden()
                        .tint(neonCyan)
                }
                .padding(12)
                .background(cardDark)
                .cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(isOn.wrappedValue ? neonCyan.opacity(0.8) : Color.white.opacity(0.08), lineWidth: 1.2))
            }
        }
    }

    private var logConsole: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("C++ ENGINE LOG (\(vm.activeCount)/6 ON)")
                .font(.caption.bold())
                .foregroundColor(neonCyan)
            ForEach(vm.logs, id: \.self) { line in
                Text(line)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.black.opacity(0.45))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1), lineWidth: 1))
    }
}
