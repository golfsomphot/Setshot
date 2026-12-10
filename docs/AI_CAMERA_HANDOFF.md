# งานกล้อง AI: สถานะงานและสิ่งที่ส่งต่อ

อัปเดต 10 ธ.ค. 2569 · repo ClipLift · branch `docs/setshot-branch-workflow` · commit โค้ดแล้ว `452da36` (เริ่มจาก `dc5d1a5`) · build ติดตั้งและเปิดแอปบน iPhone จริง (`00008160-001A6D5E0128000A`) แล้ว รอผู้ใช้ลองกดทดสอบบนเครื่องจริงและยืนยันชื่อแอป

## 1. บริบทและขอบเขต

ผู้ใช้ต้องการให้เลือกผู้ให้บริการ AI จากไอคอนในหน้ากล้อง (`Apple` หรือ `Gemini`) แล้วส่งภาพตัวอย่างหนึ่งเฟรมพร้อมคำขอที่พิมพ์หรือเว้นว่างก็ได้ AI ตอบค่ากล้องให้แอปตั้งก่อนผู้ใช้กดถ่ายรูปหรืออัดวิดีโอหนึ่งครั้ง ไม่ให้ผู้ใช้กรอก API key และเลิกใช้โหมดฉากที่กำหนดไว้ล่วงหน้า ชื่อแอปที่ต้องใช้ต่อยังรอผู้ใช้ยืนยัน: โค้ดปัจจุบันแสดง `Setshot` แต่ผู้ใช้แจ้งว่าชื่อนี้ไม่ใช่ชื่อปัจจุบัน

ทางที่ผู้ใช้เลือกคือ Apple Intelligence บน iPhone และ Gemini ผ่าน Firebase AI Logic (`gemini-3.5-flash-lite`) ผู้ใช้ไม่ต้องล็อกอิน AI: Firebase project ของแอป (`setshot-camera-ai-2026`) เป็นผู้รับโควตา Gemini

## 2. ปัญหาและหลักฐานที่ตรวจพบและแก้แล้ว

- **ความเข้ากันได้กับ Flutter 3.50.2:** แก้ import `flutter_gen` เป็น `package:cliplift/core/l10n/app_localizations.dart`, แก้ `DialogTheme` เป็น `DialogThemeData`, แก้ `ListTile`/`SwitchListTile` ให้มี `Material` รองรับตามข้อกำหนดของ Flutter 3.50.2 และปิด Explicit Modules race ใน `ios/Flutter/{Release,Debug}.xcconfig`
- **ชื่อโมเดล Gemini และ App Check:** เปลี่ยนชื่อโมเดลใน `gemini_camera_advisor.dart` จาก `gemini-3.8-flash` (ไม่มีอยู่จริงใน `firebase_ai 5.2.0`) เป็น `gemini-3.5-flash-lite` และใช้ `AppleAppAttestWithDeviceCheckFallbackProvider` แบบไม่บล็อกคำขอระหว่างที่ยังไม่ได้เปิด App Attest entitlement
- **การสลับเลนส์และการส่งความสามารถกล้องใน Swift (`SceneCameraViewController.swift`):**
  - แก้ `syncMaxPhotoDimensions(for:)` ก่อน `session.commitConfiguration()` ทุกครั้งที่สลับกล้องหลัง Virtual ↔ Physical Lens หรือสลับกล้องหน้า เพื่อไม่ให้ `photoOutput.maxPhotoDimensions` 48MP จากกล้อง Virtual ทำ `commitConfiguration()` โยน exception ตอนสลับไปเลนส์ 12MP
  - แก้ `capabilities(completion:)` ให้ดึงช่วง Shutter/ISO/Aperture จากเลนส์จริง (`preferredBackDevice(manual: true, ...)`) เพื่อให้ AI เห็นความเร็วชัตเตอร์สูงสุด 1 วินาทีของเลนส์จริง ไม่ใช่ 1/30 วินาทีของ `.builtInTripleCamera`
- **ยังไม่ได้ตรวจด้วยคนบนจอจริง:** App Check enforcement ใน Firebase Console, คำขอ Apple/Gemini จริงบนเครื่อง, ภาพจากกล้องหน้า/หลังบน iPhone, การบันทึกรูปหรือวิดีโอจริงลง Photos

## 3. Flow เดิม → ใหม่

เดิม: โหมดฉากสำเร็จรูป/กฎคำสำคัญหรือ Apple อย่างเดียว → ตั้งค่ากล้องตามโหมด

ใหม่: เปิดกล้อง → แตะปุ่มผู้ให้บริการ (`Apple` / `Gemini`) → พิมพ์โจทย์หรือเว้นว่าง → กดส่งเพื่อดึงภาพตัวอย่างหนึ่งเฟรม → AI ตอบ JSON → แอปกรองค่าที่อนุญาตและสลับเข้าเลนส์จริงเพื่อล็อก Shutter/ISO/Kelvin/Focus ลงเซ็นเซอร์ → ผู้ใช้กดถ่าย/อัดเอง ถ้า AI ผิดพลาดให้ถ่ายด้วยค่าปัจจุบันได้

⚠ ถ้าเลือก Gemini ภาพตัวอย่างและข้อความที่พิมพ์จะส่งให้ Google ผ่าน Firebase เฉพาะตอนกดปุ่มส่ง; ถ้าเลือก Apple ภาพอยู่บน iPhone ข้อความความเป็นส่วนตัวในหน้าตั้งค่าอธิบายความต่างนี้ไว้ชัดเจนแล้ว

## 4. Checklist

### ทำแล้ว

- [x] แก้การสลับกล้องให้อ้าง input ที่ต่ออยู่จริงใน Swift และซิงก์ `maxPhotoDimensions` ก่อน `commitConfiguration()`
- [x] เตรียม Apple ให้รับภาพตัวอย่างและคำขอที่เว้นว่างได้
- [x] ซ่อนเมนูฉากสำเร็จรูปใน flow กล้อง และแสดงปุ่มเลือกผู้ให้บริการ `Apple` / `Gemini`
- [x] สร้าง Firebase project, ลงทะเบียน iOS และเปิด AI Logic
- [x] เพิ่มแพ็กเกจ Firebase ให้ Flutter, สร้างตัวเลือก Apple/Gemini และแก้โมเดลเป็น `gemini-3.5-flash-lite`
- [x] แก้ความเข้ากันได้ของ Flutter 3.50.2 และไฟล์ภาษาจน `flutter analyze`, `flutter test` (136/136) และ `ios_install_release.sh` ผ่านทั้งหมด
- [x] เพิ่มและรันเทสเส้นทาง Apple/Gemini (`test/application/apple_camera_advisor_test.dart`, `test/application/gemini_camera_advisor_test.dart`): ภาพอย่างเดียว, ภาพพร้อมข้อความ, ไม่มีภาพ/ภาพผิดรูปแบบ, AI ผิดพลาด
- [x] Build Release และติดตั้งลง iPhone จริง (`00008160-001A6D5E0128000A`) พร้อมเปิดแอปสำเร็จ

### ค้าง / รอผู้ใช้

- [ ] ยืนยันชื่อแอปจากผู้ใช้ แล้วแก้ชื่อแสดงใน iOS/Android, เอกสาร และชื่อแสดง Firebase ให้ตรงกัน
- [ ] ทดสอบกดใช้งานจริงบน iPhone ที่เพิ่งติดตั้ง: เลือก Apple/Gemini, สลับกล้องหน้า/หลัง, กดส่งตั้งค่าจากภาพ, ถ่ายรูป, อัดวิดีโอ และตรวจไฟล์ใน Photos
- [ ] ตั้ง App Check สำหรับ iOS ใน Firebase Console, เพิ่ม entitlement App Attest เมื่อพร้อมบังคับใช้ และตรวจโควตาบริการก่อนปล่อยจริง
- [x] ตรวจ diff และ commit โค้ด `452da36` (ไฟล์ docs ยังไม่ commit ตามกฎ MD ทำงานเป็น local)

## 5. ผลทดสอบและเกณฑ์ผ่าน

- `flutter analyze` (Flutter 3.50.2): **PASS** (`No issues found!`)
- `flutter test` (Flutter 3.50.2): **PASS 136/136** (รวม `gemini_camera_advisor_test.dart` 4 กรณีใหม่ และ `apple_camera_advisor_test.dart`)
- `bash tool/ios_install_release.sh`: **BUILD SUCCEEDED** ติดตั้งและเปิด `com.cliplift.app` บน iPhone 18 Pro (`00008160-001A6D5E0128000A`) แล้ว
- `bash tool/tester.sh impact`: `git diff --check` ผ่าน
- Security ที่ตรวจจากโค้ด:
  - ตัวกรอง `OpenAiCameraAdvisor.adviceFrom` จำกัดเฉพาะคีย์ที่อนุญาตและบีบช่วงค่าตาม `capabilities` ก่อนส่งให้ Swift ซึ่งบีบซ้ำตามฮาร์ดแวร์อีกชั้น
  - `GeminiCameraAdvisor` ตรวจขนาด base64 ไม่เกิน 1.4MB และลบ `imageBase64`/`provider` ออกจาก prompt JSON
  - ภาพถูกส่งเฉพาะเมื่อผู้ใช้กดปุ่มส่งในหน้ากล้อง และไม่มีการ log ภาพหรือคำขอ
  - สิทธิ์ backend/IDOR, SQL และ CSRF: ไม่เกี่ยว (ไม่มี backend/DB ของเราเอง)

### ทดสอบบนเครื่องหลังติดตั้ง

1. เปิดแอปบน iPhone ที่ต่อสาย (`com.cliplift.app` เปิดให้แล้ว)
2. ในหน้ากล้อง แตะปุ่มผู้ให้บริการ AI สลับทดลองทั้ง **Apple** และ **Gemini**:
   - ลองไม่พิมพ์ข้อความแล้วกดปุ่มส่ง (`↑`) → ต้องดึงภาพตัวอย่าง 1 เฟรมแล้วตั้งค่ากล้องจริง (ขึ้นป้ายค่ากล้องสดด้านบน เช่น `S: ... ISO: ...`)
   - ลองพิมพ์โจทย์สั้น ๆ (เช่น "ถ่ายให้สว่างขึ้น" หรือ "หยุดการเคลื่อนไหว") แล้วกดส่ง → ค่ากล้องต้องปรับตามจริง
3. ลองกดสลับกล้องหน้า/หลัง ซูม `0.5× / 1× / 2× / 4× / 8×` แล้วกดถ่ายรูป + อัดวิดีโอ → ตรวจไฟล์ในแอป Photos ว่าบันทึกครบและภาพ/เสียงปกติ
4. ใน Firebase Console ตรวจจำนวนคำขอ AI Logic ว่าเพิ่มขึ้นเฉพาะตอนเลือก **Gemini** เท่านั้น

## 6. สถานะปัจจุบัน

โค้ดทั้งหมด build ผ่าน เทสผ่าน 136/136 และติดตั้งลง iPhone จริงเรียบร้อยแล้ว commit โค้ดแล้ว `452da36` (รัน analyze + test 136/136 ซ้ำก่อน commit ผ่าน) รอผู้ใช้ลองบนเครื่องและยืนยันชื่อแอป
