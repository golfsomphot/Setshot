import 'dart:convert';
import 'dart:typed_data';

import 'package:cliplift/features/video_enhance/application/gemini_camera_advisor.dart';
import 'package:cliplift/features/video_enhance/application/openai_camera_advisor.dart';
import 'package:flutter_test/flutter_test.dart';

const _caps = <String, Object?>{
  'kind': 'photo',
  'language': 'th',
  'zoomRange': [0.5, 8.0],
  'isoRange': [25.0, 3000.0],
  'photoShutterSeconds': [0.0002, 1.0],
  'exposureBiasRange': [-2.0, 2.0],
  'whiteBalanceKelvinRange': [3000.0, 8000.0],
};

void main() {
  final sampleJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
  final sampleBase64 = base64Encode(sampleJpeg);

  test('image-only request decodes JPEG, omits imageBase64 and provider from prompt, and clamps output', () async {
    String? sentInstructions;
    String? sentPrompt;
    Uint8List? sentImage;

    final advisor = GeminiCameraAdvisor(
      generate: (instructions, prompt, image) async {
        sentInstructions = instructions;
        sentPrompt = prompt;
        sentImage = image;
        return '```json\n{"shutter": 10.0, "iso": 9000, "kelvin": 5600, "focus": "infinity", "unknown": 1}\n```';
      },
    );

    final advice = await advisor.advise('', {
      ..._caps,
      'provider': 'gemini',
      'imageBase64': sampleBase64,
    });

    expect(sentInstructions, OpenAiCameraAdvisor.systemPrompt);
    expect(sentImage, sampleJpeg);
    final decoded = jsonDecode(sentPrompt!) as Map<String, Object?>;
    expect(decoded['request'], '');
    final promptCaps = decoded['capabilities'] as Map<String, Object?>;
    expect(promptCaps.containsKey('imageBase64'), isFalse);
    expect(promptCaps.containsKey('provider'), isFalse);
    expect(advice?.settings, {
      'shutter': 1.0,
      'iso': 3000.0,
      'kelvin': 5600.0,
      'focus': 'infinity',
    });
  });

  test('image with written request forwards request text and returns filtered settings', () async {
    String? sentPrompt;
    final advisor = GeminiCameraAdvisor(
      generate: (instructions, prompt, image) async {
        sentPrompt = prompt;
        return '{"shutter": 0.004, "bias": -1.0, "zoom": 2.0}';
      },
    );

    final advice = await advisor.advise('ถ่ายคอนเสิร์ตไม่ให้คนเบลอ', {
      ..._caps,
      'provider': 'gemini',
      'imageBase64': sampleBase64,
    });

    final decoded = jsonDecode(sentPrompt!) as Map<String, Object?>;
    expect(decoded['request'], 'ถ่ายคอนเสิร์ตไม่ให้คนเบลอ');
    expect(advice?.settings, {
      'shutter': 0.004,
      'bias': -1.0,
      'zoom': 2.0,
    });
  });

  test('missing, empty, malformed, or oversized image returns null without calling Gemini', () async {
    final advisor = GeminiCameraAdvisor(
      generate: (instructions, prompt, image) async => fail('must not call Gemini without valid image'),
    );

    expect(await advisor.advise('ถ่ายดาว', _caps), isNull);
    expect(await advisor.advise('ถ่ายดาว', {..._caps, 'imageBase64': ''}), isNull);
    expect(await advisor.advise('ถ่ายดาว', {..._caps, 'imageBase64': '%%%not-base64%%%'}), isNull);
    expect(await advisor.advise('ถ่ายดาว', {..._caps, 'imageBase64': 'A' * 1400001}), isNull);
  });

  test('empty, non-JSON, or failing Gemini response is handled cleanly', () async {
    final emptyAdvisor = GeminiCameraAdvisor(generate: (i, p, img) async => '{}');
    expect(await emptyAdvisor.advise('', {..._caps, 'imageBase64': sampleBase64}), isNull);

    final plainTextAdvisor = GeminiCameraAdvisor(generate: (i, p, img) async => 'Sorry, cannot inspect');
    expect(await plainTextAdvisor.advise('', {..._caps, 'imageBase64': sampleBase64}), isNull);

    final throwingAdvisor = GeminiCameraAdvisor(
      generate: (i, p, img) => Future<String?>.error(const AiRequestException('gemini')),
    );
    expect(
      () => throwingAdvisor.advise('', {..._caps, 'imageBase64': sampleBase64}),
      throwsA(isA<AiRequestException>()),
    );
  });
}
