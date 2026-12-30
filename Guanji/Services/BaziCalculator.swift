import Foundation

// MARK: - 八字排盘引擎（公历转干支，含节气近似，个人自用参考）
struct BaziCalculator {

    static let gan = ["甲","乙","丙","丁","戊","己","庚","辛","壬","癸"]
    static let zhi = ["子","丑","寅","卯","辰","巳","午","未","申","酉","戌","亥"]
    static let ganWu = ["木","木","火","火","土","土","金","金","水","水"]
    static let zhiWu = ["水","土","木","木","土","火","火","土","金","金","土","水"]
    static let shengXiao = ["鼠","牛","虎","兔","龙","蛇","马","羊","猴","鸡","狗","猪"]

    /// 21 世纪（2000-2099）二十四节气公历日期近似常数
    /// day = floor(年份后两位 * 0.2422 + C) - floor((年份后两位 - 1) / 4)，误差通常 ±1 天
    private static let termConstants: [(month: Int, day: Int, name: String, constant: Double)] = [
        (1, 5,  "小寒", 5.4055), (1, 20, "大寒", 20.12),
        (2, 4,  "立春", 3.87),   (2, 19, "雨水", 18.73),
        (3, 5,  "惊蛰", 5.63),   (3, 20, "春分", 20.646),
        (4, 4,  "清明", 4.81),   (4, 20, "谷雨", 20.1),
        (5, 5,  "立夏", 5.52),   (5, 21, "小满", 21.04),
        (6, 5,  "芒种", 5.83),   (6, 21, "夏至", 21.37),
        (7, 7,  "小暑", 7.78),   (7, 22, "大暑", 22.85),
        (8, 7,  "立秋", 7.5),    (8, 23, "处暑", 23.13),
        (9, 7,  "白露", 7.94),   (9, 23, "秋分", 23.042),
        (10, 8, "寒露", 8.73),   (10, 23,"霜降", 23.438),
        (11, 7,"立冬", 7.18),    (11, 22,"小雪", 22.36),
        (12, 7,"大雪", 7.09),    (12, 21,"冬至", 21.94)
    ]

    /// 十二「节」与月支对应（寅月起于立春）
    private static let monthJie: [(month: Int, name: String, zhiIndex: Int)] = [
        (2, "立春", 2), (3, "惊蛰", 3), (4, "清明", 4), (5, "立夏", 5),
        (6, "芒种", 6), (7, "小暑", 7), (8, "立秋", 8), (9, "白露", 9),
        (10, "寒露", 10), (11, "立冬", 11), (12, "大雪", 0), (1, "小寒", 1)
    ]

    /// 返回指定公历日期交节的节气名
    static func solarTermName(for date: Date) -> String? {
        let cal = Calendar(identifier: .gregorian)
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        guard let y = comps.year, let m = comps.month, let d = comps.day else { return nil }
        for t in termConstants where t.month == m {
            if termDay(year: y, constant: t.constant) == d { return t.name }
        }
        return nil
    }

    private static func termDay(year: Int, constant: Double) -> Int {
        let y2 = Double(year % 100)
        return Int(floor(y2 * 0.2422 + constant)) - Int(floor((y2 - 1) / 4))
    }

    private static func isAfterLiChun(year: Int, month: Int, day: Int) -> Bool {
        let lichun = termDay(year: year, constant: 3.87)
        return month > 2 || (month == 2 && day >= lichun)
    }

    private static func ganzhiMonthIndex(year: Int, month: Int, day: Int) -> Int {
        guard let jie = monthJie.first(where: { $0.month == month }),
              let tc = termConstants.first(where: { $0.name == jie.name }) else { return 1 }
        let start = termDay(year: year, constant: tc.constant)
        return day >= start ? jie.zhiIndex : (jie.zhiIndex - 1 + 12) % 12
    }

    static func calculate(date: Date, hour: Int, minute: Int) -> BaziChart {
        let cal = Calendar(identifier: .gregorian)
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        let year = comps.year ?? 2000
        let month = comps.month ?? 1
        let day = comps.day ?? 1

        // 晚子时（23:00 起）日柱进次日，时干随次日日干起
        let dayShift = hour >= 23 ? 1 : 0
        let dayJDN = julianDay(year: year, month: month, day: day) + dayShift

        // 日柱：以 1900-01-01 甲戌日（六十甲子序号 10）为基准
        let dayIndex = ((10 + (dayJDN - julianDay(year: 1900, month: 1, day: 1))) % 60 + 60) % 60
        let dayGan = dayIndex % 10
        let dayZhi = dayIndex % 12

        // 年柱：以立春分界
        let baziYear = isAfterLiChun(year: year, month: month, day: day) ? year : year - 1
        let yearIndex = ((baziYear - 4) % 60 + 60) % 60
        let yearGan = yearIndex % 10
        let yearZhi = yearIndex % 12

        // 月柱：节气定月支，五虎遁定月干（甲己丙寅，基准须 +2）
        let monthZhiIdx = ganzhiMonthIndex(year: year, month: month, day: day)
        let monthGanIdx = ((yearGan % 5) * 2 + 2 + ((monthZhiIdx - 2 + 12) % 12)) % 10

        // 时柱：23-1 点为子时，五鼠遁（甲己还加甲）
        let hourZhi = ((hour + 1) / 2) % 12
        let hourGan = ((dayGan % 5) * 2 + hourZhi) % 10

        let yP = Pillar(gan: gan[yearGan], zhi: zhi[yearZhi], ganWuXing: ganWu[yearGan], zhiWuXing: zhiWu[yearZhi])
        let mP = Pillar(gan: gan[monthGanIdx], zhi: zhi[monthZhiIdx], ganWuXing: ganWu[monthGanIdx], zhiWuXing: zhiWu[monthZhiIdx])
        let dP = Pillar(gan: gan[dayGan], zhi: zhi[dayZhi], ganWuXing: ganWu[dayGan], zhiWuXing: zhiWu[dayZhi])
        let hP = Pillar(gan: gan[hourGan], zhi: zhi[hourZhi], ganWuXing: ganWu[hourGan], zhiWuXing: zhiWu[hourZhi])

        var count: [String: Int] = ["木":0,"火":0,"土":0,"金":0,"水":0]
        for p in [yP, mP, dP, hP] {
            count[p.ganWuXing, default: 0] += 1
            count[p.zhiWuXing, default: 0] += 1
        }

        let animal = shengXiao[yearZhi]
        let lunarDesc = "\(baziYear)年（立春分界）· 节气近似排盘"
        return BaziChart(
            year: yP, month: mP, day: dP, hour: hP,
            lunarDate: lunarDesc, shengXiao: animal,
            wuXingCount: count
        )
    }

    /// 儒略日数
    private static func julianDay(year: Int, month: Int, day: Int) -> Int {
        var y = year, m = month
        if m <= 2 { y -= 1; m += 12 }
        let a = y / 100
        let b = 2 - a + a / 4
        return Int(floor(365.25 * Double(y + 4716))) + Int(floor(30.6001 * Double(m + 1))) + day + b - 1524
    }
}
