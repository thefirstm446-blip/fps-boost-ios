import Foundation
import Combine

final class ReportStore: ObservableObject {
    @Published private(set) var reports: [OptimizationReport] = []

    private let key = "fpsbooster.reports.v2"

    init() {
        load()
    }

    var latest: OptimizationReport? {
        reports.first
    }

    func add(_ report: OptimizationReport) {
        reports.insert(report, at: 0)
        if reports.count > 20 {
            reports = Array(reports.prefix(20))
        }
        save()
    }

    func clear() {
        reports = []
        save()
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(reports) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let list = try? decoder.decode([OptimizationReport].self, from: data) {
            reports = list
        }
    }
}
