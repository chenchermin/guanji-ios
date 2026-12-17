import Foundation
import SwiftUI
import Security

// MARK: - Keychain 安全存储（API Key 不再明文落 UserDefaults）
enum KeychainStore {
    static let service = "com.guanji.app"
    static let key = "deepseek.apikey"

    static func save(_ value: String) {
        guard let data = value.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
        let add: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        SecItemAdd(add as CFDictionary, nil)
    }

    static func load() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let str = String(data: data, encoding: .utf8) else { return "" }
        return str
    }

    /// 迁移：把旧版明文 Key 读出来并写进 Keychain
    static func migrateLegacyKeyIfNeeded() -> String {
        let legacy = UserDefaults.standard.string(forKey: "apikey") ?? ""
        if !legacy.isEmpty {
            save(legacy)
            UserDefaults.standard.removeObject(forKey: "apikey")
        }
        return legacy
    }
}

// MARK: - 本地数据存储（个人自用，无需云端）
@MainActor
final class Store: ObservableObject {
    static let shared = Store()

    @Published var apiKey: String {
        didSet { KeychainStore.save(apiKey) }
    }
    @Published var model: String {
        didSet { UserDefaults.standard.set(model, forKey: "model") }
    }
    @Published var profiles: [Profile] {
        didSet { save(profiles, forKey: "profiles") }
    }
    @Published var records: [AnalysisRecord] {
        didSet { save(records, forKey: "records") }
    }
    /// 外观覆盖：0=跟随系统 1=浅色宣纸 2=深色夜读
    @Published var appearance: Int {
        didSet { UserDefaults.standard.set(appearance, forKey: "appearance") }
    }
    @AppStorage("autoBazi") var autoBazi: Bool = true

    var colorScheme: ColorScheme? {
        switch appearance {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }

    private let defaults = UserDefaults.standard

    init() {
        _ = KeychainStore.migrateLegacyKeyIfNeeded()
        self.apiKey = KeychainStore.load()
        self.model = UserDefaults.standard.string(forKey: "model") ?? "deepseek-chat"
        self.appearance = UserDefaults.standard.integer(forKey: "appearance")
        self.profiles = Self.load(forKey: "profiles") ?? []
        self.records = Self.load(forKey: "records") ?? []
    }

    private func save<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    private static func load<T: Decodable>(forKey key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    // MARK: 档案操作
    func addProfile(_ p: Profile) { profiles.append(p) }
    func updateProfile(_ p: Profile) {
        guard let i = profiles.firstIndex(where: { $0.id == p.id }) else { return }
        profiles[i] = p
    }
    func deleteProfile(_ p: Profile) {
        profiles.removeAll { $0.id == p.id }
    }

    // MARK: 记录操作
    func addRecord(_ r: AnalysisRecord) { records.insert(r, at: 0) }
    func updateRecord(_ r: AnalysisRecord) {
        guard let i = records.firstIndex(where: { $0.id == r.id }) else { return }
        records[i] = r
    }
    func toggleFavorite(_ r: AnalysisRecord) {
        guard let i = records.firstIndex(where: { $0.id == r.id }) else { return }
        records[i].isFavorite.toggle()
    }
    func deleteRecord(_ r: AnalysisRecord) {
        records.removeAll { $0.id == r.id }
    }
    func clearAllRecords() { records.removeAll() }

    var hasKey: Bool { !apiKey.trimmingCharacters(in: .whitespaces).isEmpty }
}
