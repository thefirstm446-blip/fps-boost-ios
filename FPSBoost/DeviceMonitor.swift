import Foundation
import UIKit
import Combine
import QuartzCore

final class DeviceMonitor: NSObject, ObservableObject {
    @Published var fps: Double = 0
    @Published var maxHz: Int = 60
    @Published var lowPowerMode: Bool = ProcessInfo.processInfo.isLowPowerModeEnabled
    @Published var thermalText: String = "ปกติ"
    @Published var thermalLevel: Int = 0
    @Published var memoryUsedMB: Double = 0
    @Published var memoryTotalMB: Double = 0
    @Published var storageFreeGB: Double = 0
    @Published var storageTotalGB: Double = 0
    @Published var deviceModel: String = ""
    @Published var iosVersion: String = ""
    @Published var batteryLevel: Int = 0
    @Published var reduceMotion: Bool = UIAccessibility.isReduceMotionEnabled
    @Published var reduceTransparency: Bool = UIAccessibility.isReduceTransparencyEnabled
    @Published var backgroundRefresh: Int = UIApplication.shared.backgroundRefreshStatus.rawValue
    @Published var uptimeHours: Double = 0

    private var displayLink: CADisplayLink?
    private var frameCount = 0
    private var lastTick: CFTimeInterval = 0
    private var cancellables = Set<AnyCancellable>()

    override init() {
        super.init()
        UIDevice.current.isBatteryMonitoringEnabled = true
        deviceModel = DeviceMonitor.friendlyName()
        iosVersion = UIDevice.current.systemVersion
        refresh()
        bind()
        startDisplayLink()
    }

    deinit {
        displayLink?.invalidate()
    }

    private func bind() {
        let nc = NotificationCenter.default

        nc.publisher(for: .NSProcessInfoPowerStateDidChange)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
            }
            .store(in: &cancellables)

        nc.publisher(for: UIApplication.didBecomeActiveNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.startDisplayLink()
                self?.refresh()
            }
            .store(in: &cancellables)

        nc.publisher(for: UIApplication.willResignActiveNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.stopDisplayLink()
            }
            .store(in: &cancellables)

        nc.publisher(for: UIAccessibility.reduceMotionStatusDidChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.reduceMotion = UIAccessibility.isReduceMotionEnabled
            }
            .store(in: &cancellables)

        nc.publisher(for: UIAccessibility.reduceTransparencyStatusDidChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.reduceTransparency = UIAccessibility.isReduceTransparencyEnabled
            }
            .store(in: &cancellables)

        nc.publisher(for: UIDevice.batteryLevelDidChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                let level = UIDevice.current.batteryLevel
                self.batteryLevel = level < 0 ? 0 : Int(level * 100)
            }
            .store(in: &cancellables)
    }

    func refresh() {
        maxHz = max(UIScreen.main.maximumFramesPerSecond, 60)
        lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        reduceMotion = UIAccessibility.isReduceMotionEnabled
        reduceTransparency = UIAccessibility.isReduceTransparencyEnabled
        backgroundRefresh = UIApplication.shared.backgroundRefreshStatus.rawValue
        let level = UIDevice.current.batteryLevel
        batteryLevel = level < 0 ? 0 : Int(level * 100)
        uptimeHours = ProcessInfo.processInfo.systemUptime / 3600.0

        switch ProcessInfo.processInfo.thermalState {
        case .nominal:
            thermalText = "ปกติ"
            thermalLevel = 0
        case .fair:
            thermalText = "เริ่มอุ่น"
            thermalLevel = 1
        case .serious:
            thermalText = "ร้อน"
            thermalLevel = 2
        case .critical:
            thermalText = "ร้อนมาก"
            thermalLevel = 3
        @unknown default:
            thermalText = "ไม่ทราบ"
            thermalLevel = 1
        }

        memoryUsedMB = DeviceMonitor.usedMemoryMB()
        memoryTotalMB = Double(ProcessInfo.processInfo.physicalMemory) / 1_048_576.0

        if let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
           let total = attrs[.systemSize] as? NSNumber,
           let free = attrs[.systemFreeSize] as? NSNumber {
            storageTotalGB = total.doubleValue / 1_073_741_824.0
            storageFreeGB = free.doubleValue / 1_073_741_824.0
        }
    }

    // MARK: - FPS meter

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
        fps = 0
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
                self?.fps = value
            }
        }
    }

    // MARK: - Device info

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
            "iPhone17,5": "iPhone 16e"
        ]
        return names[id] ?? id
    }
}
