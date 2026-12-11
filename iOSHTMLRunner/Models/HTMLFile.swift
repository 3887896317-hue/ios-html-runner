import Foundation

/// 源码语言类型，用于语法高亮与自动补全分支。
enum SourceLanguage: String {
    case html
    case css
    case javascript
}

/// 项目内单个可编辑文件的模型。
struct HTMLFile: Identifiable, Equatable, Hashable {
    let id: UUID
    var name: String
    let url: URL
    var modifiedDate: Date
    var size: Int64

    /// 文件扩展名（小写，不含点）。
    var fileExtension: String {
        (name as NSString).pathExtension.lowercased()
    }

    /// 根据扩展名推断源码语言。
    var language: SourceLanguage {
        switch fileExtension {
        case "css":
            return .css
        case "js", "mjs":
            return .javascript
        default:
            return .html
        }
    }
}
