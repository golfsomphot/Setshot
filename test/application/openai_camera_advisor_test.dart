import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:cliplift/features/video_enhance/application/ai_settings.dart';
import 'package:cliplift/features/video_enhance/application/camera_advisor.dart';
import 'package:cliplift/features/video_enhance/application/openai_camera_advisor.dart';

const _caps = <String, Object?>{
  'kind': 'photo',
  'scenes': ['automatic', 'concert', 'nightSky'],
  'zoomRange': [0.5, 8.0],
  'isoRange': [25.0, 3000.0],
  'photoShutterSeconds': [0.0002, 0.5],
  'videoShutterSecondsMax': 0.0417,
  'exposureBiasRange': [-8.0, 8.0],
  'whiteBalanceKelvinRange': [3000.0, 8000.0],
};

const _ready = AiSettings(enabled: true, provider: AiSettings.ownProvider, consented: true, model: 'test-model', apiKey: 'sk-secret');

AiHttpResponse _chat(Object content, {int status = 200}) => AiHttpResponse(
      status,
      jsonEncode({
        'choices': [
          {
            'message': {'content': content is String ? content : jsonEncode(content)}
          }
        ]
      }),
    );

void main() {
  group('request', () {
    test('goes to {baseUrl}/chat/completions with the key in the header only', () async {
      Uri? uri;
      Map<String, String>? headers;
      String? body;
      final advisor = OpenAiCameraAdvisor(_ready, post: (u, h, b, t) async {
        uri = u;
        headers = h;
        body = b;
        return _chat({'scene': 'nightSky'});
      });
      await advisor.advise('ถ่ายดาว', _caps);
      expect(uri.toString(), 'https://api.openai.com/v1/chat/completions');
      expect(headers?['Authorization'], 'Bearer sk-secret');
      expect(body, isNot(contains('sk-secret')));
      final sent = jsonDecode(body!) as Map;
      expect(sent['model'], 'test-model');
      final user = jsonDecode(((sent['messages'] as List).last as Map)['content'] as String) as Map;
      expect(user['request'], 'ถ่ายดาว');
      expect(user['language'], 'th');
      expect((user['capabilities'] as Map)['zoomRange'], [0.5, 8.0]);
    });

    test('refuses a non-https address', () async {
      final advisor = OpenAiCameraAdvisor(_ready.copyWith(baseUrl: 'http://example.com/v1'),
          post: (u, h, b, t) async => fail('must not call'));
      expect(() => advisor.ask('stars', _caps), throwsA(isA<AiRequestException>().having((e) => e.reason, 'reason', 'url')));
    });

    test('maps failures to short reasons', () async {
      Future<String> reasonOf(Future<AiHttpResponse> Function() post) async {
        try {
          await OpenAiCameraAdvisor(_ready, post: (u, h, b, t) => post()).ask('x', _caps);
        } on AiRequestException catch (e) {
          return e.reason;
        }
        return 'none';
      }

      expect(await reasonOf(() async => const AiHttpResponse(401, '{}')), 'key');
      expect(await reasonOf(() async => const AiHttpResponse(500, '{}')), 'http 500');
      expect(await reasonOf(() async => const AiHttpResponse(200, 'not json')), 'format');
      expect(await reasonOf(() async => _chat('not json either')), 'format');
      expect(await reasonOf(() => Future<AiHttpResponse>.error(TimeoutException('slow'))), 'timeout');
      expect(await reasonOf(() => Future<AiHttpResponse>.error(const SocketException('offline'))), 'network');
    });

    test('is off until enabled, consented, and given a model and key', () async {
      var calls = 0;
      Future<AiHttpResponse> post(u, h, b, t) async {
        calls++;
        return _chat({'scene': 'concert'});
      }

      for (final settings in [
        _ready.copyWith(enabled: false),
        _ready.copyWith(consented: false),
        _ready.copyWith(model: ''),
        _ready.copyWith(apiKey: ' '),
        _ready.copyWith(baseUrl: 'http://x'),
      ]) {
        expect(await OpenAiCameraAdvisor(settings, post: post).advise('concert', _caps), isNull);
      }
      expect(calls, 0);
    });
  });

  group('the answer is untrusted', () {
    CameraAdvice? advice(Map<String, Object?> reply, [Map<String, Object?> caps = _caps]) =>
        OpenAiCameraAdvisor.adviceFrom(reply, caps);

    test('numbers are clamped to the camera ranges', () {
      final result = advice({'shutter': 30, 'iso': 99999, 'bias': -50, 'kelvin': 100, 'zoom': 40, 'focus': 'infinity'});
      expect(result?.settings, {
        'shutter': 0.5,
        'iso': 3000.0,
        'bias': -8.0,
        'kelvin': 3000.0,
        'focus': 'infinity',
        'zoom': 8.0,
      });
    });

    test('video shutter cannot be longer than one frame', () {
      final result = advice({'shutter': 0.4}, {..._caps, 'kind': 'video'});
      expect(result?.settings['shutter'], closeTo(0.0417, 1e-9));
    });

    test('unknown keys, wrong types and NaN are dropped', () {
      final result = advice({'shutter': '1', 'iso': double.nan, 'exec': 'rm -rf', 'zoom': 2, 'fps': 60, 'focus': 'weird'});
      expect(result?.settings, {'zoom': 2.0});
    });

    test('a scene must be one the camera reported', () {
      expect(advice({'scene': 'nightSky', 'zoom': 4})?.settings, {'scene': 'nightSky', 'zoom': 4.0});
      expect(advice({'scene': 'laser'}), isNull);
    });

    test('the explanation is kept (cleaned, shortened) but is not advice on its own', () {
      final result = advice({'iso': 800, 'explanation': 'Dark sky\nneeds a long exposure. ${'x' * 300}'});
      final text = result?.settings['explanation'] as String;
      expect(text.length, 240);
      expect(text, isNot(contains('\n')));
      expect(advice({'explanation': 'only words'}), isNull);
    });

    test('name is trimmed, cleaned and shortened; a lone name is not advice', () {
      final result = advice({'iso': 800, 'name': '  Stars\n${'x' * 40}'});
      expect((result?.settings['name'] as String).length, 24);
      expect(result?.settings['name'], isNot(contains('\n')));
      expect(advice({'name': 'Only a name'}), isNull);
      expect(advice({}), isNull);
    });
  });

  group('AI first, rules as the safety net', () {
    const rules = RuleCameraAdvisor();

    test('a button phrase never waits for the AI', () async {
      final advisor = AiFirstCameraAdvisor(
          rules: rules, ai: OpenAiCameraAdvisor(_ready, post: (u, h, b, t) async => fail('must not call')));
      expect((await advisor.advise('ถ่าย', _caps))?.command, 'shutter');
    });

    test('the AI answer wins over the keyword rules', () async {
      final advisor = AiFirstCameraAdvisor(
          rules: rules, ai: OpenAiCameraAdvisor(_ready, post: (u, h, b, t) async => _chat({'shutter': 0.25, 'iso': 800})));
      expect((await advisor.advise('ถ่ายดาว', _caps))?.settings, {'shutter': 0.25, 'iso': 800.0});
    });

    test('offline, bad key or an empty answer falls back to the rules', () async {
      for (final post in <AiHttpPost>[
        (u, h, b, t) => Future<AiHttpResponse>.error(const SocketException('offline')),
        (u, h, b, t) async => const AiHttpResponse(401, '{}'),
        (u, h, b, t) async => _chat(<String, Object?>{}),
      ]) {
        final advisor = AiFirstCameraAdvisor(rules: rules, ai: OpenAiCameraAdvisor(_ready, post: post));
        expect((await advisor.advise('ถ่ายดาว', _caps))?.scene, 'nightSky');
      }
    });

    test('without an AI the rules answer, and an unknown request is not understood', () async {
      const advisor = AiFirstCameraAdvisor(rules: rules);
      expect((await advisor.advise('ถ่ายพลุ', _caps))?.scene, 'fireworks');
      expect(await advisor.advise('hello', _caps), isNull);
    });
  });
}
