import SwiftUI
import WebKit

/// WebView 外部状态：刷新触发计数、当前加载地址、保存后自动刷新开关。
final class WebViewBridge: ObservableObject {

    @Published var reloadTrigger: Int = 0
    @Published var currentURL: URL?
    @Published var autoRefresh = true

    /// 主动触发一次重新加载。
    func reload() {
        reloadTrigger += 1
    }
}

/// WKWebView 的 SwiftUI 包装：加载本地项目目录中的 HTML，注入控制台桥接脚本。
struct WebViewContainer: UIViewRepresentable {

    let bridge: WebViewBridge
    let consoleStore: ConsoleStore
    let projectDir: URL?
    let startFile: URL?

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let handler = ConsoleBridge(store: consoleStore)
        context.coordinator.bridgeHandler = handler
        context.coordinator.bridge = bridge
        config.userContentController.add(handler, name: "console")

        let script = WKUserScript(source: Self.injectionScript,
                                  injectionTime: .atDocumentStart,
                                  forMainFrameOnly: true)
        config.userContentController.addUserScript(script)

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.backgroundColor = .systemBackground
        webView.scrollView.keyboardDismissMode = .interactive
        webView.isOpaque = false

        load(in: webView)
        return webView
    }

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "console")
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let fileChanged = context.coordinator.lastFileURL != startFile
        let triggerChanged = context.coordinator.lastTrigger != bridge.reloadTrigger
        if fileChanged || triggerChanged {
            context.coordinator.lastFileURL = startFile
            context.coordinator.lastTrigger = bridge.reloadTrigger
            load(in: webView)
        }
    }

    private func load(in webView: WKWebView) {
        guard let dir = projectDir else { return }
        let fileURL: URL
        if let startFile = startFile,
           FileManager.default.fileExists(atPath: startFile.path) {
            fileURL = startFile
        } else {
            fileURL = dir.appendingPathComponent("index.html")
        }
        // 允许读取整个项目目录，保证同目录 css/js 相对路径可用。
        webView.loadFileURL(fileURL, allowingReadAccessTo: dir)
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, WKNavigationDelegate {
        var bridgeHandler: ConsoleBridge?
        weak var bridge: WebViewBridge?
        var lastTrigger: Int = 0
        var lastFileURL: URL?

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // 由外层 bridge 记录当前 URL。
            if let url = webView.url {
                bridge?.currentURL = url
                NotificationCenter.default.post(name: .webViewDidFinishLoading, object: url)
            }
        }
    }

    // MARK: - 注入脚本

    /// 在 documentStart 注入：包装 console.* 并监听 window.onerror，统一上报到 Swift 侧。
    private static let injectionScript = """
    (function () {
      function send(level, args) {
        try {
          var parts = Array.prototype.map.call(args, function (a) {
            try {
              if (typeof a === 'object' && a !== null) { return JSON.stringify(a); }
              return String(a);
            } catch (e) { return String(a); }
          });
          window.webkit.messageHandlers.console.postMessage({ level: level, message: parts.join(' ') });
        } catch (e) {}
      }
      var levels = ['log', 'info', 'warn', 'error', 'debug'];
      levels.forEach(function (level) {
        var original = console[level];
        console[level] = function () {
          send(level, arguments);
          if (original) { original.apply(console, arguments); }
        };
      });
      window.onerror = function (message, source, line, column) {
        try {
          window.webkit.messageHandlers.console.postMessage({
            level: 'error',
            message: String(message),
            source: String(source || ''),
            line: line ? String(line) : ''
          });
        } catch (e) {}
      };
    })();
    """
}

extension Notification.Name {
    static let webViewDidFinishLoading = Notification.Name("WebViewDidFinishLoading")
}
