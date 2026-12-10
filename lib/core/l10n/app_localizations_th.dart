// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class AppLocalizationsTh extends AppLocalizations {
  AppLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get appTitle => 'Setshot';

  @override
  String get homeHeadline => 'ทำวิดีโอของคุณ\nให้คมชัดขึ้น';

  @override
  String get importCardTitle => 'นำเข้าวิดีโอ';

  @override
  String get importCardSubtitle => 'ปรับให้สวยในแตะเดียว';

  @override
  String get selectVideo => 'เลือกวิดีโอ';

  @override
  String get offlineTitle => 'ประมวลผลแบบออฟไลน์';

  @override
  String get offlineBody => 'วิดีโอของคุณอยู่บนเครื่องเท่านั้น';

  @override
  String get settings => 'ตั้งค่า';

  @override
  String get appStorage => 'พื้นที่จัดเก็บ';

  @override
  String get appStorageUsed => 'ไฟล์วิดีโอชั่วคราว';

  @override
  String get appStorageHint => 'ไม่รวมวิดีโอที่บันทึกลงคลังรูปแล้ว';

  @override
  String get appVersion => 'เวอร์ชันแอป';

  @override
  String get infoUnavailable => 'อ่านข้อมูลไม่ได้';

  @override
  String get refresh => 'โหลดใหม่';

  @override
  String get preparingVideo => 'กำลังเตรียมวิดีโอ…';

  @override
  String get analyzingVideo => 'กำลังวิเคราะห์วิดีโอ…';

  @override
  String get cancel => 'ยกเลิก';

  @override
  String get back => 'ย้อนกลับ';

  @override
  String get leaveEditorTitle => 'ออกจากวิดีโอนี้?';

  @override
  String get leaveEditorBody => 'การปรับแต่งที่ทำไว้จะหายไป';

  @override
  String get leaveEditorAction => 'ออกจากวิดีโอ';

  @override
  String get export => 'ส่งออก';

  @override
  String outputIndicator(String resolution, String fps) {
    return '$resolution · ${fps}fps';
  }

  @override
  String get original => 'ต้นฉบับ';

  @override
  String get compare => 'เปรียบเทียบ';

  @override
  String get after => 'หลังปรับ';

  @override
  String get autoEnhance => 'ปรับอัตโนมัติ';

  @override
  String get strength => 'ความแรง';

  @override
  String get enhanceTab => 'ปรับปรุง';

  @override
  String get adjustTab => 'ปรับแต่ง';

  @override
  String get reset => 'รีเซ็ต';

  @override
  String get resetConfirmTitle => 'รีเซ็ตการปรับแต่ง?';

  @override
  String get resetConfirmBody =>
      'การเปลี่ยนแปลงของคุณจะถูกแทนที่ด้วยค่าที่แนะนำ';

  @override
  String get presetAutoHd => 'Auto HD';

  @override
  String get presetNatural => 'ธรรมชาติ';

  @override
  String get presetTravel => 'ท่องเที่ยว';

  @override
  String get presetPortrait => 'บุคคล';

  @override
  String get presetLowLight => 'แสงน้อย';

  @override
  String get presetUltraSharp => 'คมพิเศษ';

  @override
  String get presetCustom => 'กำหนดเอง';

  @override
  String get adjSharpen => 'ความคม';

  @override
  String get adjDenoise => 'ลดนอยส์';

  @override
  String get adjClarity => 'ความชัด';

  @override
  String get adjContrast => 'คอนทราสต์';

  @override
  String get adjSaturation => 'ความอิ่มสี';

  @override
  String get adjExposure => 'การรับแสง';

  @override
  String get resetControlAction => 'รีเซ็ตเป็นค่าที่แนะนำ';

  @override
  String get updatingPreview => 'กำลังอัปเดตตัวอย่าง…';

  @override
  String get previewFailed => 'แสดงตัวอย่างไม่ได้';

  @override
  String get playingOriginal => 'กำลังเล่นต้นฉบับ · หยุดเพื่อเปรียบเทียบ';

  @override
  String get analysisFallbackNotice =>
      'วิเคราะห์วิดีโอไม่สำเร็จ ใช้พรีเซ็ตธรรมชาติแทน';

  @override
  String recommendedNotice(String preset) {
    return 'แนะนำ: $preset';
  }

  @override
  String get exportSettingsTitle => 'ตั้งค่าการส่งออก';

  @override
  String get exportDestinationTitle => 'โพสต์ไปที่';

  @override
  String get destTiktok => 'TikTok';

  @override
  String get destInstagramReels => 'Instagram Reels';

  @override
  String get destFacebookReels => 'Facebook Reels';

  @override
  String get destYoutubeShorts => 'YouTube Shorts';

  @override
  String get destOriginal => 'ต้นฉบับ';

  @override
  String destTooLong(String platform, String limit, String length) {
    return '$platform รับคลิปยาวไม่เกิน $limit วินาที คลิปนี้ยาว $length วินาที';
  }

  @override
  String destTooShort(String platform, String limit, String length) {
    return '$platform รับคลิปอย่างน้อย $limit วินาที คลิปนี้ยาว $length วินาที';
  }

  @override
  String get destMutedNote =>
      'คลิปนี้ไม่มีเสียง TikTok อาจไม่แนะนำวิดีโอที่ปิดเสียง';

  @override
  String get presetTiktokHd => 'TikTok HD';

  @override
  String get resolution => 'ความละเอียด';

  @override
  String get frameRate => 'อัตราเฟรม';

  @override
  String get quality => 'คุณภาพ';

  @override
  String get qualityStandard => 'มาตรฐาน';

  @override
  String get qualityHigh => 'สูง';

  @override
  String get qualityCustom => 'กำหนดเอง';

  @override
  String get bitrate => 'บิตเรต';

  @override
  String bitrateValue(String mbps) {
    return '$mbps Mbps';
  }

  @override
  String get aspectRatio => 'สัดส่วนภาพ';

  @override
  String get aspectFit => '9:16 พอดี';

  @override
  String get aspectCrop => '9:16 ครอบ';

  @override
  String get cropConfirmTitle => 'ครอบเป็น 9:16?';

  @override
  String get cropConfirmBody =>
      'ขอบของวิดีโอจะถูกตัดออกให้เต็มกรอบ 9:16 โปรดตรวจตัวอย่างก่อนส่งออก';

  @override
  String get crop => 'ครอบ';

  @override
  String get format => 'รูปแบบ';

  @override
  String get estimatedSize => 'ขนาดโดยประมาณ';

  @override
  String sizeMb(String mb) {
    return '$mb MB';
  }

  @override
  String storageWarning(String required, String free) {
    return 'พื้นที่ว่างไม่พอ ต้องการ $required เหลือ $free';
  }

  @override
  String get experimental => 'เบต้า';

  @override
  String get fps60Disabled => '60 FPS ต้องใช้วิดีโอต้นฉบับ 60 FPS';

  @override
  String get exportingTitle => 'กำลังส่งออกวิดีโอ';

  @override
  String get stagePreparing => 'กำลังเตรียม';

  @override
  String get stageEncoding => 'กำลังปรับปรุงและเข้ารหัส';

  @override
  String get stageFinalizing => 'กำลังเสร็จสิ้น';

  @override
  String get stageVerifying => 'กำลังตรวจสอบ';

  @override
  String get keepAppOpen => 'โปรดเปิดแอปไว้ระหว่างส่งออก';

  @override
  String get cancelExport => 'ยกเลิกการส่งออก';

  @override
  String get cancelExportConfirmTitle => 'ยกเลิกการส่งออก?';

  @override
  String get cancelExportConfirmBody => 'ความคืบหน้าจะหายไป';

  @override
  String get keepExporting => 'ส่งออกต่อ';

  @override
  String get done => 'เสร็จแล้ว';

  @override
  String get saveVideo => 'บันทึกวิดีโอ';

  @override
  String get saved => 'บันทึกลงคลังภาพแล้ว';

  @override
  String get saving => 'กำลังบันทึก…';

  @override
  String get share => 'แชร์';

  @override
  String get enhanceAnother => 'ปรับวิดีโออื่น';

  @override
  String get shareHint =>
      'หากไม่พบ TikTok ให้บันทึกวิดีโอแล้วนำเข้าจากแอป TikTok';

  @override
  String resultMeta(String width, String height, String fps, String size) {
    return '$width × $height · ${fps}fps · $size';
  }

  @override
  String get errUnsupportedCodec =>
      'ไม่รองรับรูปแบบวิดีโอนี้ โปรดเลือกวิดีโออื่น';

  @override
  String errDurationLimit(String seconds) {
    return 'เวอร์ชันนี้รองรับวิดีโอยาวไม่เกิน $seconds วินาที';
  }

  @override
  String get errInvalidMedia => 'เปิดวิดีโอนี้ไม่ได้';

  @override
  String get errHdrUnsupported =>
      'Setshot รุ่นนี้ยังส่งออกวิดีโอ HDR นี้ไม่ได้ ตอนนี้โปรดเลือกวิดีโอ SDR';

  @override
  String get errStorageFull =>
      'พื้นที่เก็บข้อมูลไม่พอ โปรดเพิ่มพื้นที่แล้วลองใหม่';

  @override
  String get errEncoderUnavailable =>
      'อุปกรณ์นี้ส่งออกด้วยค่านี้ไม่ได้ โปรดเลือกความละเอียดหรืออัตราเฟรมที่ต่ำลง';

  @override
  String get errPermissionDenied =>
      'ไม่ได้รับสิทธิ์บันทึกวิดีโอ โปรดอนุญาตในการตั้งค่า หรือใช้การแชร์แทน';

  @override
  String get errExportInterrupted =>
      'การส่งออกถูกขัดจังหวะ โปรดเปิดแอปไว้แล้วลองใหม่';

  @override
  String get errExportFailed => 'ส่งออกไม่สำเร็จ โปรดลองใหม่';

  @override
  String get errExportBusy => 'มีการส่งออกที่กำลังทำงานอยู่';

  @override
  String get errGeneric => 'เกิดข้อผิดพลาด';

  @override
  String get retry => 'ลองใหม่';

  @override
  String get ok => 'ตกลง';

  @override
  String get settingsLanguage => 'ภาษา';

  @override
  String get languageSystem => 'ตามภาษาเครื่อง';

  @override
  String get settingsKeepAwake => 'เปิดหน้าจอค้างไว้ระหว่างส่งออก';

  @override
  String get settingsPrivacy => 'ความเป็นส่วนตัว';

  @override
  String get privacyBody =>
      'การตัดต่อวิดีโอทำบนเครื่อง ถ้าเลือก Apple ระบบดูภาพตัวอย่างหนึ่งเฟรมบน iPhone เครื่องนี้ ถ้าเลือก Gemini แอปส่งภาพตัวอย่างหนึ่งเฟรมและข้อความที่ใส่ (ถ้ามี) ให้ Google เพื่อขอค่ากล้อง';

  @override
  String get settingsAbout => 'เกี่ยวกับ';

  @override
  String get aboutBody =>
      'ปรับวิดีโอจากมือถือให้ดูดีขึ้นอย่างเป็นธรรมชาติโดยอัตโนมัติ ผลลัพธ์ขึ้นอยู่กับวิดีโอต้นฉบับ';

  @override
  String get hdrNotice =>
      'ต้นฉบับ HDR · ไฟล์ส่งออก SDR แล้วกดบันทึกลงแอปรูปภาพในหน้าถัดไปได้';

  @override
  String get hdrConversionTitle => 'ส่งออก HDR → SDR';

  @override
  String get hdrResultSdr =>
      'ไฟล์นี้เป็น SDR กดบันทึกวิดีโอเพื่อเพิ่มลงแอปรูปภาพ';

  @override
  String get play => 'เล่น';

  @override
  String get pause => 'หยุดชั่วคราว';

  @override
  String get noAudio => 'ไม่มีเสียง';

  @override
  String get doneButton => 'เสร็จ';

  @override
  String get rateLow => 'ต่ำ';

  @override
  String get rateRecommended => 'แนะนำ';

  @override
  String get rateHigh => 'สูง';

  @override
  String get fpsNote =>
      'เลือกได้ไม่เกินเฟรมเรตของต้นฉบับ (แอปไม่สร้างเฟรมปลอม)';

  @override
  String get codeRate => 'คุณภาพไฟล์';

  @override
  String get qualityButtonHint => 'ตั้งค่าคุณภาพการส่งออก';

  @override
  String get navEdit => 'สร้าง';

  @override
  String get navLibrary => 'คลัง';

  @override
  String get navMe => 'ฉัน';

  @override
  String get newVideo => 'วิดีโอใหม่';

  @override
  String get sceneCamera => 'กล้อง';

  @override
  String get toolSectionTitle => 'เครื่องมือ';

  @override
  String get sceneCameraIphoneOnly => 'กล้อง AI ใช้งานได้บน iPhone';

  @override
  String get sceneShutter => 'ถ่ายภาพ';

  @override
  String get sceneFormat => 'รูปแบบภาพ';

  @override
  String get sceneStandard => 'ภาพปกติ';

  @override
  String get sceneRaw => 'RAW + ภาพ';

  @override
  String get sceneProRaw => 'ProRAW + ภาพ';

  @override
  String get sceneAutomatic => 'อัตโนมัติ';

  @override
  String get sceneConcert => 'คอนเสิร์ต';

  @override
  String get sceneNightSky => 'ท้องฟ้ากลางคืน';

  @override
  String get sceneWide => 'เลนส์ปกติ';

  @override
  String get sceneUltraWide => 'เลนส์มุมกว้าง';

  @override
  String get sceneTelephoto => 'เลนส์ระยะไกล';

  @override
  String get sceneTripod => 'ใช้ขาตั้งกล้องเพื่อให้ภาพกลางคืนคมขึ้น';

  @override
  String get sceneSaved => 'บันทึกลง Photos แล้ว';

  @override
  String get scenePermissionDenied =>
      'อนุญาตกล้องและการบันทึกภาพใน Settings ก่อนถ่ายภาพ';

  @override
  String get sceneSaveFailed =>
      'บันทึกภาพไม่ได้ ตรวจสิทธิ์ Photos และพื้นที่ว่าง';

  @override
  String get sceneCameraFailed => 'เปิดกล้องบนเครื่องนี้ไม่ได้';

  @override
  String get sceneModeUnavailable => 'เลนส์นี้ไม่รองรับโหมดถ่ายที่เลือก';

  @override
  String get sceneWhiteBalanceLocked => 'ล็อก';

  @override
  String get sceneWhiteBalanceAuto => 'อัตโนมัติ';

  @override
  String get heroEyebrow => 'Setshot';

  @override
  String get heroTitle => 'ทำให้ทุกคลิปคมชัดขึ้น';

  @override
  String get heroBody => 'ทำงานในเครื่อง · วิดีโอไม่ออกจากมือถือ';

  @override
  String get toolAutoEnhance => 'ปรับคมชัดอัตโนมัติ';

  @override
  String get toolTrim => 'ตัดคลิป';

  @override
  String get toolSpeed => 'ความเร็ว';

  @override
  String get toolFilters => 'ฟิลเตอร์';

  @override
  String get toolText => 'ตัวหนังสือ';

  @override
  String get toolCaptions => 'ซับอัตโนมัติ';

  @override
  String get toolRemoveBg => 'ลบพื้นหลัง';

  @override
  String get toolAudio => 'เสียง';

  @override
  String get toolStickers => 'สติกเกอร์';

  @override
  String get toolOverlay => 'ภาพซ้อน';

  @override
  String get toolEffects => 'เอฟเฟกต์';

  @override
  String get toolCanvas => 'สัดส่วนภาพ';

  @override
  String get toolBackground => 'พื้นหลัง';

  @override
  String get toolCrop => 'ครอป';

  @override
  String get comingSoon => 'เร็วๆ นี้';

  @override
  String get comingSoonMessage => 'เครื่องมือนี้จะมาในอัปเดตถัดไป';

  @override
  String get libraryEmptyTitle => 'ยังไม่มีโปรเจกต์';

  @override
  String get libraryEmptyBody => 'การเก็บงานไว้แก้ต่อจะมาในอัปเดตถัดไป';

  @override
  String get toolEnhance => 'ปรับคม';

  @override
  String get toolAdjust => 'ปรับแต่ง';

  @override
  String get toolCompare => 'ก่อน/หลัง';

  @override
  String get close => 'ปิด';

  @override
  String get apply => 'ตกลง';

  @override
  String get exportAutoEnhanceTitle => 'ปรับคมชัดอัตโนมัติ';

  @override
  String get exportAutoEnhanceBody =>
      'ภาพคมขึ้น นอยส์น้อยลง สีสมดุลขึ้น ประมวลผลในเครื่อง';

  @override
  String get resolutionHint => 'ยิ่งสูงยิ่งคม แต่ไฟล์ใหญ่ขึ้น';

  @override
  String get frameRateHint => 'สูงสุดเท่าต้นฉบับ';

  @override
  String get bitrateTitle => 'บิตเรต (Mbps)';

  @override
  String bitrateRecommended(String mbps) {
    return 'แนะนำสำหรับวิดีโอนี้ ($mbps)';
  }

  @override
  String estimatedFileSize(String size) {
    return 'ขนาดไฟล์โดยประมาณ: $size';
  }

  @override
  String get videoTab => 'วิดีโอ';

  @override
  String get playingEnhanced => 'กำลังเล่นภาพหลังปรับ · หยุดเพื่อเทียบ';

  @override
  String frameRateSourceHint(String fps) {
    return 'ต้นฉบับ $fps fps';
  }

  @override
  String fpsAboveSourceNote(String fps) {
    return 'คลิปนี้เป็น $fps fps การเพิ่มเป็น 30 หรือ 60 ต้องสร้างภาพใหม่แทรกระหว่างเฟรม (แบบ Optical flow ของ CapCut) ซึ่งจะมาในอัปเดตถัดไป';
  }

  @override
  String get navCamera => 'กล้อง';

  @override
  String get sceneOpenSettings => 'เปิดการตั้งค่า';

  @override
  String get discardResultTitle => 'ออกโดยยังไม่บันทึก?';

  @override
  String get discardResultBody =>
      'วิดีโอนี้ยังไม่ได้บันทึกลงรูปภาพ ถ้าออกตอนนี้จะถูกลบ';

  @override
  String get discardResultAction => 'ออก';

  @override
  String get sceneVideo => 'วิดีโอ';

  @override
  String get scenePhoto => 'ภาพถ่าย';

  @override
  String get sceneRecord => 'อัดวิดีโอ';

  @override
  String get sceneStopRecording => 'หยุดอัด';

  @override
  String get sceneFlip => 'สลับกล้องหน้า/หลัง';

  @override
  String get sceneMicDenied => 'ไมโครโฟนถูกปิด: วิดีโอจะไม่มีเสียง';

  @override
  String get sceneMenuTitle => 'ฉาก';

  @override
  String get sceneMoon => 'พระจันทร์';

  @override
  String get sceneSunset => 'พระอาทิตย์ตก';

  @override
  String get sceneFireworks => 'พลุ';

  @override
  String get sceneSports => 'กีฬา/เคลื่อนไหว';

  @override
  String get sceneCustom => 'กำหนดเอง';

  @override
  String get sceneFlash => 'แฟลช';

  @override
  String get sceneHighRes => 'ความละเอียดสูง';

  @override
  String get cameraAsk => 'ถามกล้อง';

  @override
  String get cameraAskHint => 'บอกสิ่งที่ต้องการ (ไม่ใส่ก็ได้)';

  @override
  String get cameraAskNoMatch =>
      'AI ยังตั้งค่าจากภาพนี้ไม่ได้ คุณยังถ่ายด้วยค่าปัจจุบันได้';

  @override
  String get cameraAskDone => 'AI ตั้งค่ากล้องแล้ว';

  @override
  String get cameraMic => 'พูด';

  @override
  String get cameraListening => 'กำลังฟัง…';

  @override
  String get cameraVoiceUnsupported =>
      'iPhone เครื่องนี้ยังสั่งด้วยเสียงภาษานี้ไม่ได้';

  @override
  String get cameraVoiceVideo => 'สั่งด้วยเสียงใช้ได้ในโหมดภาพถ่าย';

  @override
  String get cameraVoiceDenied => 'อนุญาตการรู้จำเสียงใน Settings ก่อนใช้เสียง';

  @override
  String get cameraVoiceFailed => 'ฟังไม่ชัด ลองอีกครั้ง';

  @override
  String get cameraCommandDone => 'เรียบร้อย';

  @override
  String get cameraCommandNotNow => 'ตอนนี้ทำไม่ได้';

  @override
  String get cameraSend => 'ส่ง';

  @override
  String get aiSectionTitle => 'AI ช่วยตั้งกล้อง';

  @override
  String get aiSectionBody =>
      'เลือก Apple หรือ Gemini ในหน้ากล้อง แล้วส่งภาพตัวอย่างหนึ่งเฟรมพร้อมข้อความที่ใส่หรือเว้นว่าง AI จะช่วยตั้งค่าก่อนถ่ายรูปหรืออัดวิดีโอ Apple ทำงานบน iPhone ส่วน Gemini ส่งภาพให้ Google ผ่าน Firebase ผู้ใช้ไม่ต้องมีบัญชีหรือกรอก API key';

  @override
  String get aiEnable => 'ใช้ AI';

  @override
  String get aiConsent =>
      'ฉันเข้าใจว่าข้อความที่พิมพ์หรือพูด และสิ่งที่กล้องของฉันทำได้ จะถูกส่งไปยังผู้ให้บริการด้านล่าง ไม่มีการส่งภาพหรือวิดีโอ';

  @override
  String get aiBaseUrl => 'ที่อยู่บริการ (https)';

  @override
  String get aiModel => 'ชื่อโมเดล';

  @override
  String get aiKey => 'API key';

  @override
  String get aiSave => 'บันทึก';

  @override
  String get aiSaved => 'บันทึกแล้ว';

  @override
  String get aiTest => 'ทดสอบ';

  @override
  String get aiTestOk => 'AI ตอบกลับแล้ว ใช้งานได้';

  @override
  String get aiErrUrl => 'ที่อยู่ต้องขึ้นต้นด้วย https://';

  @override
  String get aiErrKey => 'key ถูกปฏิเสธ';

  @override
  String get aiErrNetwork => 'เชื่อมต่อบริการไม่ได้';

  @override
  String get aiErrTimeout => 'บริการตอบช้าเกินไป';

  @override
  String get aiErrFormat => 'คำตอบไม่อยู่ในรูปแบบที่คาด ตรวจชื่อโมเดล';

  @override
  String get aiErrOther => 'บริการตอบกลับเป็นข้อผิดพลาด';

  @override
  String get aiErrIncomplete => 'กรอกชื่อโมเดลและ key ก่อน';

  @override
  String get sceneSources => 'ที่มาของค่าตั้ง';

  @override
  String get sourcesAppChoices => 'ค่าที่แอปเลือกเอง';

  @override
  String get stackCancelled => 'หยุดแล้ว';

  @override
  String get cameraEnhanceShot => 'ปรับภาพ';

  @override
  String get sceneStarTrails => 'เส้นแสงดาว';

  @override
  String get cameraSuggestTap => 'แตะเพื่อตั้งค่า';

  @override
  String get aiProviderApple =>
      'Apple Intelligence (ใน iPhone เครื่องนี้ ไม่ต้องใส่ key)';

  @override
  String get aiProviderAppleShort => 'Apple';

  @override
  String get aiProviderGemini => 'Gemini';

  @override
  String get aiProviderSelect => 'เลือกผู้ให้บริการ AI';

  @override
  String get aiProviderOwn => 'AI ของฉันเอง (ใส่ key)';

  @override
  String get aiAppleReady =>
      'พร้อมใช้ใน iPhone เครื่องนี้ ไม่ต้องใส่ key ไม่ต้องมีบัญชี ไม่มีข้อมูลออกจากเครื่อง';

  @override
  String get aiAppleChecking => 'กำลังตรวจ Apple Intelligence…';

  @override
  String get aiAppleNotEligible =>
      'iPhone เครื่องนี้ไม่รองรับ Apple Intelligence';

  @override
  String get aiAppleNotEnabled =>
      'Apple Intelligence ปิดอยู่ ไปเปิดในตั้งค่าของ iPhone';

  @override
  String get aiAppleNotReady => 'โมเดลของ Apple ยังไม่พร้อม ลองใหม่ภายหลัง';

  @override
  String get aiAppleOsOld => 'การวิเคราะห์ภาพต้องใช้ iOS 27 ขึ้นไป';

  @override
  String get aiAppleOther => 'ตอนนี้ยังใช้ Apple Intelligence ไม่ได้';

  @override
  String get aiAppleLanguages =>
      'การใช้ Apple Intelligence ขึ้นกับ iPhone และภาษาที่รองรับ';

  @override
  String get aiPasteKey => 'วาง key';

  @override
  String get aiPickModel => 'เลือกโมเดลจากรายการ';
}
