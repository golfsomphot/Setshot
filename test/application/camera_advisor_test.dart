import 'package:flutter_test/flutter_test.dart';
import 'package:cliplift/features/video_enhance/application/camera_advisor.dart';

void main() {
  const advisor = RuleCameraAdvisor();
  const capabilities = <String, Object?>{
    'zoomRange': [0.5, 8.0],
  };

  Future<CameraAdvice?> ask(String text) => advisor.advise(text, capabilities);

  test('Thai and English requests map to the built-in scenes', () async {
    expect((await ask('อยากถ่ายดาว'))?.scene, 'nightSky');
    expect((await ask('shoot the milky way'))?.scene, 'nightSky');
    expect((await ask('พระจันทร์เต็มดวง'))?.scene, 'moon');
    expect((await ask('Sunset on the beach'))?.scene, 'sunset');
    expect((await ask('ถ่ายพลุ'))?.scene, 'fireworks');
    expect((await ask('ไปคอนเสิร์ต'))?.scene, 'concert');
    expect((await ask('เด็กวิ่งเล่น'))?.scene, 'sports');
    expect((await ask('อัตโนมัติ'))?.scene, 'automatic');
  });

  test('scene advice sends only the scene name', () async {
    expect((await ask('ถ่ายดาว'))?.settings, {'scene': 'nightSky'});
  });

  test('zoom is read from "ซูม 4", "4x", "4 เท่า" and "zoom 4"', () async {
    for (final text in ['ซูม 4', '4x', '4 เท่า', 'zoom 4', '4×']) {
      final advice = await ask('ถ่ายดาว $text');
      expect(advice?.settings['zoom'], 4.0, reason: text);
    }
  });

  test('zoom is clamped to what the camera reported', () async {
    expect((await ask('ซูม 20'))?.settings['zoom'], 8.0);
    expect((await ask('ซูม 0.1'))?.settings['zoom'], 0.5);
  });

  test('zoom alone keeps the current scene', () async {
    final advice = await ask('ซูม 2 เท่า');
    expect(advice?.scene, isNull);
    expect(advice?.settings, {'keepScene': true, 'zoom': 2.0});
  });

  test('short phrases press the camera buttons; longer ones stay scenes', () async {
    expect((await ask('ถ่าย'))?.command, 'shutter');
    expect((await ask('ถ่ายรูป!'))?.command, 'shutter');
    expect((await ask('Take photo'))?.command, 'shutter');
    expect((await ask('อัดวิดีโอ'))?.command, 'record');
    expect((await ask('หยุด'))?.command, 'stop');
    expect((await ask('สลับกล้อง'))?.command, 'flip');
    expect((await ask('เปิดแฟลช'))?.command, 'flash');
    expect((await ask('ถ่ายดาว'))?.command, isNull);
    expect((await ask('ถ่ายดาว'))?.scene, 'nightSky');
  });

  test('an unknown request is not understood', () async {
    expect(await ask('สวัสดี'), isNull);
    expect(await ask(''), isNull);
  });
}
