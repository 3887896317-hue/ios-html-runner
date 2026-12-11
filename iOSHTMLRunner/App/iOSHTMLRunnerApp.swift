import SwiftUI

@main
struct iOSHTMLRunnerApp: App {

    @StateObject private var projectStore = ProjectStore()
    @StateObject private var consoleStore = ConsoleStore()
    @StateObject private var webBridge = WebViewBridge()
    @StateObject private var editorController = EditorController()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(projectStore)
                .environmentObject(consoleStore)
                .environmentObject(webBridge)
                .environmentObject(editorController)
        }
    }
}
