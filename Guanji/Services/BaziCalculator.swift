import Foundation

// MARK: - 八字排盘引擎（基于公历，含节气近似，个人自用参考）
struct BaziCalculator {

    static let gan = ["甲","乙","丙","丁","戊","己","庚","辛","壬","癸"]
    static let zhi = ["子","丑","寅","卯","辰","巳","午","未","申","酉","戌","亥"]
    static let ganWu = ["木","木","火","火","土","土","金","金","水","水"]
    static let zhiWu = ["水","土","木","木","土","火","火","土","金","金","土","水"]
    static let shengXiao = ["鼠","牛","虎","兔","龙","蛇","马","羊","猴","鸡","狗","猪"]

    /// 农历月 -> 寅月为第1个月的节气映射（简化：以公历节气日期近似）
    /// 立春~惊蛰=寅月, 惊蛰~清明=卯月 ...
    private static let solarTermMonthStart = [
        (month: 2, day: 4),   // 立春 -> 寅
        (month: 3, day: 6),   // 惊蛰 -> 卯
        (month: 4, day: 5),   // 清明 -> 辰
        (month: 5, day: 6),   // 立夏 -> 巳
        (month: 6, day: 6),   // 芒种 -> 午
        (month: 7, day: 7),   // 小暑 -> 未
        (month: 8, day: 7),   // 立秋 -> 申
        (month: 9, day: 8),   // 白露 -> 酉
        (month: 10, day: 8),  // 寒露 -> 戌
        (month: 11, day: 7),  // 立冬 -> 亥
        (month: 12, day: 7),  // 大雪 -> 子
        (month: 1, day: 6)    // 小寒 -> 丑
    ]

    static func calculate(date: Date, hour: Int, minute: Int) -> BaziChart {
        let cal = Calendar(identifier: .gregorian)
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        let year = comps.year ?? 2000
        let month = comps.month ?? 1
        let day = comps.day ?? 1

        // 日柱：以 1900-01-01 为甲戌日(基准序号10) 起的儒略日推算
        let jdn = julianDay(year: year, month: month, day: day)
        let dayIndex = ((10 + (jdn - julianDay(year: 1900, month: 1, day: 1))) % 60 + 60) % 60
        let dayGan = dayIndex % 10
        let dayZhi = dayIndex % 12

        // 年柱：以立春为界
        let beforeLiChun = (month < 2) || (month == 2 && day < 4)
        let baziYear = beforeLiChun ? year - 1 : year
        let yearIndex = ((baziYear - 4) % 60 + 60) % 60
        let yearGan = yearIndex % 10
        let yearZhi = yearIndex % 12

        // 月柱：按节气近似确定月支序号(寅=2起)，再由年干推月干
        let monthZhiIdx = ganzhiMonthIndex(month: month, day: day)
        let monthGanIdx = (yearGan % 5) * 2 + ((monthZhiIdx - 2 + 12) % 12)
        let mg = monthGanIdx % 10

        // 时柱：23-1点为子时
        let hourZhi = ((hour + 1) / 2) % 12
        let hourGan = ((dayGan % 5) * 2 + hourZhi) % 10

        let yP = Pillar(gan: gan[yearGan], zhi: zhi[yearZhi], ganWuXing: ganWu[yearGan], zhiWuXing: zhiWu[yearZhi])
        let mP = Pillar(gan: gan[mg], zhi: zhi[monthZhiIdx], ganWuXing: ganWu[mg], zhiWuXing: zhiWu[monthZhiIdx])
        let dP = Pillar(gan: gan[dayGan], zhi: zhi[dayZhi], ganWuXing: ganWu[dayGan], zhiWuXing: zhiWu[dayZhi])
        let hP = Pillar(gan: gan[hourGan], zhi: zhi[hourZhi], ganWuXing: ganWu[hourGan], zhiWuXing: zhiWu[hourZhi])

        // 五行统计
        var count: [String: Int] = ["木":0,"火":0,"土":0,"金":0,"水":0]
        for p in [yP, mP, dP, hP] {
            count[p.ganWuXing, default: 0] += 1
            count[p.zhiWuXing, default: 0] += 1
        }

        // 生肖按立春年
        let animal = shengXiao[yearZhi]
        let lunarDesc = "\(baziYear)年（立春后）· 节气近似排盘"

        return BaziChart(
            year: yP, month: mP, day: dP, hour: hP,
            lunarDate: lunarDesc, shengXiao: animal,
            wuXingCount: count
        )
    }

    /// 由公历月日推算地支序号（寅=2）
    private static func ganzhiMonthIndex(month: Int, day: Int) -> Int {
        // 先取公历月对应的基础支，再根据节气前后微调
        // 公历2月立春后=寅(2),3月=卯(3)...1月小寒后=丑(1)
        var idx = month % 12       // 2->2(寅) ... 12->0(子),1->1(丑)
        // 若在节气日之前，则退回上一个月的支
        for st in solarTermMonthStart where st.month == month {
            if day < st.day { idx = (idx - 1 + 12) % 12 }
            break
        }
        return idx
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
