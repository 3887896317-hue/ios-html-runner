import SwiftUI

/// 底部可折叠控制台面板：按级别着色展示 console 输出，支持清空与折叠。
struct ConsolePanel: View {

    @ObservedObject var store: ConsoleStore
    @Binding var expanded: Bool

    private let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    var body: some View {
        VStack(spacing: 0) {
            header
            if expanded {
                list
            }
        }
        .background(Color(.secondarySystemBackground))
        .animation(.easeInOut(duration: 0.2), value: expanded)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text("控制台")
                .font(.system(size: 15, weight: .semibold))
            Text("\(store.count)")
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(Color(.tertiarySystemFill))
                .cornerRadius(8)
            Spacer()
            Button {
                store.clear()
            } label: {
                Text("清空")
                    .font(.system(size: 14))
            }
            Button {
                expanded.toggle()
            } label: {
                Image(systemName: expanded ? "chevron.down" : "chevron.up")
                    .font(.system(size: 14, weight: .semibold))
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
    }

    private var list: some View {
        Group {
            if store.entries.isEmpty {
                Text("暂无输出，点击运行查看 console 输出")
                    .foregroundColor(.secondary)
                    .font(.system(size: 14))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(store.entries) { entry in
                            row(for: entry)
                        }
                    }
                    .padding(12)
                }
            }
        }
        .frame(height: 220)
    }

    private func row(for entry: ConsoleLogEntry) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .top, spacing: 8) {
                Text(levelText(entry.level))
                    .foregroundColor(levelColor(entry.level))
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                Text(entry.message)
                    .foregroundColor(.primary)
                    .font(.system(size: 12, design: .monospaced))
                Spacer()
            }
            if !entry.source.isEmpty || !entry.line.isEmpty {
                Text("\(entry.source)\(entry.line.isEmpty ? "" : ":\(entry.line)")")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            Text(timeFormatter.string(from: entry.timestamp))
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.secondary)
        }
    }

    private func levelText(_ level: ConsoleLevel) -> String {
        switch level {
        case .log: return "log"
        case .info: return "info"
        case .warn: return "warn"
        case .error: return "error"
        case .debug: return "debug"
        case .unknown: return "unknown"
        }
    }

    private func levelColor(_ level: ConsoleLevel) -> Color {
        switch level {
        case .log: return .gray
        case .info: return .blue
        case .warn: return .orange
        case .error, .unknown: return .red
        case .debug: return .purple
        }
    }
}
