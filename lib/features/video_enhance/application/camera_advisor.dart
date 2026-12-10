/// Camera setup proposed for a request such as "shoot stars".
///
/// `settings` is sent to the camera as is; the camera clamps every value to what the phone can do.
/// Keys: `scene` (a built-in scene), or `shutter` (s), `iso`, `bias` (EV), `kelvin`, `focus`
/// ("infinity"), `zoom` (1 = main camera), `fps`, `name`. `keepScene: true` changes only the zoom.
class CameraAdvice {
  const CameraAdvice({required this.settings, this.scene});
  final Map<String, Object?> settings;

  /// `shutter`, `record`, `stop`, `flip` or `flash` when the request is a button press.
  String? get command => settings['command'] as String?;

  /// Built-in scene key when the advice is a scene (used to show its localised name).
  final String? scene;
}

abstract class CameraAdvisor {
  /// null = the request was not understood. [capabilities] is what the camera reported.
  Future<CameraAdvice?> advise(String request, Map<String, Object?> capabilities);
}

/// Offline keyword rules (Thai and English): no network, nothing leaves the phone.
class RuleCameraAdvisor implements CameraAdvisor {
  const RuleCameraAdvisor();

  static const _scenes = <String, List<String>>{
    'nightSky': ['ดาว', 'ทางช้างเผือก', 'star', 'milky', 'galaxy', 'astro'],
    'moon': ['พระจันทร์', 'จันทร์', 'moon'],
    'sunset': ['พระอาทิตย์', 'ตะวัน', 'อาทิตย์ตก', 'sunset', 'sunrise', 'golden'],
    'fireworks': ['พลุ', 'firework'],
    'concert': ['คอนเสิร์ต', 'เวที', 'ไลฟ์', 'concert', 'stage', 'live'],
    'sports': ['กีฬา', 'วิ่ง', 'เตะ', 'เคลื่อนไหว', 'sport', 'action'],
    'automatic': ['อัตโนมัติ', 'ปกติ', 'auto', 'normal'],
  };

  /// Whole-request phrases that press a button ("ถ่าย" alone is a command; "ถ่ายดาว" is a scene).
  static const _commands = <String, List<String>>{
    'shutter': ['ถ่าย', 'ถ่ายรูป', 'ถ่ายเลย', 'กดชัตเตอร์', 'shoot', 'snap', 'capture', 'takephoto', 'takeapicture'],
    'record': ['อัด', 'อัดเลย', 'อัดวิดีโอ', 'เริ่มอัด', 'record', 'startrecording'],
    'stop': ['หยุด', 'หยุดอัด', 'stop', 'stoprecording'],
    'flip': ['สลับกล้อง', 'กล้องหน้า', 'กล้องหลัง', 'flip', 'flipcamera', 'selfie'],
    'flash': ['แฟลช', 'เปิดแฟลช', 'ปิดแฟลช', 'ไฟฉาย', 'flash', 'torch'],
  };

  static final _zoom = RegExp(r'(?:ซูม|zoom)\s*(\d+(?:\.\d+)?)|(\d+(?:\.\d+)?)\s*(?:x|×|เท่า)');

  @override
  Future<CameraAdvice?> advise(String request, Map<String, Object?> capabilities) async {
    final text = request.toLowerCase();
    final whole = text.replaceAll(RegExp(r'[\s.,!?]'), '');
    for (final entry in _commands.entries) {
      if (entry.value.contains(whole)) return CameraAdvice(settings: {'command': entry.key});
    }
    String? scene;
    for (final entry in _scenes.entries) {
      if (entry.value.any(text.contains)) {
        scene = entry.key;
        break;
      }
    }
    final match = _zoom.firstMatch(text);
    var zoom = match == null ? null : double.tryParse(match.group(1) ?? match.group(2) ?? '');
    final range = capabilities['zoomRange'];
    if (zoom != null && range is List && range.length == 2) {
      zoom = zoom.clamp((range[0] as num).toDouble(), (range[1] as num).toDouble()).toDouble();
    }
    if (scene == null && zoom == null) return null;
    return CameraAdvice(
      scene: scene,
      settings: {
        if (scene != null) 'scene': scene else 'keepScene': true,
        if (zoom != null) 'zoom': zoom,
      },
    );
  }
}
