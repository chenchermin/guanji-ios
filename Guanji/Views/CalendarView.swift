import SwiftUI

// MARK: - 万年历（今日运势入口）
struct CalendarView: View {
    @EnvironmentObject var store: Store
    @State private var month: Date = Date()
    @State private var selected: Date = Date()
    @State private var activeAnalysis: AnalysisType? = nil

    private let cal = Calendar(identifier: .gregorian)
    private let weekdays = ["日","一","二","三","四","五","六"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("万年历").font(.song(28, weight: .bold)).foregroundColor(.ink)
                        .padding(.top, 4)

                    // 月份卡
                    VStack(spacing: 14) {
                        HStack {
                            Button { shiftMonth(-1) } label: { Image(systemName: "chevron.left").foregroundColor(.ink2) }
                            Spacer()
                            Text(monthString).font(.song(20, weight: .semibold)).foregroundColor(.ink)
                            Spacer()
                            Button { shiftMonth(1) } label: { Image(systemName: "chevron.right").foregroundColor(.ink2) }
                        }
                        .buttonStyle(.plain)

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                            ForEach(weekdays, id: \.self) { w in
                                Text(w).font(.caption).foregroundColor(w == "日" || w == "六" ? .cinnabar : .ink3)
                            }
                            ForEach(daysInMonth(), id: \.self) { date in
                                if let date = date {
                                    let isSelected = cal.isDate(date, inSameDayAs: selected)
                                    Button {
                                        withAnimation { selected = date }
                                    } label: {
                                        VStack(spacing: 1) {
                                            Text("\(cal.component(.day, from: date))")
                                                .font(.song(16, weight: isSelected ? .bold : .regular))
                                            Text(lunarHint(for: date))
                                                .font(.system(size: 10))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.8)
                                        }
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                        .foregroundColor(isSelected ? .white : (isWeekend(date) ? .cinnabar : .ink))
                                        .background(isSelected ? Color.cinnabar : Color.clear)
                                        .cornerRadius(10)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(dayAccessibilityLabel(date))
                                } else { Spacer().frame(minHeight: 44) }
                            }
                        }
                        // 诚实标注：格内小字为干支/节气，并非农历
                        Text("格内小字为当日干支或节气（非农历日期）")
                            .font(.caption2).foregroundColor(.ink3)
                    }
                    .padding()
                    .glassCard(cornerRadius: 16)

                    // 选中日详情（本地排盘）
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(icon: "", title: "当日干支", tint: .gold)
                        let chart = BaziCalculator.calculate(date: selected, hour: 12, minute: 0)
                        PillarCard(chart: chart)
                        HStack {
                            Text("生肖 \(chart.shengXiao)").font(.caption).foregroundColor(.ink3)
                            Spacer()
                            Text(fullDateString).font(.caption).foregroundColor(.ink3)
                        }
                    }
                    .softCard()

                    // AI 运势入口
                    VStack(spacing: 10) {
                        HStack {
                            SealIcon(text: "日", tint: .cinnabar, size: 44)
                            VStack(alignment: .leading) {
                                Text("让 DeepSeek 看看这天").font(.subheadline.weight(.semibold)).foregroundColor(.ink)
                                Text("结合当日干支，解读运势与行动建议").font(.caption).foregroundColor(.ink3)
                            }
                            Spacer()
                        }
                        Button {
                            activeAnalysis = .dayFortune
                        } label: {
                            Text("生成当日运势").font(.subheadline.weight(.semibold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding().background(Color.cinnabar).cornerRadius(12)
                        }
                    }
                    .softCard()
                }
                .padding()
            }
            .background(AmbientBackground())
            .navigationDestination(item: $activeAnalysis) { type in
                AnalysisView(type: type, analysisDate: selected)
            }
        }
    }

    private var monthString: String {
        let f = DateFormatter(); f.dateFormat = "yyyy年M月"; f.locale = Locale(identifier: "zh_CN")
        return f.string(from: month)
    }
    private var fullDateString: String {
        let f = DateFormatter(); f.dateFormat = "yyyy年M月d日 EEEE"; f.locale = Locale(identifier: "zh_CN")
        return f.string(from: selected)
    }
    private func shiftMonth(_ n: Int) {
        if let m = cal.date(byAdding: .month, value: n, to: month) { month = m }
    }
    private func isWeekend(_ d: Date) -> Bool {
        let w = cal.component(.weekday, from: d); return w == 1 || w == 7
    }
    private func daysInMonth() -> [Date?] {
        guard let range = cal.range(of: .day, in: .month, for: month),
              let first = cal.date(from: cal.dateComponents([.year,.month], from: month)) else { return [] }
        let startWeek = cal.component(.weekday, from: first) - 1
        var arr: [Date?] = Array(repeating: nil, count: startWeek)
        for d in range.lowerBound..<range.upperBound {
            arr.append(cal.date(byAdding: .day, value: d - 1, to: first))
        }
        return arr
    }
    private func lunarHint(for d: Date) -> String {
        let chart = BaziCalculator.calculate(date: d, hour: 12, minute: 0)
        let solar = solarTermName(for: d)
        if let s = solar { return s }
        return "\(chart.day.gan)\(chart.day.zhi)"
    }

    private func dayAccessibilityLabel(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "M月d日"; f.locale = Locale(identifier: "zh_CN")
        return "\(f.string(from: d))，\(lunarHint(for: d))"
    }
    private func solarTermName(for d: Date) -> String? {
        let comps = cal.dateComponents([.month,.day], from: d)
        let terms: [(Int,Int,String)] = [(2,4,"立春"),(3,6,"惊蛰"),(4,5,"清明"),(5,6,"立夏"),(6,6,"芒种"),
            (7,7,"小暑"),(8,7,"立秋"),(9,8,"白露"),(10,8,"寒露"),(11,7,"立冬"),(12,7,"大雪"),(1,6,"小寒"),
            (2,19,"雨水"),(3,21,"春分"),(4,20,"谷雨"),(5,21,"小满"),(6,21,"夏至"),(7,23,"大暑"),
            (8,23,"处暑"),(9,23,"秋分"),(10,24,"霜降"),(11,22,"小雪"),(12,22,"冬至"),(1,20,"大寒")]
        for t in terms where t.0 == comps.month && t.1 == comps.day { return t.2 }
        return nil
    }
}
