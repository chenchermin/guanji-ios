import Foundation

// MARK: - 六爻类型（老阴/老阳为动爻）
enum YaoType: Int, CaseIterable, Identifiable {
    case oldYin = 0      // 三字：老阴，阴动
    case youngYang = 1   // 一背二字：少阳，阳静
    case youngYin = 2    // 二背一字：少阴，阴静
    case oldYang = 3     // 三背：老阳，阳动

    var id: Int { rawValue }
    var name: String {
        switch self {
        case .oldYin: return "老阴 · 动"
        case .youngYang: return "少阳 · 静"
        case .youngYin: return "少阴 · 静"
        case .oldYang: return "老阳 · 动"
        }
    }
    var isYang: Bool { self == .youngYang || self == .oldYang }
    var isMoving: Bool { self == .oldYin || self == .oldYang }
    var lineSymbol: String {
        switch self {
        case .oldYin: return "✕"
        case .youngYang: return "▬▬▬"
        case .youngYin: return "▬ ▬"
        case .oldYang: return "○"
        }
    }
}

struct LiuyaoYao: Identifiable, Equatable {
    /// 0 = 初爻，5 = 上爻
    let position: Int
    let type: YaoType
    var id: Int { position }
    var isYang: Bool { type.isYang }
    var isMoving: Bool { type.isMoving }
}

struct LiuyaoLineDetail: Identifiable {
    /// 1 = 初爻，6 = 上爻
    let position: Int
    let yao: LiuyaoYao
    let shen: String
    let stem: String
    let branch: String
    let branchElement: String
    let liuQin: String
    let wangShuai: String
    var id: Int { position }
}

struct LiuyaoChart {
    let question: String
    let date: Date
    let yao: [LiuyaoYao]
    let changedYao: [LiuyaoYao]
    let benGua: String
    let bianGua: String
    let huGua: String
    let palace: String
    let palaceElement: String
    let isPure: Bool
    let shi: Int
    let ying: Int
    let dayGanZhi: String
    let monthBranch: String
    let details: [LiuyaoLineDetail]

    var movingPositions: [Int] {
        yao.filter { $0.isMoving }.map { $0.position + 1 }
    }

    /// 拼成给 DeepSeek 的结构化排盘描述
    func aiDescription() -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy年M月d日"
        df.locale = Locale(identifier: "zh_CN")
        let palaceNote = isPure ? "八纯卦" : "八宫卦"
        var lines = """
        【六爻真实排盘 · 本地三钱摇卦／手动定爻】
        起卦时间：\(df.string(from: date))｜日辰：\(dayGanZhi)｜月建：\(monthBranch)
        所问之事：\(question.isEmpty ? "（未填写）" : question)
        本卦：\(benGua)（\(palace)宫，\(palaceNote)）
        变卦：\(bianGua)｜互卦：\(huGua)
        世爻：第\(shi)爻｜应爻：第\(ying)爻
        动爻：\(movingPositions.isEmpty ? "无（静卦）" : movingPositions.map { "第\($0)爻" }.joined(separator: "、"))

        本卦六爻（自下而上）：
        """
        for d in details {
            lines += "\n第\(d.position)爻 \(d.yao.type.lineSymbol) \(d.yao.type.name)｜\(d.shen) \(d.stem)\(d.branch)（\(d.branchElement)）· \(d.liuQin) · \(d.wangShuai)"
            if d.position == shi { lines += " ←世" }
            if d.position == ying { lines += " ←应" }
        }
        return lines
    }
}

// MARK: - 八卦与六十四卦
private struct Trigram {
    let name: String
    let lines: [Bool]       // 自下而上三爻
    let element: String
    let innerStem: String
    let outerStem: String
    let innerBranches: [String]
    let outerBranches: [String]
}

enum LiuyaoEngine {

    private static let trigrams: [Trigram] = [
        Trigram(name: "乾", lines: [true,  true,  true],  element: "金", innerStem: "甲", outerStem: "壬",
                innerBranches: ["子","寅","辰"], outerBranches: ["午","申","戌"]),
        Trigram(name: "兑", lines: [true,  true,  false], element: "金", innerStem: "丁", outerStem: "丁",
                innerBranches: ["巳","卯","丑"], outerBranches: ["亥","酉","未"]),
        Trigram(name: "离", lines: [true,  false, true],  element: "火", innerStem: "己", outerStem: "己",
                innerBranches: ["卯","丑","亥"], outerBranches: ["酉","未","巳"]),
        Trigram(name: "震", lines: [true,  false, false], element: "木", innerStem: "庚", outerStem: "庚",
                innerBranches: ["子","寅","辰"], outerBranches: ["午","申","戌"]),
        Trigram(name: "巽", lines: [false, true,  true],  element: "木", innerStem: "辛", outerStem: "辛",
                innerBranches: ["丑","亥","酉"], outerBranches: ["未","巳","卯"]),
        Trigram(name: "坎", lines: [false, true,  false], element: "水", innerStem: "戊", outerStem: "戊",
                innerBranches: ["寅","辰","午"], outerBranches: ["申","戌","子"]),
        Trigram(name: "艮", lines: [false, false, true],  element: "土", innerStem: "丙", outerStem: "丙",
                innerBranches: ["辰","午","申"], outerBranches: ["戌","子","寅"]),
        Trigram(name: "坤", lines: [false, false, false], element: "土", innerStem: "乙", outerStem: "癸",
                innerBranches: ["未","巳","卯"], outerBranches: ["丑","亥","酉"])
    ]

    /// 键 = 上卦名 + 下卦名
    private static let guaNames: [String: String] = [
        "乾乾":"乾为天", "乾兑":"天泽履", "乾离":"天火同人", "乾震":"天雷无妄",
        "乾巽":"天风姤", "乾坎":"天水讼", "乾艮":"天山遁", "乾坤":"天地否",
        "兑乾":"泽天夬", "兑兑":"兑为泽", "兑离":"泽火革", "兑震":"泽雷随",
        "兑巽":"泽风大过", "兑坎":"泽水困", "兑艮":"泽山咸", "兑坤":"泽地萃",
        "离乾":"火天大有", "离兑":"火泽睽", "离离":"离为火", "离震":"火雷噬嗑",
        "离巽":"火风鼎", "离坎":"火水未济", "离艮":"火山旅", "离坤":"火地晋",
        "震乾":"雷天大壮", "震兑":"雷泽归妹", "震离":"雷火丰", "震震":"震为雷",
        "震巽":"雷风恒", "震坎":"雷水解", "震艮":"雷山小过", "震坤":"雷地豫",
        "巽乾":"风天小畜", "巽兑":"风泽中孚", "巽离":"风火家人", "巽震":"风雷益",
        "巽巽":"巽为风", "巽坎":"风水涣", "巽艮":"风山渐", "巽坤":"风地观",
        "坎乾":"水天需", "坎兑":"水泽节", "坎离":"水火既济", "坎震":"水雷屯",
        "坎巽":"水风井", "坎坎":"坎为水", "坎艮":"水山蹇", "坎坤":"水地比",
        "艮乾":"山天大畜", "艮兑":"山泽损", "艮离":"山火贲", "艮震":"山雷颐",
        "艮巽":"山风蛊", "艮坎":"山水蒙", "艮艮":"艮为山", "艮坤":"山地剥",
        "坤乾":"地天泰", "坤兑":"地泽临", "坤离":"地火明夷", "坤震":"地雷复",
        "坤巽":"地风升", "坤坎":"地水师", "坤艮":"地山谦", "坤坤":"坤为地"
    ]

    private static let branchElement: [String: String] = [
        "子":"水","丑":"土","寅":"木","卯":"木","辰":"土","巳":"火",
        "午":"火","未":"土","申":"金","酉":"金","戌":"土","亥":"水"
    ]
    private static let elementOrder = ["木","火","土","金","水"]
    private static let shenByStem: [String: [String]] = [
        "甲":["青龙","朱雀","勾陈","螣蛇","白虎","玄武"],
        "乙":["青龙","朱雀","勾陈","螣蛇","白虎","玄武"],
        "丙":["朱雀","勾陈","螣蛇","白虎","玄武","青龙"],
        "丁":["朱雀","勾陈","螣蛇","白虎","玄武","青龙"],
        "戊":["勾陈","螣蛇","白虎","玄武","青龙","朱雀"],
        "己":["螣蛇","白虎","玄武","青龙","朱雀","勾陈"],
        "庚":["白虎","玄武","青龙","朱雀","勾陈","螣蛇"],
        "辛":["白虎","玄武","青龙","朱雀","勾陈","螣蛇"],
        "壬":["玄武","青龙","朱雀","勾陈","螣蛇","白虎"],
        "癸":["玄武","青龙","朱雀","勾陈","螣蛇","白虎"]
    ]

    /// 京房八宫：每宫八变，返回六爻自下而上对应的 [宫名, 世爻, 应爻]
    private static let palaceTable: [[Bool]: (palace: String, shi: Int, ying: Int)] = {
        var table: [[Bool]: (String, Int, Int)] = [:]
        for tg in trigrams {
            let base = tg.lines + tg.lines
            var current = base
            let shiList = [6, 1, 2, 3, 4, 5, 4, 3]
            for step in 0..<8 {
                let shi = shiList[step]
                let ying = shi > 3 ? shi - 3 : shi + 3
                table[current] = (tg.name, shi, ying)
                switch step {
                case 0...4: current[step].toggle()                  // 一世至五世依次变爻
                case 5:     current[3] = base[3]                    // 五世 → 游魂（四爻复位）
                case 6:     for i in 0..<3 { current[i] = base[i] } // 游魂 → 归魂（下卦复位）
                default:    break
                }
            }
        }
        return table
    }()

    // MARK: 起卦

    /// 三枚铜钱摇一爻：背为阳、字为阴；三背老阳、二背少阴、一背少阳、三字老阴
    static func castOneYao() -> (yao: LiuyaoYao, coins: [Bool], hint: String) {
        let coins = (0..<3).map { _ in Bool.random() }
        let backs = coins.filter { $0 }.count
        let type: YaoType
        let hint: String
        switch backs {
        case 3: type = .oldYang;  hint = "三背 · 老阳动"
        case 2: type = .youngYin; hint = "两背一字 · 少阴静"
        case 1: type = .youngYang; hint = "一背两字 · 少阳静"
        default: type = .oldYin;  hint = "三字 · 老阴动"
        }
        return (LiuyaoYao(position: 0, type: type), coins, hint)
    }

    /// 完整摇六次（初爻至上爻）
    static func castCoins() -> [LiuyaoYao] {
        (0..<6).map { LiuyaoYao(position: $0, type: castOneYao().yao.type) }
    }

    /// 手动定爻（用于复盘或指定卦象），values 按初爻到上爻顺序
    static func manualYao(_ types: [YaoType]) -> [LiuyaoYao] {
        guard types.count == 6 else { return [] }
        return types.enumerated().map { LiuyaoYao(position: $0.offset, type: $0.element) }
    }

    // MARK: 排盘

    static func buildChart(yao: [LiuyaoYao], question: String, date: Date = Date()) -> LiuyaoChart? {
        guard yao.count == 6 else { return nil }
        let benLines = yao.map { $0.isYang }
        let changed = yao.map { LiuyaoYao(position: $0.position, type: $0.isMoving ? ($0.isYang ? .youngYin : .youngYang) : $0.type) }
        let changedLines = changed.map { $0.isYang }
        let huLines = Array(benLines[1...4])   // 二三四爻为下互，三四五爻为上互

        let ben = guaName(lower: Array(benLines[0..<3]), upper: Array(benLines[3..<6]))
        let bian = guaName(lower: Array(changedLines[0..<3]), upper: Array(changedLines[3..<6]))
        let hu = guaName(lower: Array(huLines[0..<3]), upper: Array(huLines[1..<4]))
        let info = palaceTable[benLines] ?? ("乾", 6, 3)
        let palaceTrigram = trigrams.first { $0.name == info.palace } ?? trigrams[0]

        let chart = BaziCalculator.calculate(date: date, hour: 12, minute: 0)
        let dayGan = chart.day.gan
        let dayBranch = chart.day.zhi
        let monthBranch = chart.month.zhi
        let shens = shenByStem[dayGan] ?? shenByStem["甲"]!
        let monthEl = branchElement[monthBranch] ?? "土"
        let dayEl = branchElement[dayBranch] ?? "土"

        let details: [LiuyaoLineDetail] = yao.enumerated().map { idx, line in
            let pos = idx + 1
            let inner = idx < 3
            let tg = inner
                ? trigrams.first { $0.lines == Array(benLines[0..<3]) } ?? palaceTrigram
                : trigrams.first { $0.lines == Array(benLines[3..<6]) } ?? palaceTrigram
            let branch = inner ? tg.innerBranches[idx] : tg.outerBranches[idx - 3]
            let stem = inner ? tg.innerStem : tg.outerStem
            let el = branchElement[branch] ?? "土"
            return LiuyaoLineDetail(
                position: pos, yao: line, shen: shens[idx], stem: stem, branch: branch,
                branchElement: el, liuQin: liuQin(palaceElement: palaceTrigram.element, lineElement: el),
                wangShuai: wangShuai(lineElement: el, monthElement: monthEl, dayElement: dayEl)
            )
        }

        return LiuyaoChart(
            question: question, date: date, yao: yao, changedYao: changed,
            benGua: ben, bianGua: bian, huGua: hu,
            palace: info.palace, palaceElement: palaceTrigram.element,
            isPure: Array(benLines[0..<3]) == Array(benLines[3..<6]),
            shi: info.shi, ying: info.ying,
            dayGanZhi: dayGan + dayBranch, monthBranch: monthBranch,
            details: details
        )
    }

    private static func guaName(lower: [Bool], upper: [Bool]) -> String {
        let low = trigrams.first { $0.lines == lower }?.name ?? "乾"
        let up = trigrams.first { $0.lines == upper }?.name ?? "乾"
        return guaNames[up + low] ?? "\(up)\(low)"
    }

    private static func liuQin(palaceElement: String, lineElement: String) -> String {
        if palaceElement == lineElement { return "兄弟" }
        let idx = elementOrder.firstIndex(of: palaceElement) ?? 0
        let generated = elementOrder[(idx + 1) % 5]
        let controlled = elementOrder[(idx + 2) % 5]
        if lineElement == generated { return "子孙" }     // 我生
        if lineElement == controlled { return "妻财" }    // 我克
        let generatesMe = elementOrder[(idx + 4) % 5]
        if lineElement == generatesMe { return "父母" }   // 生我
        return "官鬼"                                    // 克我
    }

    private static func wangShuai(lineElement: String, monthElement: String, dayElement: String) -> String {
        guard let l = elementOrder.firstIndex(of: lineElement),
              let m = elementOrder.firstIndex(of: monthElement),
              let d = elementOrder.firstIndex(of: dayElement) else { return "平" }

        let monthStatus: String
        if l == m { monthStatus = "月旺" }
        else if l == (m + 1) % 5 { monthStatus = "月相（得月生）" }
        else if m == (l + 1) % 5 { monthStatus = "月休" }
        else if m == (l + 2) % 5 { monthStatus = "月囚（受月克）" }
        else { monthStatus = "月死" }

        let dayStatus: String
        if l == d { dayStatus = "临日" }
        else if l == (d + 1) % 5 { dayStatus = "得日生" }
        else if l == (d + 2) % 5 { dayStatus = "受日克" }
        else { dayStatus = "平日" }
        return monthStatus + " · " + dayStatus
    }
}
