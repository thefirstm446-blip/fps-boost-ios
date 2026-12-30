import Foundation
import UIKit

enum SystemActions {
    // MARK: - Settings

    static func openSetting(_ target: SettingTarget) {
        var urls = target.urls
        if !urls.contains(UIApplication.openSettingsURLString) {
            urls.append(UIApplication.openSettingsURLString)
        }
        tryOpen(urls)
    }

    static func openOwnSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        DispatchQueue.main.async {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }

    private static func tryOpen(_ candidates: [String]) {
        guard let first = candidates.first, let url = URL(string: first) else {
            openOwnSettings()
            return
        }
        DispatchQueue.main.async {
            UIApplication.shared.open(url, options: [:]) { success in
                if !success {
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

    // MARK: - Shortcuts

    /// ค่าเริ่มต้น = ปิด แอปจะไม่เด้งออกไปแอป Shortcuts เองจนกว่าผู้ใช้จะเปิดสวิตช์
    static let shortcutAutoRunKey = "fpsbooster.shortcutAutoRun"

    static var shortcutAutoRunEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: shortcutAutoRunKey) }
        set { UserDefaults.standard.set(newValue, forKey: shortcutAutoRunKey) }
    }

    /// ส่งคำสั่ง Shortcut เฉพาะเมื่อผู้ใช้เปิดสวิตช์ไว้และมีแอป Shortcuts
    @discardableResult
    static func runShortcutIfEnabled(named name: String) -> Bool {
        guard shortcutAutoRunEnabled, shortcutsInstalled else { return false }
        return runShortcut(named: name)
    }

    static var shortcutsInstalled: Bool {
        guard let url = URL(string: "shortcuts://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    @discardableResult
    static func runShortcut(named name: String) -> Bool {
        let encoded = name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? name
        guard let url = URL(string: "shortcuts://run-shortcut?name=\(encoded)") else { return false }
        DispatchQueue.main.async {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        return shortcutsInstalled
    }

    // MARK: - App cache (this app only)

    static func directorySize(_ url: URL) -> Double {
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

    static func appCacheBytes() -> Double {
        let fm = FileManager.default
        let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let tmp = fm.temporaryDirectory
        return directorySize(caches) + directorySize(tmp)
    }

    /// ล้างแคช URLCache และไฟล์ใน Cache/Temp ของแอปนี้เท่านั้น คืนค่า MB ที่ล้างได้จริง
    @discardableResult
    static func clearAppCache() -> Double {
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
}
