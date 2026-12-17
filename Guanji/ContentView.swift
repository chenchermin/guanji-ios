import SwiftUI

struct ContentView: View {
    @State private var tab = 0
    /// 由首页引导卡触发：跳到「我的」的设置分段
    @State private var profileInitialTab = 0

    var body: some View {
        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label("首页", systemImage: "house.fill") }.tag(0)
            CalendarView()
                .tabItem { Label("万年历", systemImage: "calendar") }.tag(1)
            StudyView()
                .tabItem { Label("学习", systemImage: "book.fill") }.tag(2)
            ProfileView(initialTab: $profileInitialTab)
                .tabItem { Label("我的", systemImage: "person.fill") }.tag(3)
        }
        .tint(.cinnabar)
        .onReceive(NotificationCenter.default.publisher(for: .openSettings)) { _ in
            profileInitialTab = 2   // 设置分段
            tab = 3                 // 我的
        }
    }
}

// MARK: - 学习页（内置命理知识速查 + 使用引导）
struct StudyView: View {
    private let topics: [(String, String, String)] = [
        ("八", "什么是八字？", "八字以出生的年、月、日、时四柱干支构成，共八个字，用来分析一个人在天地时序中的位置与五行偏颇。观己会自动为你排盘，AI 再用白话解读。"),
        ("五", "五行怎么看？", "木火土金水代表五类能量。看分布是否均衡、日主喜忌，是八字分析的基础。观己会用可视化柱状图帮你直观看到自己的五行分布。"),
        ("合", "合盘的原理", "合盘比较两人的命盘互动，看五行互补、性格契合与潜在摩擦，帮助你更好地理解关系，而不是简单地判定'配不配'。"),
        ("时", "为何要准确时辰", "时柱影响性格细节与晚年运势，也关系到子女、事业等宫位。出生时间误差超过两小时，排盘结果会有明显差异。"),
        ("理", "理性看待命理", "命理是认识自己的一种视角，不是命运定论。观己始终坚持正向引导：了解倾向，发挥优势，主动选择，命由己造。")
    ]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("学习").font(.song(28, weight: .bold)).foregroundColor(.ink)
                        Text("读懂方法，才是真的「看清自己」").font(.subheadline).foregroundColor(.ink3)
                    }
                    ForEach(topics, id: \.1) { item in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                SealIcon(text: item.0, tint: .jade, size: 40)
                                Text(item.1).font(.song(18, weight: .semibold)).foregroundColor(.ink)
                            }
                            Text(item.2).font(.songBody(15)).foregroundColor(.ink2).lineSpacing(4)
                        }
                        .padding(16).glassCard(cornerRadius: 16)
                    }
                }
                .padding()
            }
            .background(AmbientBackground())
            .navigationTitle("学习").navigationBarTitleDisplayMode(.inline)
        }
    }
}
