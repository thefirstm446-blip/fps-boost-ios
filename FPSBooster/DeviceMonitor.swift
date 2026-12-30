import Foundation
import UIKit
import Combine
import QuartzCore
import Network
import UserNotifications

final class DeviceMonitor: NSObject, ObservableObject {
    // Display refresh (measured on this app's screen, not in-game FPS)
    @Published var refreshRate: Double = 0
    @Published var maxHz: Int = 60
    @Published var refreshHistory: [Double] = []

    // Device
    @Published var deviceModel: String = ""
    @Published var iosVersion: String = ""

    // Battery / power / thermal
    @Published var batteryLevel: Int = 0
    @Published var batteryStateText: String = ""
    @Published var isCharging: Bool = false
    @Published var lowPowerMode: Bool = false
    @Published var thermalState: ProcessInfo.ThermalState = .nominal

    // Storage / memory
    @Published var storageFreeGB: Double = 0
    @Published var storageTotalGB: Double = 0
    @Published var memoryUsedMB: Double = 0
    @Published var memoryTotalMB: Double = 0
    @Published var appCacheMB: Double = 0

    // Network
    @Published var networkConnected: Bool = false
    @Published var networkType: String = "กำลังตรวจสอบ"
    @Published var isExpensive: Bool = false
    @Published var pingMs: Double? = nil
    @Published var pingHistory: [Double] = []
    @Published var isPinging: Bool = false

    // Settings / system state
    @Published var notificationStatus: String = "ยังไม่ทราบ"
    @Published var notificationsAllowed: Bool = false
    @Published var reduceMotion: Bool = false
    @Published var reduceTransparency: Bool = false
    @Published var backgroundRefreshOn: Bool = false
    @Published var screenBrightness: Double = 0
    @Published var uptimeHours: Double = 0
    @Published var shortcutsAvailable: Bool = false

    private var displayLink: CADisplayLink?
    private var frameCount = 0
    private var lastTick: CFTimeInterval = 0
    private var cancellables = Set<AnyCancellable>()
    private let pathMonitor = NWPathMonitor()

    override init() {
        super.init()
        UIDevice.current.isBatteryMonitoringEnabled = true
        refresh()
        refreshNotificationStatus()
        bind()
        startDisplayLink()
        startNetworkMonitor()
    }

    deinit {
        displayLink?.invalidate()
        pathMonitor.cancel()
    }

    // MARK: - Bindings

    private func bind() {
        let nc = NotificationCenter.default

        nc.publisher(for: .NSProcessInfoPowerStateDidChange)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)

        nc.publisher(for: ProcessInfo.thermalStateDidChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)

        nc.publisher(for: UIApplication.didBecomeActiveNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.startDisplayLink()
                self?.refresh()
                self?.refreshNotificationStatus()
            }
            .store(in: &cancellables)

        nc.publisher(for: UIApplication.willResignActiveNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.stopDisplayLink() }
            .store(in: &cancellables)

        nc.publisher(for: UIDevice.batteryLevelDidChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)

        nc.publisher(for: UIDevice.batteryStateDidChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)

        nc.publisher(for: UIAccessibility.reduceMotionStatusDidChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)

        nc.publisher(for: UIAccessibility.reduceTransparencyStatusDidChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)
    }

    // MARK: - Refresh

    func refresh() {
        maxHz = max(UIScreen.main.maximumFramesPerSecond, 60)
        lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        thermalState = ProcessInfo.processInfo.thermalState
        reduceMotion = UIAccessibility.isReduceMotionEnabled
        reduceTransparency = UIAccessibility.isReduceTransparencyEnabled
        backgroundRefreshOn = UIApplication.shared.backgroundRefreshStatus == .available
        screenBrightness = Double(UIScreen.main.brightness)
        shortcutsAvailable = SystemActions.shortcutsInstalled

        let level = UIDevice.current.batteryLevel
        batteryLevel = level < 0 ? 0 : Int((level * 100).rounded())

        switch UIDevice.current.batteryState {
        case .charging:
            isCharging = true
            batteryStateText = "กำลังชาร์จ"
        case .full:
            isCharging = true
            batteryStateText = "ชาร์จเต็ม"
        case .unplugged:
            isCharging = false
            batteryStateText = "ใช้แบตเตอรี่"
        default:
            isCharging = false
            batteryStateText = "ไม่ทราบสถานะ"
        }

        uptimeHours = ProcessInfo.processInfo.systemUptime / 3600.0
        memoryUsedMB = DeviceMonitor.usedMemoryMB()
        memoryTotalMB = Double(ProcessInfo.processInfo.physicalMemory) / 1_048_576.0
        appCacheMB = SystemActions.appCacheBytes() / 1_048_576.0
        deviceModel = DeviceMonitor.friendlyName()
        iosVersion = UIDevice.current.systemVersion

        if let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
           let total = attrs[.systemSize] as? NSNumber,
           let free = attrs[.systemFreeSize] as? NSNumber {
            storageTotalGB = total.doubleValue / 1_073_741_824.0
            storageFreeGB = free.doubleValue / 1_073_741_824.0
        }
    }

    func refreshNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            let allowed = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
            let text: String
            switch settings.authorizationStatus {
            case .authorized: text = "อนุญาตแล้ว"
            case .denied: text = "ถูกปิด"
            case .notDetermined: text = "ยังไม่ได้ขอ"
            case .provisional: text = "อนุญาตแบบเงียบ"
            case .ephemeral: text = "ชั่วคราว"
            @unknown default: text = "ไม่ทราบ"
            }
            DispatchQueue.main.async {
                self?.notificationsAllowed = allowed
                self?.notificationStatus = text
            }
        }
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] _, _ in
            self?.refreshNotificationStatus()
        }
    }

    // MARK: - Network

    private func startNetworkMonitor() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let connected = path.status == .satisfied
            var type = "ไม่ทราบ"
            if path.usesInterfaceType(.wifi) {
                type = "Wi-Fi"
            } else if path.usesInterfaceType(.cellular) {
                type = "cellular"
            } else if path.usesInterfaceType(.wiredEthernet) {
                type = "LAN"
            } else if connected {
                type = "อื่น ๆ"
            } else {
                type = "ออฟไลน์"
            }
            let expensive = path.isExpensive
            DispatchQueue.main.async {
                self?.networkConnected = connected
                self?.networkType = type
                self?.isExpensive = expensive
            }
        }
        pathMonitor.start(queue: DispatchQueue(label: "fpsbooster.network"))
    }

    /// วัดเวลาไปกลับจริงด้วย HTTPS GET ไปยังหน้าทดสอบของ Apple
    func ping() {
        guard !isPinging else { return }
        guard let url = URL(string: "https://www.apple.com/library/test/success.html") else { return }
        isPinging = true
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 5)
        request.httpMethod = "GET"
        let start = CFAbsoluteTimeGetCurrent()
        URLSession.shared.dataTask(with: request) { [weak self] _, response, error in
            let elapsed = (CFAbsoluteTimeGetCurrent() - start) * 1000.0
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isPinging = false
                if let http = response as? HTTPURLResponse, error == nil, http.statusCode < 500 {
                    self.pingMs = elapsed
                    self.pingHistory.append(elapsed)
                    if self.pingHistory.count > 24 {
                        self.pingHistory.removeFirst()
                    }
                } else {
                    self.pingMs = nil
                }
            }
        }.resume()
    }

    // MARK: - Display refresh meter

    private func startDisplayLink() {
        stopDisplayLink()
        lastTick = 0
        frameCount = 0
        let link = CADisplayLink(target: self, selector: #selector(onFrame(_:)))
        let hz = Float(maxHz)
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: hz, preferred: hz)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
        refreshRate = 0
    }

    @objc private func onFrame(_ link: CADisplayLink) {
        if lastTick == 0 {
            lastTick = link.timestamp
            frameCount = 0
            return
        }
        frameCount += 1
        let elapsed = link.timestamp - lastTick
        if elapsed >= 0.5 {
            let value = Double(frameCount) / elapsed
            lastTick = link.timestamp
            frameCount = 0
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.refreshRate = value
                self.refreshHistory.append(value)
                if self.refreshHistory.count > 20 {
                    self.refreshHistory.removeFirst()
                }
            }
        }
    }

    // MARK: - Helpers

    var thermalText: String {
        switch thermalState {
        case .nominal: return "ปกติ"
        case .fair: return "เริ่มอุ่น"
        case .serious: return "ร้อน"
        case .critical: return "ร้อนมาก"
        @unknown default: return "ไม่ทราบ"
        }
    }

    var thermalLevel: Int {
        switch thermalState {
        case .nominal: return 0
        case .fair: return 1
        case .serious: return 2
        case .critical: return 3
        @unknown default: return 0
        }
    }

    var thermalRisk: Bool {
        if thermalLevel > 0 { return true }
        if isCharging && (lowPowerMode || screenBrightness > 0.7 || batteryLevel >= 80) { return true }
        return false
    }

    private static func usedMemoryMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.stride / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { ptr -> kern_return_t in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        return Double(info.phys_footprint) / 1_048_576.0
    }

    private static func hardwareIdentifier() -> String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        return mirror.children.reduce("") { partial, element in
            guard let value = element.value as? Int8, value != 0 else { return partial }
            return partial + String(UnicodeScalar(UInt8(value)))
        }
    }

    static func friendlyName() -> String {
        let id = hardwareIdentifier()
        let names: [String: String] = [
            "iPhone12,1": "iPhone 11",
            "iPhone12,3": "iPhone 11 Pro",
            "iPhone12,5": "iPhone 11 Pro Max",
            "iPhone13,1": "iPhone 12 mini",
            "iPhone13,2": "iPhone 12",
            "iPhone13,3": "iPhone 12 Pro",
            "iPhone13,4": "iPhone 12 Pro Max",
            "iPhone14,2": "iPhone 13 Pro",
            "iPhone14,3": "iPhone 13 Pro Max",
            "iPhone14,4": "iPhone 13 mini",
            "iPhone14,5": "iPhone 13",
            "iPhone14,7": "iPhone 14",
            "iPhone14,8": "iPhone 14 Plus",
            "iPhone15,2": "iPhone 14 Pro",
            "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone15,4": "iPhone 15",
            "iPhone15,5": "iPhone 15 Plus",
            "iPhone16,1": "iPhone 15 Pro",
            "iPhone16,2": "iPhone 15 Pro Max",
            "iPhone17,1": "iPhone 16 Pro",
            "iPhone17,2": "iPhone 16 Pro Max",
            "iPhone17,3": "iPhone 16",
            "iPhone17,4": "iPhone 16 Plus",
            "iPhone17,5": "iPhone 16e",
            "iPhone18,1": "iPhone 17 Pro",
            "iPhone18,2": "iPhone 17 Pro Max",
            "iPhone18,3": "iPhone 17",
            "iPhone18,4": "iPhone Air"
        ]
        return names[id] ?? "\(UIDevice.current.model) (\(id))"
    }
}
