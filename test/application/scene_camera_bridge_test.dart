import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_enhancer_native/video_enhancer_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// What the native camera does when its AI mode asks for advice.
  Future<Object?> nativeAdvise(int viewId, Map<String, Object?> arguments) async {
    const codec = StandardMethodCodec();
    final reply = await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      'video_enhancer_native/scene_camera_$viewId',
      codec.encodeMethodCall(MethodCall('advise', arguments)),
      (_) {},
    );
    return reply == null ? null : codec.decodeEnvelope(reply);
  }

  test('the camera asks Flutter for advice and gets the settings back', () async {
    final controller = SceneCameraController()..attachForTest(11);
    String? heardText;
    Map<String, Object?>? heardCapabilities;
    controller.onAdvise = (text, capabilities) async {
      heardText = text;
      heardCapabilities = capabilities;
      return {'scene': 'nightSky', 'zoom': 4.0};
    };

    final reply = await nativeAdvise(11, {
      'text': 'ถ่ายดาว',
      'capabilities': {
        'zoomRange': [0.5, 8.0],
      },
    });
    expect(heardText, 'ถ่ายดาว');
    expect(heardCapabilities?['zoomRange'], [0.5, 8.0]);
    expect(reply, {'scene': 'nightSky', 'zoom': 4.0});
  });

  test('no advisor or no match answers null so the camera says it did not understand', () async {
    final controller = SceneCameraController()..attachForTest(12);
    expect(await nativeAdvise(12, {'text': 'hello', 'capabilities': <String, Object?>{}}), isNull);
    controller.onAdvise = (text, capabilities) async => null;
    expect(await nativeAdvise(12, {'text': 'hello', 'capabilities': <String, Object?>{}}), isNull);
  });
}
