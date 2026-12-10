import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cliplift/features/video_enhance/application/ai_settings.dart';
import 'package:cliplift/features/video_enhance/application/apple_camera_advisor.dart';
import 'package:cliplift/features/video_enhance/application/camera_advisor.dart';
import 'package:cliplift/features/video_enhance/application/openai_camera_advisor.dart';

const _caps = <String, Object?>{
  'kind': 'photo',
  'scenes': ['automatic', 'nightSky'],
  'zoomRange': [0.5, 8.0],
  'isoRange': [25.0, 3000.0],
  'photoShutterSeconds': [0.0002, 0.5],
};
const _apple = AiSettings(enabled: true);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Apple needs no key or consent: enabling it is enough', () {
    expect(_apple.usesApple, isTrue);
    expect(_apple.ready, isTrue);
    expect(_apple.copyWith(enabled: false).ready, isFalse);
    expect(const AiSettings(enabled: true, provider: AiSettings.ownProvider).ready, isFalse);
    expect(AiSettings.fromJson(_apple.copyWith(provider: AiSettings.ownProvider).toJson()).provider, AiSettings.ownProvider);
    expect(AiSettings.fromJson({'enabled': true, 'provider': 'weird'}).provider, AiSettings.appleProvider);
  });

  test('the answer is filtered like the online one, even when wrapped in words', () async {
    String? sentInstructions;
    String? sentPrompt;
    final advisor = AppleCameraAdvisor(_apple, respond: (instructions, prompt) async {
      sentInstructions = instructions;
      sentPrompt = prompt;
      return 'Sure! ```json\n{"shutter": 30, "iso": 99999, "focus": "infinity", "exec": "x"}\n``` done';
    });
    final advice = await advisor.advise('ถ่ายดาว', _caps);
    expect(advice?.settings, {'shutter': 0.5, 'iso': 3000.0, 'focus': 'infinity'});
    expect(sentInstructions, OpenAiCameraAdvisor.systemPrompt);
    expect((jsonDecode(sentPrompt!) as Map)['request'], 'ถ่ายดาว');
  });

  test('a preview image goes to the local model and is omitted from the text prompt', () async {
    String? sentImage;
    String? sentPrompt;
    final advisor = AppleCameraAdvisor(_apple, respondWithImage: (instructions, prompt, image) async {
      sentImage = image;
      sentPrompt = prompt;
      return '{"iso":99999,"shutter":30,"exec":"x"}';
    });
    final advice = await advisor.advise('', {..._caps, 'imageBase64': 'preview-bytes'});
    expect(sentImage, 'preview-bytes');
    expect(sentPrompt, isNot(contains('preview-bytes')));
    expect(advice?.settings, {'shutter': 0.5, 'iso': 3000.0});
  });

  test('a written request and preview image reach the same model call', () async {
    String? promptSent;
    String? imageSent;
    final advisor = AppleCameraAdvisor(_apple, respondWithImage: (instructions, prompt, image) async {
      promptSent = prompt;
      imageSent = image;
      return '{"bias":1}';
    });
    final advice = await advisor.advise('ถ่ายคนให้สว่างขึ้น', {
      ..._caps,
      'language': 'th',
      'imageBase64': 'preview-bytes',
    });
    final prompt = jsonDecode(promptSent!) as Map;
    expect(prompt['request'], 'ถ่ายคนให้สว่างขึ้น');
    expect((prompt['capabilities'] as Map)['language'], 'th');
    expect(promptSent, isNot(contains('preview-bytes')));
    expect(imageSent, 'preview-bytes');
    expect(advice?.settings, {'bias': 1.0});
  });

  test('no JSON, an empty answer or a refused session gives no advice', () async {
    Future<CameraAdvice?> ask(Future<String?> Function() respond) =>
        AppleCameraAdvisor(_apple, respond: (i, p) => respond()).advise('x', _caps);
    expect(await ask(() async => 'I cannot help with that'), isNull);
    expect(await ask(() async => null), isNull);
    expect(await ask(() async => '{}'), isNull);
    expect(() => ask(() => Future<String?>.error(PlatformException(code: 'APPLE_MODEL_FAILED'))),
        throwsA(isA<AiRequestException>()));
  });

  test('it is off when switched off or when the user chose their own service', () async {
    final advisor = AppleCameraAdvisor(_apple.copyWith(enabled: false), respond: (i, p) async => fail('must not call'));
    expect(await advisor.advise('x', _caps), isNull);
    final own = AppleCameraAdvisor(_apple.copyWith(provider: AiSettings.ownProvider), respond: (i, p) async => fail('must not call'));
    expect(await own.advise('x', _caps), isNull);
  });

  test('a missing Apple model reports unavailable instead of throwing', () async {
    expect((await readAppleModelStatus()).available, isFalse);
  });

  group('model list', () {
    const own = AiSettings(enabled: true, provider: AiSettings.ownProvider, consented: true, model: 'm', apiKey: 'sk-k');

    test('reads ids from GET {baseUrl}/models, sorted, key in the header only', () async {
      Uri? uri;
      Map<String, String>? headers;
      final ids = await OpenAiCameraAdvisor.listModels(own, get: (u, h, t) async {
        uri = u;
        headers = h;
        return AiHttpResponse(200, jsonEncode({'data': [{'id': 'b-model'}, {'id': 'a-model'}, {'nope': 1}]}));
      });
      expect(ids, ['a-model', 'b-model']);
      expect(uri.toString(), 'https://api.openai.com/v1/models');
      expect(headers?['Authorization'], 'Bearer sk-k');
    });

    test('maps failures to short reasons and refuses plain http', () async {
      Future<String> reasonOf(Future<AiHttpResponse> Function() get, [AiSettings s = own]) async {
        try {
          await OpenAiCameraAdvisor.listModels(s, get: (u, h, t) => get());
        } on AiRequestException catch (e) {
          return e.reason;
        }
        return 'none';
      }

      expect(await reasonOf(() async => const AiHttpResponse(401, '{}')), 'key');
      expect(await reasonOf(() async => const AiHttpResponse(200, 'oops')), 'format');
      expect(await reasonOf(() => Future<AiHttpResponse>.error(TimeoutException('slow'))), 'timeout');
      expect(await reasonOf(() => Future<AiHttpResponse>.error(const SocketException('off'))), 'network');
      expect(await reasonOf(() async => fail('no call'), own.copyWith(baseUrl: 'http://x')), 'url');
    });
  });
}
