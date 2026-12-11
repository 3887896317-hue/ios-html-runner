import Foundation
import Combine

/// 管理沙盒 Documents 下的本地 HTML/CSS/JS 项目文件：列表、新建、保存、打开、重命名、删除。
final class ProjectStore: ObservableObject {

    @Published var files: [HTMLFile] = []
    @Published var currentFile: HTMLFile?
    @Published var currentContent: String = ""
    @Published var errorMessage: String?
    @Published var hasUnsavedChanges: Bool = false

    /// 项目根目录：Documents/HTMLRunnerProjects/DefaultProject/
    let projectDir: URL

    private let manager = FileManager.default
    private let supportedExtensions: Set<String> = ["html", "htm", "css", "js"]

    init() {
        let docs = manager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let projectsDir = docs.appendingPathComponent("HTMLRunnerProjects")
        projectDir = projectsDir.appendingPathComponent("DefaultProject")

        do {
            try manager.createDirectory(at: projectDir, withIntermediateDirectories: true, attributes: nil)
        } catch {
            errorMessage = "无法创建项目目录：\(error.localizedDescription)"
        }

        reloadFiles()
        if files.isEmpty {
            createSampleIndex()
        }
        selectFirstIfNeeded()
    }

    // MARK: - 列表

    /// 重新扫描目录，刷新文件列表。
    func reloadFiles() {
        let keys: [URLResourceKey] = [.nameKey, .contentModificationDateKey, .fileSizeKey, .isDirectoryKey]
        guard let entries = try? manager.contentsOfDirectory(at: projectDir,
                                                             includingPropertiesForKeys: keys,
                                                             options: [.skipsHiddenFiles]) else {
            errorMessage = "读取项目目录失败"
            return
        }

        let mapped: [HTMLFile] = entries.compactMap { url in
            let resource = try? url.resourceValues(forKeys: Set(keys))
            let isDir = resource?.isDirectory ?? false
            let ext = url.pathExtension.lowercased()
            guard !isDir, supportedExtensions.contains(ext) else { return nil }
            let name = url.lastPathComponent
            let modified = resource?.contentModificationDate ?? Date()
            let size: Int64
            if let number = resource?.fileSize as? NSNumber {
                size = number.int64Value
            } else if let value = resource?.fileSize as? Int {
                size = Int64(value)
            } else {
                size = 0
            }
            return HTMLFile(id: UUID(), name: name, url: url, modifiedDate: modified, size: size)
        }

        files = mapped.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func selectFirstIfNeeded() {
        guard currentFile == nil, let first = files.first else { return }
        openFile(first)
    }

    // MARK: - 校验

    /// 校验文件名合法性，返回错误描述；nil 表示通过。
    func validate(name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "文件名不能为空" }
        if trimmed.contains("/") || trimmed.contains("\\") || trimmed.contains("\0") {
            return "文件名不能包含路径分隔符"
        }
        if trimmed == "." || trimmed == ".." { return "文件名非法" }
        let ext = (trimmed as NSString).pathExtension.lowercased()
        if ext.isEmpty { return nil } // 未带后缀时补 .html
        if !supportedExtensions.contains(ext) { return "仅支持 html/htm/css/js 文件" }
        return nil
    }

    /// 规范化文件名：无后缀补 .html。
    func normalizedName(from raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if (trimmed as NSString).pathExtension.isEmpty {
            return trimmed + ".html"
        }
        return trimmed
    }

    // MARK: - 新建

    /// 新建文件并写入初始内容。
    func createFile(named rawName: String, content: String) throws {
        if let problem = validate(name: rawName) { throw NSError(domain: "ProjectStore", code: 1, userInfo: [NSLocalizedDescriptionKey: problem]) }
        let finalName = normalizedName(from: rawName)
        let targetURL = projectDir.appendingPathComponent(finalName)
        if manager.fileExists(atPath: targetURL.path) {
            throw NSError(domain: "ProjectStore", code: 2, userInfo: [NSLocalizedDescriptionKey: "同名文件已存在"])
        }
        try atomicWrite(text: content, to: targetURL)
        reloadFiles()
        if let created = files.first(where: { $0.url == targetURL }) {
            openFile(created)
        }
    }

    // MARK: - 保存（原子写）

    private func atomicWrite(text: String, to url: URL) throws {
        let data = Data(text.utf8)
        let tempURL = url.deletingLastPathComponent()
            .appendingPathComponent(".\(UUID().uuidString).tmp")
        try data.write(to: tempURL, options: .atomic)
        if manager.fileExists(atPath: url.path) {
            try manager.removeItem(at: url)
        }
        try manager.moveItem(at: tempURL, to: url)
    }

    /// 保存当前编辑器内容到当前文件。
    @discardableResult
    func saveCurrent() -> Bool {
        guard let file = currentFile else {
            errorMessage = "当前没有打开的文件"
            return false
        }
        do {
            try atomicWrite(text: currentContent, to: file.url)
            hasUnsavedChanges = false
            reloadFiles()
            if let refreshed = files.first(where: { $0.url == file.url }) {
                currentFile = refreshed
            }
            return true
        } catch {
            errorMessage = "保存失败：\(error.localizedDescription)"
            return false
        }
    }

    /// 保存指定文件内容（供自动刷新等场景调用）。
    func saveFile(_ file: HTMLFile, content: String) throws {
        try atomicWrite(text: content, to: file.url)
        reloadFiles()
    }

    // MARK: - 打开

    /// 打开文件，读取内容到编辑器。
    func openFile(_ file: HTMLFile) {
        do {
            let text = try String(contentsOf: file.url, encoding: .utf8)
            currentFile = file
            currentContent = text
            hasUnsavedChanges = false
        } catch {
            errorMessage = "打开失败：\(error.localizedDescription)"
        }
    }

    // MARK: - 重命名

    func renameFile(_ file: HTMLFile, to rawNewName: String) throws {
        if let problem = validate(name: rawNewName) { throw NSError(domain: "ProjectStore", code: 1, userInfo: [NSLocalizedDescriptionKey: problem]) }
        let newName = normalizedName(from: rawNewName)
        let newURL = projectDir.appendingPathComponent(newName)
        if manager.fileExists(atPath: newURL.path) && newURL != file.url {
            throw NSError(domain: "ProjectStore", code: 2, userInfo: [NSLocalizedDescriptionKey: "同名文件已存在"])
        }
        if newURL != file.url {
            try manager.moveItem(at: file.url, to: newURL)
        }
        reloadFiles()
        if currentFile?.url == file.url {
            if let refreshed = files.first(where: { $0.url == newURL }) {
                currentFile = refreshed
            }
        }
    }

    // MARK: - 删除

    func deleteFile(_ file: HTMLFile) throws {
        try manager.removeItem(at: file.url)
        reloadFiles()
        if currentFile?.url == file.url {
            currentFile = nil
            currentContent = ""
            selectFirstIfNeeded()
        }
    }

    // MARK: - 示例工程

    /// 首次启动生成的示例 index.html。
    private func createSampleIndex() {
        let url = projectDir.appendingPathComponent("index.html")
        guard !manager.fileExists(atPath: url.path) else { return }
        do {
            try atomicWrite(text: Self.sampleHTML, to: url)
            reloadFiles()
        } catch {
            errorMessage = "写入示例文件失败：\(error.localizedDescription)"
        }
    }

    static let sampleHTML = """
    <!DOCTYPE html>
    <html lang="zh-CN">
    <head>
      <meta charset="UTF-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <title>示例页面</title>
      <style>
        body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; margin: 24px; background: #f5f5f7; }
        h1 { color: #0A84FF; }
        p { color: #333; }
        button { padding: 10px 16px; border: none; border-radius: 8px; background: #0A84FF; color: #fff; font-size: 16px; }
      </style>
    </head>
    <body>
      <h1>👋 HTML 运行器示例</h1>
      <p>这是一个内嵌 CSS 与 JavaScript 的演示页面。</p>
      <button id="btn">点我触发日志</button>
      <script>
        console.log('这是一条 log 日志');
        console.info('这是一条 info 信息');
        console.warn('这是一条 warn 警告');
        console.error('这是一条 error 错误');

        var btn = document.getElementById('btn');
        btn.addEventListener('click', function () {
          console.log('按钮被点击了', new Date().toLocaleTimeString());
        });

        window.onerror = function (message) {
          console.error('页面异常: ' + message);
        };
      </script>
    </body>
    </html>
    """
}
