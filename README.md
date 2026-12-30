# FPS Booster — iOS FPS BOOSTER (Ultimate Gaming Optimizer)

แอป SwiftUI สำหรับ iPhone (iOS 16+) ทำงานในเครื่อง 100% ไม่มีเซิร์ฟเวอร์ ไม่ใช้ API ส่วนตัว ไม่แก้ไฟล์ระบบ ไม่ต้อง Jailbreak สร้างเป็นไฟล์ IPA ไม่เซ็นชื่อผ่าน GitHub Actions แล้วนำไปเซ็นและติดตั้งด้วย ESign

## ดาวน์โหลด IPA (สำหรับติดตั้งผ่าน ESign)

ลิงก์ตรง (ไม่ต้องล็อกอิน):

**https://github.com/thefirstm446-blip/fps-boost-ios/releases/download/v2.0/FPSBooster-unsigned.ipa**

## วิธีติดตั้งผ่าน ESign

1. เปิดลิงก์ด้านบนใน **Safari** บน iPhone แล้วกด Download จะได้ไฟล์ `FPSBooster-unsigned.ipa`
2. แตะไฟล์ในแอป Files → Share → เปิดใน ESign (หรือเปิด ESign แล้วกดนำเข้าไฟล์)
3. ใน ESign แตะไฟล์ IPA → **Sign** เซ็นด้วย Apple ID ของคุณ → ติดตั้ง
4. ครั้งแรกที่เปิดแอป: Settings → General → VPN & Device Management → เชื่อใจใบรับรอง
5. บัญชีฟรีต้องเซ็นใหม่ทุก 7 วัน

## แอปทำอะไรได้จริง

- **Dashboard**: โลโก้ FPS BOOSTER, ชื่อรุ่นเครื่อง, สถานะระบบ, Performance Overview 4 การ์ด (คะแนนความพร้อม / แบตเตอรี่ / เครือข่าย / พื้นที่ว่าง), อัตรารีเฟรชหน้าจอพร้อมกราฟ, Game Mode, Optimization Center, One-Tap Optimization, Optimization Report
- **Game Mode**: กด START แล้วตรวจตามลำดับจริง: โฟกัสเกม (ไม่บังคับ ผ่าน Shortcut ของผู้ใช้) → การแจ้งเตือน → แบตเตอรี่ → โหมดประหยัดพลังงาน → พื้นที่จัดเก็บ → เครือข่าย (ping จริง) → ความร้อน → สรุปสิ่งที่ปรับให้จริง (ล้างแคชของแอป + ปิดการล็อกหน้าจออัตโนมัติ) กด END เพื่อคืนค่าการล็อกหน้าจอและสรุปผล
- **Optimization Center**: 4 หมวด Performance / Battery Optimization / Gaming Network / Thermal Protection พร้อมค่าที่วัดสดและคำแนะนำทีละข้อ
- **One-Tap Optimization**: ปุ่ม OPTIMIZE NOW ตรวจเครื่องจริง แสดงรายการแนะนำให้เลือก แล้วดำเนินการเฉพาะที่เลือก พร้อมสรุปผลและเปิดหน้าตั้งค่าที่เกี่ยวข้อง
- **Optimization Report**: เก็บรายงานย้อนหลัง แยกชัดระหว่าง "ตรวจแล้ว" / "ปรับเปลี่ยนจริง" / "ต้องให้ผู้ใช้ทำเอง"
- **คู่มือ**: ขอบเขตที่ทำได้/ทำไม่ได้ วิธีตั้ง Shortcut โฟกัสเกม และวิธีติดตั้งผ่าน ESign

## สิ่งที่ทำได้จริงทางเทคนิค

- ล้างแคช URLCache + ไฟล์ใน Cache/Temp ของแอปเอง แล้วรายงาน MB ที่ล้างได้จริง
- ปิด/คืน `isIdleTimerDisabled` ระหว่าง Game Mode (กันจอดับ)
- เปิด Shortcut `FPS Game Mode` / `FPS Game Mode Off` ผ่าน URL scheme `shortcuts://run-shortcut` เฉพาะเมื่อผู้ใช้เปิดสวิตช์ "ให้แอปสั่ง Shortcut อัตโนมัติ" ในแท็บคู่มือ (ค่าเริ่มต้นปิด แอปจะไม่เด้งออกไปแอป Shortcuts)
- เปิดหน้าตั้งค่า iOS ที่เกี่ยวข้องผ่าน `UIApplication.open` (ค่า `App-prefs:` อาจไม่ทำงานทุกเวอร์ชัน จะ fallback ไปหน้าตั้งค่าของแอป)
- วัดค่าจริง: CADisplayLink refresh rate, แบตเตอรี่, thermal state, RAM ที่แอปใช้, พื้นที่จาก filesystem, NWPathMonitor, ping HTTPS จริง, สถานะแจ้งเตือน, Reduce Motion/Transparency, Background App Refresh, ความสว่างจอ

## สิ่งที่ทำแทนไม่ได้ (ข้อจำกัดของ iOS ปกติ)

- แอปในแซนด์บ็อกซ์ปิดแอปอื่นหรือคืน RAM ให้เกมไม่ได้
- เพิ่ม FPS เกินกว่าที่เกม/ฮาร์ดแวร์ทำได้ หรือปลดล็อกเฟรมในเกมไม่ได้
- เปิด/ปิดโฟกัสเองโดยตรงไม่ได้ (iOS ไม่มี API) ต้องผ่าน Shortcut ที่ผู้ใช้สร้าง
- ตัวเลข Hz คืออัตรารีเฟรชของหน้าจอแอปนี้ ไม่ใช่ FPS ของเกม

## ตั้ง Shortcut โฟกัสเกม (ทำครั้งเดียว)

1. เปิดแอป Shortcuts → สร้าง Shortcut ใหม่ ตั้งชื่อ `FPS Game Mode`
2. เพิ่มแอ็กชัน "ตั้งโฟกัส" (Set Focus) เลือกโฟกัสเกม ตั้งเป็น "เปิดจนกว่าจะปิด"
3. สร้างอีกอันชื่อ `FPS Game Mode Off` เพิ่มแอ็กชัน "ตั้งโฟกัส" ตั้งเป็น "ปิด"
4. กลับมาที่แอปนี้ เปิดแท็บคู่มือ แล้วเปิดสวิตช์ "ให้แอปสั่ง Shortcut อัตโนมัติ"
5. กด START GAME MODE (ถ้าไม่สร้าง Shortcut ก็ใช้แอปได้ปกติ แค่ต้องเปิดโฟกัสเองจาก Control Center)

## โครงสร้างโปรเจกต์

```
iOS Project/
├─ project.yml                         # ตั้งค่าโปรเจกต์ XcodeGen
├─ .github/workflows/build-ipa.yml     # build unsigned IPA อัตโนมัติ
└─ FPSBooster/
   ├─ FPSBoosterApp.swift              # entry point
   ├─ Theme.swift                      # ธีมและคอมโพเนนต์ UI (glass card, glow button, ring, sparkline)
   ├─ Models.swift                     # โมเดลข้อมูล, SettingTarget, รายงาน
   ├─ DeviceMonitor.swift              # วัดสถานะเครื่องจริง + ping + network
   ├─ SystemActions.swift              # ล้างแคช, เปิด Settings, รัน Shortcut
   ├─ OptimizationEngine.swift         # คะแนนความพร้อม + คำแนะนำทั้งหมด
   ├─ GameModeManager.swift            # ลำดับ START/END Game Mode
   ├─ ReportStore.swift                # เก็บรายงานใน UserDefaults
   ├─ ContentView.swift                # แท็บหลัก + แถบนำทาง
   ├─ DashboardView.swift              # หน้าหลัก
   ├─ GameSessionView.swift            # หน้า Game Mode ระหว่างเล่น/สรุป
   ├─ OptimizeView.swift               # One-Tap Optimization
   ├─ CategoryDetailView.swift         # หน้ารายละเอียด 4 หมวด
   ├─ ReportView.swift                 # หน้ารายงาน
   ├─ GuideView.swift                  # คู่มือและข้อจำกัด
   └─ Assets.xcassets                  # ไอคอนแอป
```

## Build เองบน Mac (ทางเลือก)

```bash
brew install xcodegen
cd "iOS Project"
xcodegen generate
open FPSBooster.xcodeproj
```

เลือก Team แล้ว Run ลงเครื่อง

## ประวัติเวอร์ชัน

- **v2.0**: สร้างใหม่ทั้งแอปตามสเปก FPS BOOSTER (Game Mode, Optimization Center 4 หมวด, One-Tap, Report, คู่มือ) ธีม Dark Gaming / Electric Cyan
- **v2.0 build 3**: Game Mode ไม่เด้งไปแอป Shortcuts อัตโนมัติอีกต่อไป (สวิตช์ Shortcut อัตโนมัติค่าเริ่มต้นปิด เปิดได้ในแท็บคู่มือ)
- **v1.0**: แอป FPS Boost เวอร์ชันแรก (วัด Hz, ล้างแคช, คะแนนความพร้อม)
