import SwiftUI
import UniformTypeIdentifiers

// MARK: - 我的：档案管理 + 历史记录 + 设置
struct ProfileView: View {
    @EnvironmentObject var store: Store
    @Binding var initialTab: Int
    @State private var tab = 0
    @State private var editingProfile: Profile? = nil
    @State private var showNewProfile = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $tab) {
                    Text("档案").tag(0); Text("历史").tag(1); Text("设置").tag(2)
                }
                .pickerStyle(.segmented).padding(.horizontal).padding(.top, 8)

                switch tab {
                case 0: archivesView
                case 1: historyView
                default: settingsView
                }
            }
            .background(AmbientBackground())
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $editingProfile) { p in
                ProfileEditView(profile: p) { store.updateProfile($0) }
            }
            .sheet(isPresented: $showNewProfile) {
                ProfileEditView(profile: Profile()) { store.addProfile($0) }
            }
            .onChange(of: initialTab) { _, newTab in
                // 仅响应非零跳转目标；回写清零时不再把分段重置回档案
                if newTab != 0 {
                    tab = newTab
                    initialTab = 0
                }
            }
            .onAppear {
                if initialTab != 0 {
                    tab = initialTab
                    initialTab = 0
                }
            }
        }
    }

    init(initialTab: Binding<Int> = .constant(0)) {
        _initialTab = initialTab
    }

    private var archiveItems: [Profile] { store.profiles.map { $0 } }
    private var recordItems: [AnalysisRecord] { store.records.map { $0 } }

    // MARK: 档案
    @State private var pendingDeleteProfile: Profile? = nil

    private var archivesView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    SectionTitle(icon: "", title: "命主档案")
                    Spacer()
                    Button { showNewProfile = true } label: {
                        Label("添加", systemImage: "plus").font(.subheadline).foregroundColor(.cinnabar)
                    }
                }
                if archiveItems.isEmpty {
                    emptyCard(
                        systemImage: "person.badge.plus",
                        title: "还没有档案",
                        hint: "添加出生信息后，AI 解读会更贴合你。"
                    )
                } else {
                    ForEach(archiveItems, id: \Profile.id) { (p: Profile) in
                        HStack(spacing: 12) {
                            SealIcon(text: p.gender == "男" ? "乾" : "坤", tint: .cinnabar, size: 46)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(p.name.isEmpty ? "未命名" : p.name).font(.headline).foregroundColor(.ink)
                                Text("\(p.relation) · \(fullDate(p.birthDate)) \(p.birthHour):\(String(format:"%02d",p.birthMinute))")
                                    .font(.caption).foregroundColor(.ink3)
                            }
                            Spacer()
                            Button { editingProfile = p } label: {
                                Image(systemName: "square.and.pencil").foregroundColor(.ink3)
                            }
                            .accessibilityLabel("编辑 \(p.name)")
                            Button { pendingDeleteProfile = p } label: {
                                Image(systemName: "trash").foregroundColor(.cinnabar.opacity(0.7))
                            }
                            .accessibilityLabel("删除 \(p.name)")
                        }
                        .padding(12).glassCard(cornerRadius: 14)
                    }
                }
            }
            .padding()
        }
        .confirmationDialog(
            "删除档案？",
            isPresented: Binding(
                get: { pendingDeleteProfile != nil },
                set: { if !$0 { pendingDeleteProfile = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive) {
                if let p = pendingDeleteProfile { store.deleteProfile(p) }
                pendingDeleteProfile = nil
            }
            Button("取消", role: .cancel) { pendingDeleteProfile = nil }
        } message: {
            Text("删除后无法恢复，相关解读记录会保留但不带档案名。")
        }
    }

    // MARK: 历史
    @State private var searchText = ""
    @State private var onlyFavorites = false
    @State private var showClearConfirm = false

    private var filteredRecords: [AnalysisRecord] {
        recordItems.filter { r in
            let matchesText = searchText.isEmpty
                || r.title.localizedCaseInsensitiveContains(searchText)
                || r.question.localizedCaseInsensitiveContains(searchText)
                || r.result.localizedCaseInsensitiveContains(searchText)
                || r.profileNames.localizedCaseInsensitiveContains(searchText)
            let matchesFav = !onlyFavorites || r.isFavorite
            return matchesText && matchesFav
        }
    }

    private var historyView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    SectionTitle(icon: "", title: "解读记录", tint: .jade)
                    Spacer()
                    if !recordItems.isEmpty {
                        Button("清空") { showClearConfirm = true }
                            .font(.subheadline).foregroundColor(.ink3)
                    }
                }

                if !recordItems.isEmpty {
                    HStack(spacing: 8) {
                        TextField("搜索记录…", text: $searchText)
                            .textFieldStyle(.roundedBorder)
                        Button {
                            onlyFavorites.toggle()
                        } label: {
                            Image(systemName: onlyFavorites ? "bookmark.fill" : "bookmark")
                                .foregroundColor(onlyFavorites ? .gold : .ink3)
                                .frame(width: 34, height: 30)
                                .glassCard(cornerRadius: 8)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("仅看收藏")
                    }
                }

                if filteredRecords.isEmpty {
                    emptyCard(
                        systemImage: searchText.isEmpty && !onlyFavorites ? "clock.arrow.circlepath" : "magnifyingglass",
                        title: searchText.isEmpty && !onlyFavorites ? "还没有解读记录" : "没有匹配的记录",
                        hint: searchText.isEmpty && !onlyFavorites ? "完成一次解读后会出现在这里。" : "换个关键词，或关掉收藏筛选。"
                    )
                } else {
                    ForEach(filteredRecords, id: \AnalysisRecord.id) { (r: AnalysisRecord) in
                        NavigationLink {
                            HistoryDetailView(record: r)
                        } label: {
                            HStack(spacing: 12) {
                                SealIcon(text: r.type.icon, tint: r.type.tint, size: 42)
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(r.title).font(.subheadline.weight(.semibold)).foregroundColor(.ink)
                                        if r.isFavorite {
                                            Image(systemName: "bookmark.fill").font(.caption2).foregroundColor(.gold)
                                        }
                                        if r.analysisDate != nil {
                                            Image(systemName: "calendar").font(.caption2).foregroundColor(.ink3)
                                        }
                                    }
                                    Text(r.question.isEmpty
                                         ? (r.profileNames.isEmpty ? r.type.rawValue : r.profileNames)
                                         : r.question)
                                        .font(.caption).foregroundColor(.ink3).lineLimit(1)
                                }
                                Spacer()
                                Text(shortDate(r.createdAt)).font(.caption2).foregroundColor(.ink3)
                            }
                            .padding(12).glassCard(cornerRadius: 14)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing) {
                            Button { store.deleteRecord(r) } label: {
                                Label("删除", systemImage: "trash")
                            }.tint(.cinnabar)
                            Button { store.toggleFavorite(r) } label: {
                                Label("收藏", systemImage: "bookmark")
                            }.tint(.gold)
                        }
                    }
                }
            }
            .padding()
        }
        .confirmationDialog("清空全部记录？", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("清空全部", role: .destructive) { store.clearAllRecords() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("将删除所有解读记录与追问历史，无法恢复。收藏状态也会一并清除。")
        }
    }

    // MARK: 设置与备份
    @State private var backupDocument: BackupDocument? = nil
    @State private var showExport = false
    @State private var showImport = false
    @State private var showReplaceConfirm = false
    @State private var pendingImport: BackupDocument? = nil
    @State private var notice: String? = nil
    @State private var testingConnection = false

    private var settingsView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(icon: "", title: "外观")
                    Picker("外观", selection: $store.appearance) {
                        Text("跟随系统").tag(0)
                        Text("宣纸 · 浅色").tag(1)
                        Text("夜读 · 深色").tag(2)
                    }
                    .pickerStyle(.segmented)
                    Text("夜读模式采用暖墨底色，夜间阅读更柔和。")
                        .font(.caption2).foregroundColor(.ink3)
                }
                .padding(14).glassCard(cornerRadius: 14)

                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(icon: "", title: "AI 引擎", tint: .jade)
                    HStack {
                        Image(systemName: "key.fill").foregroundColor(.gold)
                        Text("DeepSeek API Key").foregroundColor(.ink)
                        Spacer()
                        if store.hasKey {
                            Label("已配置", systemImage: "checkmark.circle.fill").font(.caption).foregroundColor(.jade)
                        }
                    }
                    SecureField("粘贴 API Key (sk-...)", text: $store.apiKey)
                        .textFieldStyle(.roundedBorder)
                    Picker("模型", selection: $store.model) {
                        Text("deepseek-chat（快）").tag("deepseek-chat")
                        Text("deepseek-reasoner（深）").tag("deepseek-reasoner")
                    }
                    .pickerStyle(.segmented)
                    Text("deepseek-chat 响应快；deepseek-reasoner 思考更深但更慢。")
                        .font(.caption2).foregroundColor(.ink3)
                    HStack {
                        Button { runConnectionTest() } label: {
                            Label(testingConnection ? "正在检测…" : "测试连接", systemImage: "bolt.horizontal.circle")
                                .font(.subheadline).foregroundColor(.cinnabar)
                        }
                        .disabled(testingConnection || !store.hasKey)
                        Spacer()
                        Link("申请 Key →", destination: URL(string: "https://platform.deepseek.com/api_keys")!)
                            .font(.caption).foregroundColor(.cinnabar)
                    }
                }
                .padding(14).glassCard(cornerRadius: 14)

                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(icon: "", title: "本地备份", tint: .gold)
                    Text("档案与解读仅存于本机，换机或删除 App 会丢失。可导出 JSON 备份保存。")
                        .font(.caption2).foregroundColor(.ink3)
                    HStack(spacing: 12) {
                        Button {
                            backupDocument = BackupDocument(payload: BackupPayload(profiles: archiveItems, records: recordItems))
                            showExport = true
                        } label: {
                            Label("导出备份", systemImage: "square.and.arrow.down")
                                .font(.subheadline).foregroundColor(.cinnabar)
                        }
                        Button { showImport = true } label: {
                            Label("导入备份", systemImage: "square.and.arrow.up")
                                .font(.subheadline).foregroundColor(.jade)
                        }
                    }
                }
                .padding(14).glassCard(cornerRadius: 14)

                VStack(alignment: .leading, spacing: 6) {
                    Text("观己 · 个人自用版").font(.headline).foregroundColor(.ink)
                    Text("所有数据与 Key 仅保存在本机（Key 存于系统钥匙串），不会上传。命理解读仅供自我探索参考，请理性看待，命由己造。")
                        .font(.caption).foregroundColor(.ink3)
                }
                .padding().glassCard(cornerRadius: 12)
            }
            .padding()
        }
        .fileExporter(isPresented: $showExport, document: backupDocument, contentType: .json, defaultFilename: "观己备份") { result in
            if case .success = result { notice = "备份已导出。" }
            backupDocument = nil
        }
        .fileImporter(isPresented: $showImport, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            guard url.startAccessingSecurityScopedResource() else { return }
            defer { url.stopAccessingSecurityScopedResource() }
            do {
                let data = try Data(contentsOf: url)
                let payload = try JSONDecoder().decode(BackupPayload.self, from: data)
                pendingImport = BackupDocument(payload: payload)
                showReplaceConfirm = true
            } catch {
                notice = "备份文件无法读取：\(error.localizedDescription)"
            }
        }
        .confirmationDialog("导入备份将覆盖当前数据？", isPresented: $showReplaceConfirm, titleVisibility: .visible) {
            Button("覆盖导入", role: .destructive) {
                if let doc = pendingImport {
                    store.profiles = doc.payload.profiles
                    store.records = doc.payload.records
                    notice = "已导入 \(doc.payload.profiles.count) 份档案、\(doc.payload.records.count) 条解读记录。"
                }
                pendingImport = nil
            }
            Button("取消", role: .cancel) { pendingImport = nil }
        } message: {
            Text("当前档案与解读记录会被备份文件中的内容替换，请先导出保留现有数据。")
        }
        .alert("操作反馈", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(notice ?? "")
        }
    }

    private func runConnectionTest() {
        guard store.hasKey else { notice = "请先填写 API Key。"; return }
        testingConnection = true
        Task { @MainActor in
            do {
                try await DeepSeekService.shared.testConnection(model: store.model, key: store.apiKey)
                notice = "连接正常，Key 与余额可用。"
            } catch {
                notice = error.localizedDescription
            }
            testingConnection = false
        }
    }

    private func emptyCard(systemImage: String, title: String, hint: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage).font(.largeTitle).foregroundColor(.ink3)
            Text(title).font(.headline).foregroundColor(.ink2)
            Text(hint).font(.subheadline).foregroundColor(.ink3).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 200)
        .softCard()
    }

    private func shortDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "M/d"; return f.string(from: d)
    }

    private func fullDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy/MM/dd"; return f.string(from: d)
    }
}

// MARK: - 备份文件载体
struct BackupPayload: Codable {
    var profiles: [Profile]
    var records: [AnalysisRecord]
    var exportedAt: Date = Date()
}

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var payload: BackupPayload

    init(payload: BackupPayload) { self.payload = payload }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        payload = try JSONDecoder().decode(BackupPayload.self, from: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: try JSONEncoder().encode(payload))
    }
}

// MARK: - 档案编辑
struct ProfileEditView: View {
    @Environment(\.dismiss) var dismiss
    @State var profile: Profile
    let onSave: (Profile) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("基本信息") {
                    TextField("姓名 / 称呼", text: $profile.name)
                    Picker("关系", selection: $profile.relation) {
                        ForEach(["自己","伴侣","朋友","家人","其他"], id: \.self) { Text($0) }
                    }
                    Picker("性别", selection: $profile.gender) {
                        Text("女").tag("女"); Text("男").tag("男")
                    }
                }
                Section("出生信息") {
                    DatePicker("出生日期（公历）", selection: $profile.birthDate, displayedComponents: .date)
                    Picker("出生小时", selection: $profile.birthHour) {
                        ForEach(0..<24, id: \.self) { Text("\($0)时") }
                    }
                    Picker("出生分钟", selection: $profile.birthMinute) {
                        ForEach(0..<60, id: \.self) { Text(String(format:"%02d",$0)) }
                    }
                    TextField("出生地（城市）", text: $profile.birthPlace)
                }
                Section {
                    Text("出生时间越准确，排盘与解读越贴合。若不确定时辰，可留默认中午。")
                    Text("出生地目前仅作为文字背景提供给 AI，本地排盘尚未做真太阳时经度校正。")
                        .foregroundColor(.ink3)
                } footer: {
                    Text("公历输入 · 节气近似排盘")
                }
            }
            .navigationTitle(profile.name.isEmpty ? "新增档案" : "编辑档案")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() }.foregroundColor(.ink3) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { onSave(profile); dismiss() }.foregroundColor(.cinnabar)
                }
            }
        }
    }
}

// MARK: - 历史详情（展示完整多轮对话）
struct HistoryDetailView: View {
    let record: AnalysisRecord
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let d = record.analysisDate {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar").foregroundColor(.gold)
                        Text("分析日期：\(analysisDateString(d))").font(.caption).foregroundColor(.ink3)
                    }
                }
                if !record.question.isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Text("问").font(.caption2.weight(.bold)).foregroundColor(.white)
                            .frame(width: 20, height: 20).background(Color.cinnabar).cornerRadius(6)
                        Text(record.question).font(.subheadline).foregroundColor(.ink2)
                    }
                    .padding(12).glassCard(cornerRadius: 12)
                }
                MarkdownView(text: record.result)
                    .padding(16).glassCard(cornerRadius: 16)

                ForEach(record.conversations) { conv in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top, spacing: 8) {
                            Text("追问").font(.caption2.weight(.bold)).foregroundColor(.white)
                                .frame(width: 36, height: 20).background(Color.jade).cornerRadius(6)
                            Text(conv.question).font(.subheadline).foregroundColor(.ink2)
                        }
                        MarkdownView(text: conv.answer)
                            .padding(14).glassCard(cornerRadius: 14)
                    }
                }
            }
            .padding()
        }
        .background(AmbientBackground())
        .navigationTitle(record.title).navigationBarTitleDisplayMode(.inline)
    }

    private func analysisDateString(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月d日"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: d)
    }
}
