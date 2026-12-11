import Foundation

/// 自动补全候选项。
struct CompletionItem: Identifiable {
    let id: UUID
    let display: String
    let insert: String

    init(display: String, insert: String) {
        self.id = UUID()
        self.display = display
        self.insert = insert
    }
}

/// 按语言提供标签、属性、关键字与常用代码片段的补全建议。
enum CompletionEngine {

    static func suggestions(prefix: String, language: SourceLanguage) -> [CompletionItem] {
        let trimmed = prefix.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }

        let pool: [CompletionItem]
        switch language {
        case .html:
            pool = htmlCompletions
        case .css:
            pool = cssCompletions
        case .javascript:
            pool = jsCompletions
        }

        let lower = trimmed.lowercased()
        let matched = pool.filter { item in
            item.display.lowercased().hasPrefix(lower) || item.insert.lowercased().hasPrefix(lower)
        }
        return Array(matched.prefix(12))
    }

    // MARK: - 候选库

    private static let htmlCompletions: [CompletionItem] = [
        CompletionItem(display: "div", insert: "<div></div>"),
        CompletionItem(display: "span", insert: "<span></span>"),
        CompletionItem(display: "p", insert: "<p></p>"),
        CompletionItem(display: "a", insert: "<a href=\"\"></a>"),
        CompletionItem(display: "img", insert: "<img src=\"\" alt=\"\">"),
        CompletionItem(display: "ul", insert: "<ul></ul>"),
        CompletionItem(display: "ol", insert: "<ol></ol>"),
        CompletionItem(display: "li", insert: "<li></li>"),
        CompletionItem(display: "h1", insert: "<h1></h1>"),
        CompletionItem(display: "h2", insert: "<h2></h2>"),
        CompletionItem(display: "h3", insert: "<h3></h3>"),
        CompletionItem(display: "button", insert: "<button></button>"),
        CompletionItem(display: "input", insert: "<input type=\"text\">"),
        CompletionItem(display: "label", insert: "<label></label>"),
        CompletionItem(display: "script", insert: "<script></script>"),
        CompletionItem(display: "style", insert: "<style></style>"),
        CompletionItem(display: "head", insert: "<head></head>"),
        CompletionItem(display: "body", insert: "<body></body>"),
        CompletionItem(display: "meta", insert: "<meta charset=\"UTF-8\">"),
        CompletionItem(display: "link", insert: "<link rel=\"stylesheet\" href=\"\">"),
        CompletionItem(display: "br", insert: "<br>"),
        CompletionItem(display: "table", insert: "<table></table>"),
        CompletionItem(display: "tr", insert: "<tr></tr>"),
        CompletionItem(display: "td", insert: "<td></td>")
    ]

    private static let cssCompletions: [CompletionItem] = [
        CompletionItem(display: "color", insert: "color: "),
        CompletionItem(display: "background-color", insert: "background-color: "),
        CompletionItem(display: "margin", insert: "margin: "),
        CompletionItem(display: "padding", insert: "padding: "),
        CompletionItem(display: "font-size", insert: "font-size: "),
        CompletionItem(display: "font-family", insert: "font-family: "),
        CompletionItem(display: "display", insert: "display: "),
        CompletionItem(display: "flex-direction", insert: "flex-direction: "),
        CompletionItem(display: "width", insert: "width: "),
        CompletionItem(display: "height", insert: "height: "),
        CompletionItem(display: "border", insert: "border: "),
        CompletionItem(display: "border-radius", insert: "border-radius: "),
        CompletionItem(display: "text-align", insert: "text-align: "),
        CompletionItem(display: "position", insert: "position: "),
        CompletionItem(display: "top", insert: "top: "),
        CompletionItem(display: "left", insert: "left: "),
        CompletionItem(display: "right", insert: "right: "),
        CompletionItem(display: "bottom", insert: "bottom: "),
        CompletionItem(display: "box-shadow", insert: "box-shadow: "),
        CompletionItem(display: "line-height", insert: "line-height: "),
        CompletionItem(display: "gap", insert: "gap: "),
        CompletionItem(display: "align-items", insert: "align-items: "),
        CompletionItem(display: "justify-content", insert: "justify-content: "),
        CompletionItem(display: "opacity", insert: "opacity: ")
    ]

    private static let jsCompletions: [CompletionItem] = [
        CompletionItem(display: "console.log()", insert: "console.log()"),
        CompletionItem(display: "console.info()", insert: "console.info()"),
        CompletionItem(display: "console.warn()", insert: "console.warn()"),
        CompletionItem(display: "console.error()", insert: "console.error()"),
        CompletionItem(display: "document.getElementById()", insert: "document.getElementById('')"),
        CompletionItem(display: "document.querySelector()", insert: "document.querySelector('')"),
        CompletionItem(display: "querySelectorAll()", insert: "document.querySelectorAll('')"),
        CompletionItem(display: "addEventListener()", insert: "addEventListener('', function () {})"),
        CompletionItem(display: "function", insert: "function name() {\n\n}"),
        CompletionItem(display: "const", insert: "const "),
        CompletionItem(display: "let", insert: "let "),
        CompletionItem(display: "var", insert: "var "),
        CompletionItem(display: "if", insert: "if () {\n\n}"),
        CompletionItem(display: "else", insert: "else {\n\n}"),
        CompletionItem(display: "for", insert: "for (let i = 0; i < ; i++) {\n\n}"),
        CompletionItem(display: "return", insert: "return "),
        CompletionItem(display: "new", insert: "new "),
        CompletionItem(display: "class", insert: "class Name {\n\n}"),
        CompletionItem(display: "JSON.stringify()", insert: "JSON.stringify()"),
        CompletionItem(display: "JSON.parse()", insert: "JSON.parse()")
    ]
}
