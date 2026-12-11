import SwiftUI
import UIKit

/// SwiftUI 桥接的代码编辑器，绑定文本内容、语言类型与撤销/重做控制器。
struct CodeEditorView: UIViewRepresentable {

    @Binding var text: String
    let language: SourceLanguage
    let controller: EditorController

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> EditorTextView {
        let view = EditorTextView()
        view.editorController = controller
        view.language = language
        view.delegate = context.coordinator
        context.coordinator.bind(view)
        return view
    }

    func updateUIView(_ uiView: EditorTextView, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }
        if uiView.language != language {
            uiView.language = language
        }
        uiView.setNeedsHighlight()
        uiView.refreshCompletionBar()
        context.coordinator.parent = self
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: CodeEditorView
        weak var view: EditorTextView?

        init(parent: CodeEditorView) {
            self.parent = parent
        }

        func bind(_ view: EditorTextView) {
            self.view = view
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text ?? ""
            parent.controller.refresh()
        }
    }
}
