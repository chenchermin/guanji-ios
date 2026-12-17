import Foundation
import SwiftUI

// MARK: - 本地数据存储（个人自用，无需云端）
@MainActor
final class Store: ObservableObject {
    static let shared = Store()

    @Published var apiKey: String {
        didSet { UserDefaults.standard.set(apiKey, forKey: "apikey") }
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
    @AppStorage("autoBazi") var autoBazi: Bool = true

    private let defaults = UserDefaults.standard

    init() {
        self.apiKey = UserDefaults.standard.string(forKey: "apikey") ?? ""
        self.model = UserDefaults.standard.string(forKey: "model") ?? "deepseek-chat"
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
