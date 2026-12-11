import UIKit

/// 编辑器撤销/重做状态控制器，供 SwiftUI 工具栏按钮读取状态并触发撤销/重做。
final class EditorController: ObservableObject {
    weak var textView: EditorTextView?

    @Published var canUndo = false
    @Published var canRedo = false

    func undo() {
        textView?.undoManager?.undo()
    }

    func redo() {
        textView?.undoManager?.redo()
    }

    func refresh() {
        canUndo = textView?.undoManager?.canUndo ?? false
        canRedo = textView?.undoManager?.canRedo ?? false
    }
}

/// 左侧行号 gutter。
final class GutterView: UIView {
    weak var textView: UITextView?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .secondarySystemBackground
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = .secondarySystemBackground
        isUserInteractionEnabled = false
    }

    override func draw(_ rect: CGRect) {
        guard let textView = textView else { return }
        let layoutManager = textView.layoutManager
        let textContainer = textView.textContainer

        let visibleOrigin = textView.contentOffset
        let visibleSize = bounds.size

        let glyphRange = layoutManager.glyphRange(for: textContainer)
        var lineNumber = 1

        layoutManager.enumerateLineFragments(forGlyphRange: glyphRange) { fragmentRect, _, _, _, stop in
            let fragmentFrame = fragmentRect
            let visibleRect = CGRect(origin: visibleOrigin, size: visibleSize)
            if fragmentFrame.intersects(visibleRect) {
                let y = fragmentFrame.minY - visibleOrigin.y + textView.textContainerInset.top
                let number = "\(lineNumber)" as NSString
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.monospacedSystemFont(ofSize: 11, weight: .regular),
                    .foregroundColor: UIColor.secondaryLabel
                ]
                number.draw(in: CGRect(x: 6, y: y, width: 32, height: fragmentFrame.height),
                            withAttributes: attrs)
            }
            lineNumber += 1
            _ = stop
        }
    }
}

/// 自动补全候选条（横向滚动）。
final class CompletionBar: UIView {

    var onPick: ((CompletionItem) -> Void)?

    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private var buttons: [UIButton] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        backgroundColor = .tertiarySystemBackground
        autoresizingMask = .flexibleHeight

        scrollView.showsHorizontalScrollIndicator = false
        stack.axis = .horizontal
        stack.spacing = 8
        stack.alignment = .center

        addSubview(scrollView)
        scrollView.addSubview(stack)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -8)
        ])
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: bounds.width, height: 44)
    }

    func show(_ items: [CompletionItem]) {
        buttons.forEach { $0.removeFromSuperview() }
        buttons.removeAll()

        for item in items {
            let button = UIButton(type: .system)
            button.setTitle(item.display, for: .normal)
            button.titleLabel?.font = UIFont.monospacedSystemFont(ofSize: 13, weight: .medium)
            button.contentEdgeInsets = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)
            button.layer.cornerRadius = 8
            button.backgroundColor = .secondarySystemFill
            button.addAction(UIAction { [weak self] _ in
                self?.onPick?(item)
            }, for: .touchUpInside)
            buttons.append(button)
            stack.addArrangedSubview(button)
        }
        isHidden = items.isEmpty
    }
}

/// 代码编辑文本视图：等宽字体、语法高亮、行号、自动补全、撤销/重做。
final class EditorTextView: UITextView {

    static let baseFont: UIFont = {
        if let menlo = UIFont(name: "Menlo", size: 14) {
            return menlo
        }
        return UIFont.monospacedSystemFont(ofSize: 14, weight: .regular)
    }()

    private let gutterWidth: CGFloat = 44
    private let gutter = GutterView()
    private let completionBar = CompletionBar()

    var language: SourceLanguage = .html {
        didSet { setNeedsHighlight() }
    }

    weak var editorController: EditorController?
    private var isHighlighting = false

    override init(frame: CGRect, textContainer: NSTextContainer?) {
        super.init(frame: frame, textContainer: textContainer)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        font = Self.baseFont
        tintColor = .systemBlue
        backgroundColor = .systemBackground
        textColor = .label
        isScrollEnabled = true
        keyboardDismissMode = .interactive
        autocapitalizationType = .none
        autocorrectionType = .no
        smartQuotesType = .no
        smartDashesType = .no

        contentInset = UIEdgeInsets(top: 12, left: gutterWidth, bottom: 12, right: 12)
        textContainerInset = UIEdgeInsets(top: 0, left: gutterWidth, bottom: 0, right: 12)

        gutter.textView = self
        addSubview(gutter)

        completionBar.onPick = { [weak self] item in
            self?.acceptCompletion(item)
        }
        completionBar.isHidden = true
        inputAccessoryView = completionBar

        addObserver(self, forKeyPath: "contentOffset", options: [.new], context: nil)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleTextDidChange),
            name: UITextView.textDidChangeNotification,
            object: self
        )
    }

    deinit {
        removeObserver(self, forKeyPath: "contentOffset")
        NotificationCenter.default.removeObserver(self)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gutter.frame = CGRect(x: 0, y: 0, width: gutterWidth, height: bounds.height)
        gutter.setNeedsDisplay()
    }

    override func observeValue(forKeyPath keyPath: String?, of object: Any?,
                               change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if keyPath == "contentOffset" {
            gutter.setNeedsDisplay()
        } else {
            super.observeValue(forKeyPath: keyPath, of: object, change: change, context: context)
        }
    }

    // MARK: - 文本变化与高亮

    @objc private func handleTextDidChange() {
        setNeedsHighlight()
        refreshCompletions()
        editorController?.refresh()
    }

    func setNeedsHighlight() {
        DispatchQueue.main.async { [weak self] in
            self?.applyHighlight()
        }
    }

    /// 供外部在文本/语言变更后刷新补全候选条。
    func refreshCompletionBar() {
        refreshCompletions()
    }

    private func applyHighlight() {
        guard !isHighlighting else { return }
        guard let text = text else { return }
        isHighlighting = true
        SyntaxHighlighter.highlight(text: text,
                                   language: language,
                                   in: textStorage,
                                   baseFont: Self.baseFont)
        isHighlighting = false
    }

    // MARK: - 自动补全

    private func currentPrefix() -> String {
        guard let selected = selectedTextRange else { return "" }
        let location = offset(from: beginningOfDocument, to: selected.start)
        let full = text ?? ""
        let ns = full as NSString
        var start = location
        while start > 0 {
            let ch = ns.character(at: start - 1)
            if Self.isWordCharacter(ch) {
                start -= 1
            } else {
                break
            }
        }
        guard start < location else { return "" }
        return ns.substring(with: NSRange(location: start, length: location - start))
    }

    private static func isWordCharacter(_ scalar: UTF16Char) -> Bool {
        return (scalar >= 65 && scalar <= 90)   // A-Z
            || (scalar >= 97 && scalar <= 122)  // a-z
            || (scalar >= 48 && scalar <= 57)    // 0-9
            || scalar == 95                       // _
    }

    private func refreshCompletions() {
        let prefix = currentPrefix()
        let items = CompletionEngine.suggestions(prefix: prefix, language: language)
        completionBar.show(items)
    }

    private func acceptCompletion(_ item: CompletionItem) {
        let prefix = currentPrefix()
        guard let selected = selectedTextRange else { return }
        let location = offset(from: beginningOfDocument, to: selected.start)
        let prefixLength = (prefix as NSString).length
        let range = NSRange(location: location - prefixLength, length: prefixLength)
        guard range.location >= 0 else { return }

        let oldText = text ?? ""
        // 程序化替换未自动注册 undo，这里手动登记旧文本以便撤销。
        undoManager?.registerUndo(withTarget: self) { view in
            view.text = oldText
        }

        textStorage.replaceCharacters(in: range, with: item.insert)

        // 若插入内容含 ()，把光标放到括号之间；否则放到末尾。
        if let parenRange = item.insert.range(of: "()") {
            let before = String(item.insert[..<parenRange.lowerBound])
            let newLocation = range.location + before.utf16.count
            let newRange = NSRange(location: newLocation, length: 0)
            selectedRange = newRange
        } else {
            selectedRange = NSRange(location: range.location + item.insert.utf16.count, length: 0)
        }

        completionBar.show([])
        delegate?.textViewDidChange?(self)
    }
}

private typealias UTF16Char = UInt16
