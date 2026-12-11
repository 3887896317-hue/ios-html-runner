import Foundation
import UIKit

/// 基于 NSRegularExpression 的轻量语法高亮，零第三方依赖。
enum SyntaxHighlighter {

    /// 单文件高亮时允许处理的最大字符数，避免超大文件卡顿。
    static let maxLength = 200_000

    // MARK: 固定配色（不依赖外部主题文件）

    private static var commentColor: UIColor { UIColor(hex: 0x8E8E93) }
    private static var stringColor: UIColor { UIColor(hex: 0xFF9F0A) }
    private static var keywordColor: UIColor { UIColor(hex: 0xFF375F) }
    private static var numberColor: UIColor { UIColor(hex: 0xD7BA7D) }
    private static var tagColor: UIColor { UIColor(hex: 0x5E9CFF) }
    private static var attrColor: UIColor { UIColor(hex: 0x64D2FF) }
    private static var propertyColor: UIColor { UIColor(hex: 0xC792EA) }
    private static var functionColor: UIColor { UIColor(hex: 0x7EE787) }

    /// 对整段文本应用语法高亮，写入指定 textStorage。
    static func highlight(text: String,
                          language: SourceLanguage,
                          in textStorage: NSTextStorage,
                          baseFont: UIFont) {
        let source = String(text.prefix(maxLength))
        let fullRange = NSRange(location: 0, length: (source as NSString).length)

        // 先还原基础字体与文字颜色，再分层着色。
        textStorage.setAttributes([.font: baseFont, .foregroundColor: UIColor.label], range: fullRange)

        switch language {
        case .html:
            highlightHTML(source, range: fullRange, storage: textStorage)
        case .css:
            highlightCSS(source, range: fullRange, storage: textStorage)
        case .javascript:
            highlightJS(source, range: fullRange, storage: textStorage)
        }
    }

    // MARK: - HTML

    private static func highlightHTML(_ source: String, range: NSRange, storage: NSTextStorage) {
        apply(pattern: "<!--[\\s\\S]*?-->", options: [], source: source, range: range,
              color: commentColor, storage: storage)
        apply(pattern: "<!DOCTYPE[^>]*>", options: [.caseInsensitive], source: source, range: range,
              color: commentColor, storage: storage)
        apply(pattern: "</?[a-zA-Z][a-zA-Z0-9]*", options: [], source: source, range: range,
              color: tagColor, storage: storage)
        apply(pattern: "[a-zA-Z-]+(?=\\s*=)", options: [], source: source, range: range,
              color: attrColor, storage: storage)
        apply(pattern: "\"[^\"]*\"|'[^']*'", options: [], source: source, range: range,
              color: stringColor, storage: storage)
    }

    // MARK: - CSS

    private static func highlightCSS(_ source: String, range: NSRange, storage: NSTextStorage) {
        apply(pattern: "/\\*[\\s\\S]*?\\*/", options: [], source: source, range: range,
              color: commentColor, storage: storage)
        apply(pattern: "[a-zA-Z-]+(?=\\s*:)", options: [], source: source, range: range,
              color: propertyColor, storage: storage)
        apply(pattern: "#[0-9a-fA-F]{3,8}\\b", options: [], source: source, range: range,
              color: numberColor, storage: storage)
        apply(pattern: "\\b\\d+(\\.\\d+)?(px|em|rem|%|vh|vw|vmin|vmax|s|ms)?\\b", options: [],
              source: source, range: range, color: numberColor, storage: storage)
        apply(pattern: "\"[^\"]*\"|'[^']*'", options: [], source: source, range: range,
              color: stringColor, storage: storage)
    }

    // MARK: - JavaScript

    private static func highlightJS(_ source: String, range: NSRange, storage: NSTextStorage) {
        apply(pattern: "//[^\\n]*", options: [], source: source, range: range,
              color: commentColor, storage: storage)
        apply(pattern: "/\\*[\\s\\S]*?\\*/", options: [], source: source, range: range,
              color: commentColor, storage: storage)
        apply(pattern: "\"[^\"\\n]*\"|'[^'\\n]*'|`[^`]*`", options: [], source: source, range: range,
              color: stringColor, storage: storage)
        apply(pattern: "\\b(const|let|var|function|return|if|else|for|while|do|new|class|this|null|undefined|true|false|typeof|instanceof|switch|case|break|continue|try|catch|throw|async|await|of|in)\\b",
              options: [], source: source, range: range, color: keywordColor, storage: storage)
        apply(pattern: "\\b\\d+(\\.\\d+)?\\b", options: [], source: source, range: range,
              color: numberColor, storage: storage)
        apply(pattern: "[a-zA-Z_]\\w*(?=\\()", options: [], source: source, range: range,
              color: functionColor, storage: storage)
    }

    // MARK: - 工具

    private static func apply(pattern: String,
                              options: NSRegularExpression.Options,
                              source: String,
                              range: NSRange,
                              color: UIColor,
                              storage: NSTextStorage) {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else { return }
        regex.enumerateMatches(in: source, options: [], range: range) { match, _, _ in
            guard let match = match else { return }
            storage.addAttribute(.foregroundColor, value: color, range: match.range)
        }
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255.0
        let green = CGFloat((hex >> 8) & 0xFF) / 255.0
        let blue = CGFloat(hex & 0xFF) / 255.0
        self.init(red: red, green: green, blue: blue, alpha: 1.0)
    }
}
