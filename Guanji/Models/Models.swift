import Foundation
import SwiftUI

// MARK: - 档案（用户录入的出生信息）
struct Profile: Codable, Identifiable {
    var id: UUID = UUID()
    var name: String = ""
    var gender: String = "女"          // 女 / 男
    var birthDate: Date = Date()       // 出生公历日期
    var birthHour: Int = 12            // 出生小时 0-23
    var birthMinute: Int = 0
    var birthPlace: String = ""        // 出生地（用于真太阳时参考）
    var relation: String = "自己"      // 自己 / 伴侣 / 朋友 / 家人
    var note: String = ""
}

// MARK: - 分析类型
enum AnalysisType: String, CaseIterable, Codable, Identifiable {
    case bazi        = "八字全解"
    case ziwei       = "紫微斗数"
    case loveMatch   = "感情合盘"
    case socialMatch = "人际合盘"
    case liuyao      = "六爻解读"
    case qimen       = "奇门遁甲"
    case naming      = "起名"
    case dream       = "解梦"
    case fengshui    = "室内风水"
    case dayFortune  = "每日运势"
    case yearFortune = "年度运势"
    case custom      = "自由提问"

    var id: String { rawValue }

    var group: String {
        switch self {
        case .bazi, .ziwei:                 return "看自己"
        case .loveMatch, .socialMatch:      return "看他人"
        case .liuyao, .qimen, .custom:      return "问结果"
        default:                            return "工具"
        }
    }

    var icon: String {
        switch self {
        case .bazi:        return "八"
        case .ziwei:       return "紫"
        case .loveMatch:   return "❤"
        case .socialMatch: return "合"
        case .liuyao:      return "爻"
        case .qimen:       return "奇"
        case .naming:      return "名"
        case .dream:       return "梦"
        case .fengshui:    return "宅"
        case .dayFortune:  return "日"
        case .yearFortune: return "年"
        case .custom:      return "问"
        }
    }

    var tint: Color {
        switch self.group {
        case "看自己": return .cinnabar
        case "看他人": return .purple
        case "问结果": return .gold
        default:       return .jade
        }
    }

    /// 是否需要第二个人（合盘）
    var needsPair: Bool {
        self == .loveMatch || self == .socialMatch
    }
}

// MARK: - 多轮追问条目（持久化）
struct Conversation: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var question: String
    var answer: String
}

// MARK: - 分析记录
struct AnalysisRecord: Codable, Identifiable {
    var id: UUID = UUID()
    var type: AnalysisType
    var title: String
    var question: String = ""          // 用户提问/场景
    var result: String                 // DeepSeek 返回的解读（Markdown）
    var createdAt: Date = Date()
    var profileNames: String = ""
    var isFavorite: Bool = false
    var conversations: [Conversation] = []   // 多轮追问历史
    var analysisDate: Date? = nil            // 万年历选中的分析日期

    // 自定义解码：新增字段用 decodeIfPresent，保证旧版本存档可直接升级、历史不丢失
    enum CodingKeys: String, CodingKey {
        case id, type, title, question, result, createdAt, profileNames, isFavorite, conversations, analysisDate
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        type = try c.decode(AnalysisType.self, forKey: .type)
        title = try c.decode(String.self, forKey: .title)
        question = try c.decodeIfPresent(String.self, forKey: .question) ?? ""
        result = try c.decode(String.self, forKey: .result)
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        profileNames = try c.decodeIfPresent(String.self, forKey: .profileNames) ?? ""
        isFavorite = try c.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
        conversations = try c.decodeIfPresent([Conversation].self, forKey: .conversations) ?? []
        analysisDate = try c.decodeIfPresent(Date.self, forKey: .analysisDate)
    }

    // 保留成员构造器（自定义 init(from:) 会覆盖合成的构造器）
    init(
        id: UUID = UUID(), type: AnalysisType, title: String, question: String = "",
        result: String, createdAt: Date = Date(), profileNames: String = "",
        isFavorite: Bool = false, conversations: [Conversation] = [], analysisDate: Date? = nil
    ) {
        self.id = id
        self.type = type
        self.title = title
        self.question = question
        self.result = result
        self.createdAt = createdAt
        self.profileNames = profileNames
        self.isFavorite = isFavorite
        self.conversations = conversations
        self.analysisDate = analysisDate
    }
}

// MARK: - 四柱（八字排盘结果）
struct Pillar {
    var gan: String   // 天干
    var zhi: String   // 地支
    var ganWuXing: String
    var zhiWuXing: String
    var description: String { "\(gan)\(zhi)" }
}

struct BaziChart {
    var year: Pillar
    var month: Pillar
    var day: Pillar
    var hour: Pillar
    var lunarDate: String       // 农历描述（简化）
    var shengXiao: String       // 生肖
    var dayMaster: String { day.gan }
    var wuXingCount: [String: Int]

    /// 拼成给 AI 的结构化描述
    func aiDescription() -> String {
        """
        四柱：\(year.description)年 \(month.description)月 \(day.description)日 \(hour.description)时
        日主：\(dayMaster)
        生肖：\(shengXiao)
        五行分布：\(wuXingCount.map { "\($0.key)\($0.value)" }.joined(separator: "、"))
        农历：\(lunarDate)
        """
    }
}
