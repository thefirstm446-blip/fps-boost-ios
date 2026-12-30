# FPS Boost (iOS — ติดตั้งผ่าน ESign)

แอป Boost เครื่องแบบ native (SwiftUI) สำหรับ iPhone ทำเป็นไฟล์ IPA ไม่ต้องใช้ Mac ก็สร้าง IPA ได้ผ่าน GitHub Actions

## ดาวน์โหลด IPA สำเร็จรูป (สำหรับ iPhone)

ลิงก์ดาวน์โหลดตรง (ไม่ต้องล็อกอิน):

https://github.com/thefirstm446-blip/fps-boost-ios/releases/latest/download/FPSBoost-unsigned.ipa

1. เปิดลิงก์นี้ใน Safari บน iPhone → กดดาวน์โหลด
2. แตะไฟล์ที่ดาวน์โหลด → แชร์ → เปิดใน **ESign**
3. ใน ESign: เซ็นด้วย Apple ID ของคุณ → ติดตั้ง

## แอปทำอะไรได้จริง

- วัด FPS ของหน้าจอแบบสด และแสดง Hz สูงสุดที่จอเครื่องรองรับ (60 / 90 / 120 Hz)
- ปุ่ม **BOOST NOW**: ล้างแคชและไฟล์ชั่วคราวของแอป แล้วรายงาน MB ที่ล้างได้
- เช็กสถานะเครื่องแบบสด: โหมดประหยัดพลังงาน, ความร้อนเครื่อง, Reduce Motion/Transparency, Background App Refresh, RAM, พื้นที่ว่าง
- ให้คะแนน "คะแนนความพร้อม" 0–100 และรายการ Boost 6 ข้อ พร้อมปุ่ม "ตั้งค่า" เปิดไปหน้าตั้งค่าที่เกี่ยวข้อง
- มีคำแนะนำในเกมสำหรับตั้งค่าเฟรมเรตสูงสุด

## สิ่งที่ทำไม่ได้ (ข้อจำกัดของ iOS ปกติ ไม่เจลเบรก)

- แอปในแซนด์บ็อกซ์แก้ค่าของเกมอื่นหรือค่าระบบเครื่องไม่ได้
- แอปนี้ปิดแอปเบื้องหลังหรือปลดล็อกเฟรมในเกมให้เองไม่ได้
- ถ้าเกมล็อกไว้ 60 FPS ต้องไปแก้ไฟล์เกม/ฉีด tweak ของเกมนั้นเอง (เสี่ยงแบน)

## วิธีสร้าง IPA ฟรีผ่าน GitHub Actions (ไม่ต้องมี Mac)

1. สมัคร/เข้าสู่ระบบ GitHub ที่ github.com
2. สร้าง repository ใหม่ (Private ก็ได้) เช่นชื่อ `fps-boost-ios`
3. อัปโหลดไฟล์ทั้งหมดในโฟลเดอร์นี้ขึ้น repo (ลากทั้งโฟลเดอร์ รวมโฟลเดอร์ซ่อน `.github`)
4. ไปที่แท็บ **Actions** → เลือก workflow **Build unsigned IPA** → กด **Run workflow**
5. รอประมาณ 3–6 นาที → เปิด run ที่เสร็จแล้ว → ดาวน์โหลด artifact **FPSBoost-unsigned-ipa**
6. แตกไฟล์ zip จะได้ `FPSBoost-unsigned.ipa`

## วิธีติดตั้งผ่าน ESign

1. เปิด ESign → กด **+** / นำเข้าไฟล์ → เลือก `FPSBoost-unsigned.ipa`
2. เลือกไฟล์ IPA → **เซ็นชื่อ (Sign)** ด้วย Apple ID หรือใบรับรองของคุณ
3. กดติดตั้ง → เปิดแอป **FPS Boost**
4. ถ้าเครื่องขึ้น "ยังไม่เชื่อใจนักพัฒนา": ไปที่ ตั้งค่า → ทั่วไป → VPN และการจัดการอุปกรณ์ → เชื่อใจใบรับรอง

หมายเหตุ: IPA สร้างแบบไม่เซ็นชื่อ ต้องให้ ESign เซ็นด้วยบัญชี Apple ID ของคุณเอง (ฟรีเซ็นได้ 7 วัน ต้องเซ็นใหม่เมื่อหมดอายุ)

## วิธีสร้างบน Mac (ทางเลือก)

```bash
brew install xcodegen
cd "FPS Boost iOS"
xcodegen generate
open FPSBoost.xcodeproj
```

จากนั้นเลือก Team แล้ว Run ลงเครื่อง

## โครงสร้างโปรเจกต์

```
FPS Boost iOS/
├─ project.yml                  # ตั้งค่าโปรเจกต์ XcodeGen
├─ .github/workflows/build-ipa.yml  # สร้าง unsigned IPA อัตโนมัติ
└─ FPSBoost/
   ├─ FPSBoostApp.swift         # entry point
   ├─ Theme.swift               # สีและธีม
   ├─ DeviceMonitor.swift       # วัด FPS + สถานะเครื่อง
   ├─ BoostManager.swift        # ล้างแคช + เปิดหน้าตั้งค่า
   ├─ BoostLogic.swift          # รายการ Boost + คะแนนความพร้อม
   ├─ ContentView.swift         # หน้าจอแอป
   └─ Assets.xcassets/AppIcon  # ไอคอนแอป
```
