import SwiftUI

/// 主界面：文件列表 + 代码编辑器 + WebView 预览 + 控制台，宽屏左右分屏、紧凑屏分段切换。
struct ContentView: View {

    @EnvironmentObject private var projectStore: ProjectStore
    @EnvironmentObject private var consoleStore: ConsoleStore
    @EnvironmentObject private var webBridge: WebViewBridge
    @EnvironmentObject private var editorController: EditorController

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var showConsole = true
    @State private var compactMode: CompactMode = .editor

    @State private var showingNewFile = false
    @State private var newFileName = ""

    @State private var showingRename = false
    @State private var renameTarget: HTMLFile?
    @State private var renameName = ""

    @State private var confirmingDelete: HTMLFile?

    @State private var autoSaveTimer: Timer?

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter
    }()

    enum CompactMode {
        case editor
        case preview
    }

    var body: some View {
        NavigationView {
            fileList
                .navigationTitle("HTML 运行器")

            detail
        }
        .onChange(of: projectStore.currentFile) { newFile in
            // 选中文件后加载内容；openFile 回写同值，不会再次触发本回调。
            if let newFile = newFile {
                projectStore.openFile(newFile)
            }
        }
        .onReceive(projectStore.$currentContent) { _ in
            scheduleAutoSave()
        }
        .alert(isPresented: Binding(
            get: { projectStore.errorMessage != nil },
            set: { if !$0 { projectStore.errorMessage = nil } }
        )) {
            Alert(title: Text("提示"),
                  message: Text(projectStore.errorMessage ?? ""),
                  dismissButton: .default(Text("好")))
        }
        .sheet(isPresented: $showingNewFile) {
            NavigationView {
                Form {
                    TextField("文件名（如 index.html / style.css / app.js）", text: $newFileName)
                        .autocapitalization(.none)
                }
                .navigationTitle("新建文件")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("取消") {
                            showingNewFile = false
                            newFileName = ""
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("创建") { createFile() }
                    }
                }
            }
        }
        .alert("重命名", isPresented: $showingRename) {
            TextField("新文件名", text: $renameName)
            Button("取消", role: .cancel) { }
            Button("确定") { renameFile() }
        }
        .alert("删除文件", isPresented: Binding(
            get: { confirmingDelete != nil },
            set: { if !$0 { confirmingDelete = nil } }
        )) {
            Alert(title: Text("确认删除「\(confirmingDelete?.name ?? "")」？"),
                  message: "删除后不可恢复。",
                  primaryButton: .destructive(Text("删除")) { deleteFile() },
                  secondaryButton: .cancel())
        }
    }

    // MARK: - 文件列表

    private var fileList: some View {
        List(selection: $projectStore.currentFile) {
            ForEach(projectStore.files) { file in
                NavigationLink(tag: file, selection: $projectStore.currentFile) {
                    detail
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(file.name)
                            .foregroundColor(.primary)
                        Text("\(ByteCountFormatter.string(fromByteCount: file.size, countStyle: .file)) · \(dateFormatter.string(from: file.modifiedDate))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .contextMenu {
                    Button {
                        startRename(file)
                    } label: {
                        Label("重命名", systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        confirmingDelete = file
                    } label: {
                        Label("删除", systemImage: "trash")
                    }
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        confirmingDelete = file
                    } label: {
                        Label("删除", systemImage: "trash")
                    }
                }
            }
            .onDelete { offsets in
                offsets.forEach { index in
                    let file = projectStore.files[index]
                    do {
                        try projectStore.deleteFile(file)
                    } catch {
                        projectStore.errorMessage = error.localizedDescription
                    }
                }
            }
        }
        .listStyle(.plain)
        .toolbar {
            ToolbarItem(placement: .bottomBar) {
                Button {
                    showingNewFile = true
                    newFileName = ""
                } label: {
                    Label("新建文件", systemImage: "doc.badge.plus")
                }
            }
        }
    }

    // MARK: - 详情区

    private var detail: some View {
        VStack(spacing: 0) {
            if horizontalSizeClass == .regular {
                HStack(spacing: 0) {
                    editorPane
                    Divider()
                    previewPane
                }
            } else {
                Picker("视图", selection: $compactMode) {
                    Text("编辑").tag(CompactMode.editor)
                    Text("预览").tag(CompactMode.preview)
                }
                .pickerStyle(.segmented)
                .padding(8)
                switch compactMode {
                case .editor: editorPane
                case .preview: previewPane
                }
            }
            ConsolePanel(store: consoleStore, expanded: $showConsole)
        }
        .navigationTitle(projectStore.currentFile?.name ?? "HTML 运行器")
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                HStack(spacing: 14) {
                    Button {
                        editorController.undo()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .disabled(!editorController.canUndo)

                    Button {
                        editorController.redo()
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                    }
                    .disabled(!editorController.canRedo)
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 14) {
                    Button {
                        projectStore.saveCurrent()
                    } label: {
                        Image(systemName: "tray.and.arrow.down")
                    }
                    .disabled(projectStore.currentFile == nil)

                    Button {
                        run()
                    } label: {
                        Image(systemName: "play.fill")
                    }
                    .disabled(projectStore.currentFile == nil)

                    Button {
                        showConsole.toggle()
                    } label: {
                        Image(systemName: "terminal")
                    }
                    .tint(showConsole ? .accentColor : .secondary)

                    Toggle("自动刷新", isOn: $webBridge.autoRefresh)
                        .toggleStyle(.switch)
                        .labelsHidden()
                }
            }
        }
    }

    private var editorPane: some View {
        Group {
            if let file = projectStore.currentFile {
                CodeEditorView(
                    text: $projectStore.currentContent,
                    language: file.language,
                    controller: editorController
                )
            } else {
                Text("暂无文件，点击左下角新建")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(.systemBackground))
    }

    private var previewPane: some View {
        WebViewContainer(
            bridge: webBridge,
            consoleStore: consoleStore,
            projectDir: projectStore.projectDir,
            startFile: projectStore.currentFile?.url
        )
    }

    // MARK: - 动作

    /// 先保存当前文件，再让 WebView 重新加载。
    private func run() {
        guard projectStore.saveCurrent() else { return }
        webBridge.reload()
    }

    /// 防抖自动保存：文本变化后约 0.8s 写入磁盘。
    private func scheduleAutoSave() {
        autoSaveTimer?.invalidate()
        guard projectStore.currentFile != nil else { return }
        autoSaveTimer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: false) { _ in
            projectStore.saveCurrent()
            if webBridge.autoRefresh {
                webBridge.reload()
            }
        }
    }

    private func createFile() {
        do {
            try projectStore.createFile(named: newFileName, content: "")
        } catch {
            projectStore.errorMessage = error.localizedDescription
        }
        showingNewFile = false
        newFileName = ""
    }

    private func startRename(_ file: HTMLFile) {
        renameTarget = file
        renameName = file.name
        showingRename = true
    }

    private func renameFile() {
        guard let target = renameTarget else { return }
        do {
            try projectStore.renameFile(target, to: renameName)
        } catch {
            projectStore.errorMessage = error.localizedDescription
        }
        showingRename = false
        renameTarget = nil
        renameName = ""
    }

    private func deleteFile() {
        guard let target = confirmingDelete else { return }
        do {
            try projectStore.deleteFile(target)
        } catch {
            projectStore.errorMessage = error.localizedDescription
        }
        confirmingDelete = nil
    }
}
