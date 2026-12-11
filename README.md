# iOSHTMLRunner · iOS 原生「HTML 运行器 + 代码编辑器」

一个纯原生 SwiftUI / UIKit 实现的 iOS 应用：可在 App 内新建、保存、打开本地 HTML / CSS / JS 多文件项目，使用 `WKWebView` 实时预览运行；内置代码编辑器（语法高亮、行号、自动补全、撤销 / 重做），底部控制台捕获 `console.log / info / warn / error / debug` 与 JS 异常。

> **重要说明**：本工程是在 **Linux 云主机上从零生成**的，生成环境**没有安装 Xcode**，因此**尚未经过 Xcode 实际编译验证**。所有 Swift 代码均为真实实现（非占位符、非伪代码、无 TODO 空函数），**零第三方依赖**（未使用 SPM / CocoaPods / Carthage / 任何网络包），全部基于系统框架（SwiftUI、UIKit、WebKit、Foundation、Combine）。首次在 Mac 上打开时请按下方 FAQ 排查常见问题。

## 一、功能清单

1. **文件管理**：沙盒目录下列出 `.html / .htm / .css / .js` 文件；新建（名称校验、自动补后缀、禁止重名）、原子写入保存、打开、重命名、删除（删除前确认）；首次启动自动生成示例 `index.html`；支持手动保存按钮与约 0.8 秒防抖自动保存。
2. **代码编辑器**：等宽字体（Menlo 14）、按语言（HTML / CSS / JS）正则语法高亮、左侧行号 gutter、键盘上方横向自动补全候选条、撤销 / 重做按钮与状态联动。
3. **WebView 预览**：`loadFileURL(_:allowingReadAccessTo:)` 加载本地项目目录，保证同目录 CSS / JS 相对路径可用；可手动运行刷新，也可开启「保存后自动刷新」；宽屏左右分屏，紧凑屏分段切换「编辑 / 预览」。
4. **控制台**：可折叠面板，按级别着色（log 灰 / info 蓝 / warn 橙 / error 红），展示消息、来源、行号、时间戳，支持一键清空与条目数徽标。

## 二、运行环境

- 电脑：Mac（建议 macOS 12 及以上）。
- Xcode：15.0 及以上（建议 15 / 16 最新稳定版）；工程 `objectVersion = 56`，Xcode 15/16 可直接打开。
- 设备：iOS 15.0 及以上真机或模拟器（iPhone / iPad，`TARGETED_DEVICE_FAMILY = "1,2"`）。
- 磁盘：预留数 GB 以上空间用于 Xcode 与模拟器运行时。

## 三、目录结构

```
iOSHTMLRunner/
├── .github/
│   └── workflows/
│       └── build-ipa.yml              # GitHub Actions：编译并打包未签名 IPA
├── ExportOptions.plist                 # 命令行 exportArchive 用的导出选项模板（含占位符）
├── README.md
├── iOSHTMLRunner.xcodeproj/
│   ├── project.pbxproj                # Xcode 工程文件（objectVersion 56）
│   └── xcshareddata/
│       └── xcschemes/
│           └── iOSHTMLRunner.xcscheme # 共享 Scheme
└── iOSHTMLRunner/
    ├── App/
    │   ├── iOSHTMLRunnerApp.swift     # @main 入口，注入各环境对象
    │   └── ContentView.swift           # 主界面：文件列表 / 编辑器 / 预览 / 控制台
    ├── Models/
    │   ├── HTMLFile.swift              # 文件模型与语言枚举
    │   └── ProjectStore.swift          # 沙盒文件管理：新建/保存/打开/重命名/删除
    ├── Editor/
    │   ├── CodeEditorView.swift         # UIViewRepresentable 桥接
    │   ├── EditorTextView.swift         # UITextView 子类：行号、补全条、撤销重做
    │   ├── SyntaxHighlighter.swift     # 正则语法高亮
    │   └── CompletionEngine.swift       # 按语言提供补全候选
    ├── WebView/
    │   ├── WebViewContainer.swift       # WKWebView 包装、注入桥接脚本
    │   └── ConsoleBridge.swift         # 脚本消息桥接 + ConsoleStore
    ├── Console/
    │   └── ConsolePanel.swift          # 底部可折叠控制台面板
    └── Resources/
        ├── Info.plist
        └── Assets.xcassets/
            ├── Contents.json
            ├── AppIcon.appiconset/
            │   ├── Contents.json
            │   └── AppIcon-1024.png    # 1024×1024 真实 PNG
            └── AccentColor.colorset/
                └── Contents.json       # 主题色 #0A84FF
```

## 四、方式一：在有 Mac 的情况下使用

### 4.1 直接运行到模拟器 / 真机

1. 双击 `iOSHTMLRunner.xcodeproj` 用 Xcode 打开。
2. 顶部 Scheme 选择 **iOSHTMLRunner**。
3. 选模拟器（如 iPhone 15）直接点 ▶ Run；运行成功后即可在 App 内编辑、保存、预览。
4. **真机调试**：
   - 打开项目 → **Signing & Capabilities** 标签页；
   - 勾选 **Automatically manage signing**；
   - 在 Team 下拉中选择自己的团队（免费 Apple ID 即可登录后创建个人团队）；
   - 把 **Bundle Identifier** 改成唯一值（默认 `com.example.iOSHTMLRunner`，容易冲突），例如 `com.你的名字.iOSHTMLRunner`；
   - 手机插线 / 开启无线调试，选择对应设备后 Run。

### 4.2 Xcode GUI 导出 IPA（Archive）

1. 目标设备选择 **Any iOS Device (arm64)**（或 Generic iOS Device）。
2. 菜单 **Product → Archive**，等待归档完成，自动打开 Organizer。
3. 在 Organizer 中选中本次归档 → **Distribute App**。
4. 选择 **Development**（开发调试）或 **Ad Hoc**（指定设备），按向导下一步直至导出 `.ipa`。
5. **免费 Apple ID 的限制**：免费账号通常只能直接把 App 安装到自己登录的真机（有效期约 7 天）；稳定归档导出可安装 IPA、上架 App Store 等能力通常需要付费 Apple Developer 账号。若 Archive 阶段因描述文件 / 证书失败，请先确认签名配置。

### 4.3 命令行归档与导出

归档（把 `DEVELOPMENT_TEAM` 换成你自己的 Team ID）：

```bash
xcodebuild archive \
  -project iOSHTMLRunner.xcodeproj \
  -scheme iOSHTMLRunner \
  -configuration Release \
  -sdk iphoneos \
  -archivePath build/iOSHTMLRunner.xcarchive \
  CODE_SIGN_STYLE=Automatic DEVELOPMENT_TEAM=你的TeamID
```

导出（先编辑根目录 `ExportOptions.plist`，把 `teamID` 与 `provisioningProfiles` 中的 Bundle ID / 描述文件名占位符替换为真实值）：

```bash
xcodebuild -exportArchive \
  -archivePath build/iOSHTMLRunner.xcarchive \
  -exportOptionsPlist ExportOptions.plist \
  -exportPath build/ipa
```

`ExportOptions.plist` 当前为示例：`method = development`、`signingStyle = automatic`、`teamID = YOUR_TEAM_ID`、`provisioningProfiles` 中对应 Bundle ID 的描述文件名为 `YOUR_PROVISIONING_PROFILE_NAME`。免费账号往往无法成功 `exportArchive`，这属于 Apple 签名体系限制，不是工程代码问题。

## 五、方式二：没有 Mac，用 GitHub Actions 生成 IPA（重点）

仓库内置 `.github/workflows/build-ipa.yml`：在 GitHub 云端的 macOS 运行器上完成编译，产物是**未签名 IPA**，下载后再用侧载工具重签名安装到自己的 iPhone。

### 5.1 上传代码到 GitHub

建议建 **Private** 仓库（含个人签名配置时更稳妥）。在工程根目录执行：

```bash
git init
git add .
git commit -m "iOS HTML Runner"
git branch -M main
git remote add origin https://github.com/<你的账号>/<仓库名>.git
git push -u origin main
```

### 5.2 触发工作流

1. 打开仓库 **Actions** 标签页，确认工作流已被识别（若首次未出现，可在 Actions 页手动启用）。
2. 推送到 `main` / `master` 会自动触发；也可进入 **Build Unsigned IPA → Run workflow** 手动触发，可选择 `configuration`（默认 Release）与 `scheme`（默认 iOSHTMLRunner）。
3. 工作流步骤：`checkout@v4` → `setup-xcode@v1`（latest-stable）→ `xcodebuild -version` → `xcodebuild build`（`CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""`，仅编译不签名）→ 定位 `.app` → 组装 `Payload/` 目录 → `zip -qr iOSHTMLRunner-unsigned.ipa Payload` → 上传构件。

### 5.3 下载未签名 IPA

运行完成后，在该次运行页面的 **Artifacts** 中下载 `iOSHTMLRunner-unsigned`，解压得到 `iOSHTMLRunner-unsigned.ipa`。

> 注意：这是**未签名 IPA**，不能直接安装到手机，必须经过重签名。

### 5.4 侧载安装到 iPhone（Windows 或 Mac 均可）

**方案 A：Sideloadly**

1. 电脑安装 Sideloadly，iPhone 用数据线连接电脑并信任设备。
2. 在 Sideloadly 中选择 IPA，登录自己的 Apple ID（工具会据此生成临时签名）。
3. 点击 Start / 安装，完成后在手机上打开 App；首次需在 **设置 → 通用 → VPN 与设备管理** 中信任对应的开发者证书。

**方案 B：AltStore**

1. 电脑安装 AltServer，手机安装 AltStore（通过无线 / 有线与同网络配合安装）。
2. 在 AltStore 中选择本地 IPA 进行侧载安装。

### 5.5 免费侧载的限制（务必知悉）

- **有效期 7 天**：免费 Apple ID 签名的 App 约 7 天后失效，到期需要重新签名 / 重装。
- **数量上限**：同一 Apple ID 最多同时安装 **3 个**自签 App。
- **开发者模式**：iOS 16 及以上需在 **设置 → 隐私与安全性 → 开发者模式** 中开启，并按提示重启手机。
- **能力受限**：免费账号无法上架 App Store，推送、后台刷新、部分 entitlements 等能力可能不可用。
- **用途约束**：重签名 IPA 仅供个人学习与自用；二次分发、商用或绕过 Apple 签名体系需遵守 Apple 开发者协议与当地法律法规。

## 六、使用说明

### 文件管理

- **新建**：左下角「新建文件」，输入名称；留空后缀时自动补 `.html`；仅支持 `.html / .htm / .css / .js`；不可与现有文件重名。
- **保存**：工具栏保存按钮立即写盘；编辑后约 0.8 秒防抖自动保存。
- **打开**：点击左侧列表文件，内容载入编辑器。
- **重命名**：行内滑动或长按上下文菜单 → 重命名。
- **删除**：滑动删除或上下文菜单删除，弹出确认后执行。
- 文件实际保存在 App 沙盒 `Documents/HTMLRunnerProjects/DefaultProject/` 下。

### 编辑器

- **撤销 / 重做**：工具栏箭头按钮，按钮可用状态随 `undoManager.canUndo / canRedo` 联动。
- **自动补全**：输入时键盘上方横向候选条按语言给出标签、CSS 属性、JS 关键字与常用片段；点击即替换前缀并插入；无候选时自动隐藏。
- **语法高亮**：按扩展名识别 HTML / CSS / JS，注释、字符串、关键字、数字、标签、属性、函数调用分别着色。

### 预览与控制台

- **运行**：工具栏 ▶ 按钮会先保存当前文件，再让 WebView 重新加载。
- **自动刷新**：开关开启后，防抖保存完成会自动刷新预览；关闭则仅手动运行刷新。
- **控制台**：终端图标切换面板展开 / 收起；头部显示条目数徽标，「清空」按钮清空记录；列表按级别着色并附来源、行号、时间戳。

## 七、常见问题（FAQ）

**Q1：签名报错「找不到描述文件 / No provisioning profiles」？**
A：真机调试先在 Signing & Capabilities 登录 Apple ID 并选择团队；Bundle ID 改为唯一值。GitHub Actions 产物本身不签名，无需描述文件；本地 Archive 报错通常是团队 / 证书 / 描述文件未配置完整。

**Q2：提示 Bundle Identifier 冲突？**
A：默认 `com.example.iOSHTMLRunner` 是示例值，改为自己的唯一标识（反域名格式），并保证钥匙串 / 开发者账号下无重复。

**Q3：WebView 白屏，或本地 CSS / JS 加载 404？**
A：工程使用 `loadFileURL(_:allowingReadAccessTo:)` 把读取权限给到整个项目目录；请确认被引用的资源文件名与 HTML 中的相对路径大小写一致、文件确实在同一目录。修改资源后点「运行」重新加载。

**Q4：控制台没有任何输出？**
A：确认页面经过「运行」重新加载；注入脚本在 `documentStart` 包装 `console.*` 并监听 `window.onerror`。若使用了第三方脚本覆盖 `console`，可能绕过包装；示例 `index.html` 可验证桥接是否正常。

**Q5：文件保存在哪里？**
A：沙盒 `Documents/HTMLRunnerProjects/DefaultProject/`；卸载 App 会清除该目录。模拟器中可通过 Xcode 的设备容器访问查看。

**Q6：GitHub Actions 失败怎么排查？**
A：
- 确认 `iOSHTMLRunner.xcodeproj` 与共享 Scheme `iOSHTMLRunner.xcscheme` 都已提交；
- 检查日志中 `.app` 产物路径（`build/DerivedData/Build/Products/...`）；
- 运行器版本：`macos-15` 不可用时可改成 `macos-latest`；
- 编译命令已带 `CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""`，不应再因签名中断；若编译报错，按日志中的 Swift 错误修正代码。

**Q7：免费 Apple ID 能不能导出 IPA？**
A：免费账号一般只能直接安装到自己的真机（约 7 天有效）；稳定的 `exportArchive` 可安装 IPA、上架 App Store 通常需要付费开发者账号。无 Mac 场景请走 Actions 未签名 IPA + 侧载工具路线。

**Q8：模拟器和真机表现有差异？**
A：模拟器对本地文件、WKWebView 的行为与真机基本一致；但钥匙串、推送、后台、部分硬件能力在模拟器不可用。签名、描述文件、设备限制只在真机 / 归档导出时出现。

## 八、技术实现简述与免责声明

- **WebView 消息桥接**：`WKUserContentController` 注册名为 `console` 的 `WKScriptMessageHandler`；注入 `WKUserScript`（`atDocumentStart`）包装 `console.log / info / warn / error / debug`，对象经 `JSON.stringify` 序列化（失败回退 `String`），并监听 `window.onerror` 上报消息、来源、行号；Swift 侧 `ConsoleBridge` 容错解析后写入 `ConsoleStore`。
- **语法高亮**：`NSTextStorage` + `NSRegularExpression` 按语言分词着色，单文件截断到约 20 万字符避免卡顿；配色为固定 `UIColor` 十六进制值，不依赖外部主题。
- **沙盒文件管理**：`FileManager` 在 Documents 下创建项目目录；保存采用「写临时文件 → `moveItem` 覆盖」的原子写入；列表按扩展名过滤并读取修改时间与大小。
- **零依赖**：未引入任何第三方库或包管理器，离线打开即可编译。

**免责声明**：本工程仅供个人学习、研究与自用。侧载、重签名、分发 App 须遵守 Apple Developer Program 许可协议及所在地区法律法规；因使用本工程导致的账号、设备或法律风险由使用者自行承担。
