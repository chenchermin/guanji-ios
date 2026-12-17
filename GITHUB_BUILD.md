# 通过 GitHub Actions 自动打包 IPA

本仓库配置了 `.github/workflows/build-ipa.yml`，可在 GitHub 云端用 Xcode 自动归档、签名并导出可安装的 IPA。**全程无需本机安装 Xcode**。

前提：你有 **Apple Developer Program（$99/年）付费账号**（免费 Apple ID 无法用于 CI 自动签名）。

---

## 一、在本地准备签名材料

### 1. 导出证书 .p12
1. 在 Mac 上用 **钥匙串访问（Keychain Access）** → 证书Assistant → 从证书颁发机构请求证书，生成 CSR。
2. 登录 [Apple Developer](https://developer.apple.com/account) → Certificates → 申请 **Apple Development** 证书（Distribution 打包 App Store 时用 Apple Distribution），上传 CSR。
3. 下载证书，双击导入钥匙串。
4. 在钥匙串中找到该证书 → 右键「导出」→ 保存为 `.p12`，**设置密码**（记下来，后面用）。

### 2. 创建 App ID 与描述文件
1. Apple Developer → **Identifiers** → 注册一个 App ID，Bundle ID 例如 `com.yourname.guanji`（要与工程里一致）。
2. → **Devices** → 注册你的 iPhone（需要 UDID；在 Finder 或 Xcode 里可查看）。
3. → **Profiles** → 新建 **iOS App Development** 描述文件，绑定上面的 App ID 和设备，下载得到 `.mobileprovision`。

### 3. 记下三项信息
- `TEAM_ID`：Apple Developer 页面右上角 Team ID（如 `ABCDE12345`）。
- `BUNDLE_ID`：你注册的 Bundle ID。
- 描述文件名称（Profiles 列表里的名字，如 `Guanji Development`）。

---

## 二、转成 Base64（在 Mac 终端执行）

```bash
# 证书 .p12（把路径换成你的）
base64 -i /path/to/cert.p12 | pbcopy        # 已复制到剪贴板
# 描述文件
base64 -i /path/to/profile.mobileprovision | pbcopy
```

把两段 base64 文本分别准备好，下一步填进 Secrets。

---

## 三、配置 GitHub Secrets

进入你的 GitHub 仓库 → **Settings → Secrets and variables → Actions → New repository secret**，添加：

| Secret 名称 | 值 | 说明 |
|---|---|---|
| `CERT_P12_BASE64` | 上一步证书的 base64 | 签名证书 |
| `CERT_PASSWORD` | 导出 .p12 时设的密码 | 证书密码 |
| `PROVISIONING_PROFILE_BASE64` | 描述文件的 base64 | 描述文件 |
| `KEYCHAIN_PASSWORD` | 任意自定义强密码 | CI 临时钥匙串密码 |
| `TEAM_ID` | 你的 Team ID | 开发团队 |
| `BUNDLE_ID` | 如 `com.yourname.guanji` | 包名 |
| `PROFILE_NAME` | 如 `Guanji Development` | 描述文件名称 |

> 同时在工程 `Guanji.xcodeproj` 里把 Bundle Identifier 改成同样的 `BUNDLE_ID`（Xcode 里 TARGETS → General → Identity）。

---

## 四、触发构建

两种方式：
1. **自动**：push 代码到 `main` 或 `master` 分支。
2. **手动**：Actions 页面 → 「Build Guanji IPA」→ Run workflow → 选分发方式（development / ad-hoc / app-store）。

构建约 5-10 分钟。完成后在本次 Run 页面底部 **Artifacts** 里下载 `Guanji-IPA-xxx`，解压得到 `.ipa`。

---

## 五、安装 IPA 到 iPhone

- **development / ad-hoc 包**：用 [AltStore](https://altstore.io/) 或 [Sideloadly](https://sideloadly.io/) 侧载；或直接用 Xcode 的 Devices and Simulators 拖入安装。
- **App Store 包**：需走 TestFlight 或 App Store 审核流程（本工作流会导出但不会自动上传，如需上传可加 `xcrun altool`/`notarytool` 步骤）。

---

## 六、常见问题

- **`NO_APPLICATION_PROVISION_PROFILE` 报错**：确认 `PROFILE_NAME` 与 Apple Developer 里描述文件名称完全一致，且 App ID 匹配 `BUNDLE_ID`。
- **签名证书找不到**：确认 `CERT_PASSWORD` 正确，且证书类型是 Apple Development（development/ad-hoc）或 Apple Distribution（app-store）。
- **设备未注册**：development 包只能装到描述文件里包含的设备；新增设备后需重新生成描述文件。
- **IPA 安装后 7 天过期**：这是免费签名限制；付费账号 development 包有效期更长，ad-hoc 可装一年。
- **想改工程(Bundle ID/版本)**：改完 push 即可自动重新构建。

---

## 附：本地无 Xcode 时如何临时查看设备 UDID
用 Finder 连接 iPhone，点击设备，在概要里可看到「设备标识符 UDID」（需勾选显示）。
