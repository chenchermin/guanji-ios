# 观己 · 个人自用命理分析 App（iOS）

一款**个人自用、无商业化**的 iOS 命理分析工具。核心是接入 **DeepSeek**，由 AI 用白话解读八字、合盘、六爻、奇门等；内置干支排盘引擎做本地参考。所有数据仅存本机，不联网上传。

> 📌 **新增**
> - **🪟 Liquid Glass 液态玻璃（v1.1）**：全 App 升级到 Apple 新设计语言——iOS 26/27 上为真·液态玻璃（折射、高光、随滚动变形），低版本系统自动回退到毛玻璃。需 **Xcode 26+** 编译。见 `Guanji/Theme/LiquidGlass.swift`。
> - **AI 解析增强 v2**：专业分析框架（格局/十神/宫位/大运流年）、典籍引文、多轮追问。见 `Guanji/Services/PromptTemplates.swift`。
> - **GitHub 自动打包 IPA**：无需本机 Xcode，云端签名导出。详见 [GITHUB_BUILD.md](GITHUB_BUILD.md)。
> - **WorkBuddy 命理 Skill**：已安装为 `guanji-divination`，可在对话里直接做专业分析；分发包 `guanji-divination.zip`。

---

## ✨ 功能

| 模块 | 说明 |
|------|------|
| 🪞 看自己 | 八字全解、紫微斗数（本地排盘 + AI 白话解读） |
| ❤️ 看他人 | 感情合盘、人际合盘（选两人档案，AI 分析相处模式） |
| 🔮 问结果 | 六爻、奇门、自由提问（围绕具体问题让 AI 推演） |
| 🧰 工具 | 每日运势、年度运势、起名、解梦、室内风水 |
| 📅 万年历 | 公历/农历干支、节气、生肖，点选日期生成当日运势 |
| 📖 学习 | 内置命理知识速查与使用引导 |
| 👤 我的 | 档案管理、历史记录（收藏/删除）、API Key 与模型设置 |

- **流式输出**：DeepSeek 逐字返回，打字机式实时显示。
- **本地排盘**：`BaziCalculator.swift` 按公历节气近似计算四柱干支与五行分布（仅供参考）。
- **隐私**：档案、记录、Key 全部存于本机 `UserDefaults`。

---

## 🚀 如何用 Xcode 打开并安装到自己的 iPhone

### 1. 用 Xcode 打开工程
双击 `观己.xcodeproj` 用 **Xcode 26+** 打开。若提示选择 Scheme，选 `Guanji`。

> ⚠️ **关于液态玻璃**：要看到 iOS 26/27 上的真·液态玻璃效果，必须用 **Xcode 26+（含 iOS 26 SDK）** 编译。用旧版 Xcode 也能编译运行，但会自动回退到毛玻璃样式（代码里用 `#available(iOS 26, *)` 做了兼容处理，不会报错）。你的手机是 iOS 27，装 Xcode 26 即可获得完整效果。

### 2. 配置签名（关键，自用免费）
1. 选中左侧工程 `Guanji` → TARGETS → `Guanji` → **Signing & Capabilities**。
2. 勾选 **Automatically manage signing**。
3. **Team** 选择你的 Apple ID（没有就点 "Add an Account..." 用个人 Apple ID 登录，免费的即可）。
4. 把 **Bundle Identifier** 改成全球唯一，例如 `com.yourname.guanji`（避免与别人冲突）。

> 用免费个人 Apple ID 签名，App 可安装到自己手机，**7 天需重新签名一次**（到期重新编译运行即可）。若是付费开发者账号则无此限制。

### 3. 真机运行
1. iPhone 用数据线连上 Mac，信任此电脑。
2. Xcode 顶部设备选择你的 iPhone。
3. 点 ▶️ Run（首次需先在 iPhone「设置 → 通用 → VPN与设备管理」中点信任开发者）。

### 4. 填入 DeepSeek API Key
1. 打开 App → 底部「我的」→ 顶部切到「设置」。
2. 在 **DeepSeek API Key** 框粘贴你的 Key（`sk-...`）。
3. 选择模型：
   - `deepseek-chat`：响应快，日常够用（推荐）。
   - `deepseek-reasoner`：思考更深、更慢，适合复杂问题。
4. 没有 Key 可到 https://platform.deepseek.com/api_keys 申请（按量付费，很便宜）。

### 5. 添加档案，开始分析
「我的」→「档案」→ 添加姓名/性别/出生公历日期与时辰/出生地 → 回首页选择分析类型即可。填入越准确，解读越贴合。

---

## 🔧 工程结构

```
观己/
├── Guanji.xcodeproj/          Xcode 工程
└── Guanji/
    ├── GuanjiApp.swift        App 入口
    ├── ContentView.swift      底部 Tab + 学习页
    ├── Theme/Theme.swift      新东方美学配色与样式
    ├── Theme/LiquidGlass.swift  Liquid Glass 液态玻璃封装 + 光晕背景
    ├── Models/
    │   ├── Models.swift       档案/记录/分析类型/四柱模型
    │   └── Store.swift        本地存储（UserDefaults）
    ├── Services/
    │   ├── DeepSeekService.swift  API 请求（流式 + 非流式）
    │   ├── PromptTemplates.swift  命理分析 Prompt 模板
    │   └── BaziCalculator.swift   八字排盘引擎
    └── Views/
        ├── Components.swift   Markdown/印章/四柱卡等组件
        ├── HomeView.swift     首页
        ├── AnalysisView.swift 通用分析表单 + 发起请求
        ├── ResultView.swift   AI 解读结果（流式/收藏/分享）
        ├── CalendarView.swift 万年历
        └── ProfileView.swift  档案/历史/设置
```

---

## ❓ 常见问题

- **分析时提示"尚未填写 API Key"**：到「我的 → 设置」填入 Key。
- **网络错误 / 401**：检查 Key 是否正确、是否复制了前后空格，以及账户是否有余额。
- **排盘时间不准**：八字以时辰为柱，出生时间误差尽量控制在半小时内；本排盘为节气近似算法，仅作参考。
- **繁复 Markdown 显示**：结果页用系统 AttributedString 渲染基础 Markdown，复杂表格可能以纯文本呈现，不影响阅读。
- **看不到液态玻璃效果**：确认用 Xcode 26+ 编译，且真机系统为 iOS 26+。旧 Xcode/旧系统会回退到毛玻璃（正常现象）。
- **想调整玻璃质感**：编辑 `Theme/LiquidGlass.swift` 的 `glassCard()`、`AmbientBackground`（光晕强度）。
- **想改配色**：编辑 `Theme/Theme.swift` 里的色值即可（朱砂、鎏金、青玉等）。
- **想改 Prompt / 分析角度**：编辑 `Services/PromptTemplates.swift`，可定制口吻、篇幅与解读结构。

---

## 📌 说明

- 部署目标 iOS 17+，Swift 5。
- 依赖系统库：SwiftUI、Foundation，无需第三方库。
- 命理内容仅供自我探索与娱乐参考，请理性看待，命由己造。
