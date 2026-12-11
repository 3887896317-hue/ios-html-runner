import Foundation
import WebKit

/// 控制台日志级别。
enum ConsoleLevel: String {
    case log
    case info
    case warn
    case error
    case debug
    case unknown

    init(raw: String) {
        self = ConsoleLevel(rawValue: raw) ?? .unknown
    }
}

/// 单条控制台记录。
struct ConsoleLogEntry: Identifiable, Equatable {
    let id: UUID
    let level: ConsoleLevel
    let message: String
    let source: String
    let line: String
    let timestamp: Date
}

/// 控制台日志仓库：主线程追加、清空、数量统计。
final class ConsoleStore: ObservableObject {

    @Published var entries: [ConsoleLogEntry] = []

    /// 最多保留的条目数，避免长时间运行占用过多内存。
    private let maxEntries = 500

    var count: Int { entries.count }

    func append(level: String, message: String, source: String, line: String) {
        let entry = ConsoleLogEntry(
            id: UUID(),
            level: ConsoleLevel(raw: level),
            message: message,
            source: source,
            line: line,
            timestamp: Date()
        )
        DispatchQueue.main.async {
            self.entries.append(entry)
            if self.entries.count > self.maxEntries {
                self.entries.removeFirst(self.entries.count - self.maxEntries)
            }
        }
    }

    func clear() {
        DispatchQueue.main.async {
            self.entries.removeAll()
        }
    }
}

/// WKWebView 与 Swift 之间的脚本消息桥接：解析 JS 侧上报的 console 信息并写入 ConsoleStore。
final class ConsoleBridge: NSObject, WKScriptMessageHandler {

    private let store: ConsoleStore

    init(store: ConsoleStore) {
        self.store = store
        super.init()
    }

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        // 解析失败时容错返回，绝不因 WebView 侧消息格式异常而崩溃。
        guard let body = message.body as? [String: Any] else { return }

        let level = (body["level"] as? String) ?? "log"
        let messageText: String
        if let str = body["message"] as? String {
            messageText = str
        } else if let any = body["message"] {
            messageText = String(describing: any)
        } else {
            messageText = ""
        }
        let source = (body["source"] as? String) ?? ""
        let line: String
        if let l = body["line"] as? String {
            line = l
        } else if let l = body["line"] as? Int {
            line = String(l)
        } else {
            line = ""
        }

        store.append(level: level, message: messageText, source: source, line: line)
    }
}
