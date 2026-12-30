import Foundation
import UIKit
import Combine

enum SettingTarget {
    case lowPower
    case backgroundRefresh
    case motion
    case appSettings
}

final class BoostManager: ObservableObject {
    @Published var isBoosting = false
    @Published var freedMB: Double = 0
    @Published var lastBoostDate: Date?
    @Published var boostCount: Int = 0

    func runBoost() {
        guard !isBoosting else { return }
        isBoosting = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let freed = BoostManager.clearCaches()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                guard let self = self else { return }
                self.freedMB = freed
                self.boostCount += 1
                self.isBoosting = false
                self.lastBoostDate = Date()
            }
        }
    }

    // MARK: - Cache clearing

    private static func directorySize(_ url: URL) -> Double {
        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles],
            errorHandler: nil
        ) else { return 0 }
        var total: Double = 0
        for case let fileURL as URL in enumerator {
            if let values = try? fileURL.resourceValues(forKeys: [.fileSizeKey]),
               let size = values.fileSize {
                total += Double(size)
            }
        }
        return total
    }

    private static func clearCaches() -> Double {
        let fm = FileManager.default
        var freed: Double = 0

        URLCache.shared.removeAllCachedResponses()

        let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let tmp = fm.temporaryDirectory
        for dir in [caches, tmp] {
            let before = directorySize(dir)
            if let items = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: []) {
                for item in items {
                    try? fm.removeItem(at: item)
                }
            }
            let after = directorySize(dir)
            freed += max(0, before - after)
        }
        return freed / 1_048_576.0
    }

    // MARK: - Open Settings panes (falls back to this app's settings page)

    func openSetting(_ target: SettingTarget) {
        let candidates: [String]
        switch target {
        case .lowPower:
            candidates = ["App-prefs:root=BATTERY_USAGE", "App-prefs:root=BATTERY"]
        case .backgroundRefresh:
            candidates = ["App-prefs:root=GENERAL&path=BACKGROUND_APP_REFRESH"]
        case .motion:
            candidates = ["App-prefs:root=ACCESSIBILITY&path=MOTION"]
        case .appSettings:
            candidates = [UIApplication.openSettingsURLString]
        }
        BoostManager.tryOpen(candidates)
    }

    private static func tryOpen(_ candidates: [String]) {
        guard let first = candidates.first, let url = URL(string: first) else {
            openOwnSettings()
            return
        }
        DispatchQueue.main.async {
            UIApplication.shared.open(url, options: [:]) { ok in
                if !ok {
                    let rest = Array(candidates.dropFirst())
                    if rest.isEmpty {
                        openOwnSettings()
                    } else {
                        tryOpen(rest)
                    }
                }
            }
        }
    }

    private static func openOwnSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            DispatchQueue.main.async {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        }
    }
}
