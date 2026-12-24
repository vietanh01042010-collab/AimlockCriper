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
        case .aimlock: return "Mô phỏng khóa tâm trên bảng trạng thái"
        case .nheTam: return "Mô phỏng giảm lực kéo tâm ngắm"
        case .tangNhay: return "Mô phỏng tăng hệ số độ nhạy"
        case .giamRung: return "Mô phỏng tăng độ ổn định khung ngắm"
        case .giamLo: return "Mô phỏng giảm độ lệch vượt mục tiêu"
        case .bamDau: return "Mô phỏng căn chỉnh vùng điểm ngắm"
        }
    }
}

final class GamingSimulatorViewModel: ObservableObject {
    @Published var states: [FeatureType: Bool] = Dictionary(
        uniqueKeysWithValues: FeatureType.allCases.map { ($0, false) }
    )
    @Published var simulatedSensitivity: Double = 1.0
    @Published var simulatedStability: Int = 50
    @Published var simulatedPrecision: Int = 50
    @Published var logs: [String] = ["[Hệ thống] Sẵn sàng - Chế độ mô phỏng UI"]

    var activeCount: Int {
        states.values.filter { $0 }.count
    }

    func toggle(_ feature: FeatureType, isOn: Bool) {
        states[feature] = isOn
        switch feature {
        case .aimlock: simulateAimlock(enabled: isOn)
        case .nheTam: simulateNheTam(enabled: isOn)
        case .tangNhay: simulateTangNhay(enabled: isOn)
        case .giamRung: simulateGiamRung(enabled: isOn)
        case .giamLo: simulateGiamLo(enabled: isOn)
        case .bamDau: simulateBamDau(enabled: isOn)
        }
        recalculateMetrics()
    }

    func simulateAimlock(enabled: Bool) {
        appendLog(enabled ? "[Aimlock] Bật mô phỏng khóa tâm" : "[Aimlock] Đã tắt")
    }

    func simulateNheTam(enabled: Bool) {
        appendLog(enabled ? "[Nhẹ tâm] Bật mô phỏng giảm lực kéo (+15% mượt)" : "[Nhẹ tâm] Đã tắt")
    }

    func simulateTangNhay(enabled: Bool) {
        appendLog(enabled ? "[Tăng nhạy] Bật mô phỏng tăng độ nhạy (x1.5)" : "[Tăng nhạy] Đã tắt")
    }

    func simulateGiamRung(enabled: Bool) {
        appendLog(enabled ? "[Giảm rung] Bật mô phỏng ổn định (+25%)" : "[Giảm rung] Đã tắt")
    }

    func simulateGiamLo(enabled: Bool) {
        appendLog(enabled ? "[Giảm lố] Bật mô phỏng hãm vượt tâm" : "[Giảm lố] Đã tắt")
    }

    func simulateBamDau(enabled: Bool) {
        appendLog(enabled ? "[Bám đầu] Bật mô phỏng căn chỉnh vùng đầu" : "[Bám đầu] Đã tắt")
    }

    func setAll(_ enabled: Bool) {
        for feature in FeatureType.allCases {
            states[feature] = enabled
        }
        recalculateMetrics()
        appendLog(enabled ? "[Hệ thống] Đã bật toàn bộ mô phỏng" : "[Hệ thống] Đã tắt toàn bộ mô phỏng")
    }

    private func recalculateMetrics() {
        var sens = 1.0
        var stab = 50
        var prec = 50
        if states[.tangNhay] == true { sens += 0.5 }
        if states[.nheTam] == true { sens += 0.25 }
        if states[.giamRung] == true { stab += 25 }
        if states[.giamLo] == true { stab += 25 }
        if states[.aimlock] == true { prec += 25 }
        if states[.bamDau] == true { prec += 25 }
        simulatedSensitivity = sens
        simulatedStability = min(stab, 100)
        simulatedPrecision = min(prec, 100)
    }

    private func appendLog(_ message: String) {
        logs.insert(message, at: 0)
        if logs.count > 8 {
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
                VStack(spacing: 16) {
                    headerView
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
        VStack(spacing: 6) {
            Text("AIMLOCK CRIPER")
                .font(.system(size: 26, weight: .black, design: .rounded))
                .foregroundStyle(
                    LinearGradient(colors: [neonCyan, neonRed], startPoint: .leading, endPoint: .trailing)
                )
            Text("Creator: đình nguywwn • UI Simulator")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(cardDark)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(LinearGradient(colors: [neonCyan.opacity(0.6), neonRed.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5)
        )
        .cornerRadius(16)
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
        VStack(spacing: 12) {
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
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("SIMULATION LOG (\(vm.activeCount)/6 ON)")
                    .font(.caption.bold())
                    .foregroundColor(neonCyan)
                Spacer()
            }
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
