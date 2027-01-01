# Haco - แชตเสียงสด (v2.0 Architecture)

โครงสร้างโปรเจกต์มาตรฐานสำหรับอัปเดตแอปแชตเสียงสด **Haco** ให้เสถียรขึ้น รองรับทั้ง **Android** และ **iOS** ทุกรุ่น พร้อมระบบ **AI ตรวจจับคำพูดอนาจาร 18+** และ **แช่แข็งห้องอัตโนมัติ 5 ชั่วโมง**

## โครงสร้างโปรเจกต์ (Monorepo)

* `mobile/` — **Flutter** (Clean Architecture + Riverpod + Agora RTC SDK + Resilient Socket.IO)
  * รองรับ Android (`minSdk >= 23`, Bluetooth/Audio permissions) และ iOS (`NSMicrophoneUsageDescription`, Background Audio)
  * มีหน้าจอแจ้งเตือนและนับถอยหลังเมื่อห้องถูกแช่แข็ง 5 ชั่วโมง พร้อมตัดไมค์และเสียงทันที
* `backend/` — **Node.js (TypeScript) + Express + Socket.IO + Redis**
  * จัดการสถานะห้องเสียงและบังคับใช้การแช่แข็งห้อง 5 ชั่วโมง (`TTL 18,000 วินาที` ใน Redis)
  * รับ Event/Webhook จาก AI Moderation เพื่อล็อกห้องและแจ้งเตือนสมาชิกทุกคนแบบ Real-time
* `ai-moderation/` — **Python (FastAPI)**
  * วิเคราะห์ข้อความ/คำพูดภาษาไทยและอังกฤษเพื่อตรวจจับเนื้อหาลามกอนาจาร 18+
  * ส่งคำสั่งแช่แข็งห้องไปยัง Backend อัตโนมัติเมื่อค่าความมั่นใจ (Confidence) เกินเกณฑ์ที่กำหนด

## การรัน Backend + AI Moderation ด้วย Docker

```bash
docker compose up --build
```

## การรัน Mobile App (Flutter)

```bash
cd mobile
flutter pub get
flutter run --dart-define=AGORA_APP_ID=YOUR_AGORA_APP_ID --dart-define=API_BASE_URL=http://localhost:3000
```
