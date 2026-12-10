import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Controls one [SceneCameraView]. Calls made before the view attaches are applied on attach.
class SceneCameraController {
  MethodChannel? _channel;
  bool _active = true;

  /// The camera's AI mode asks this for settings: [text] is what the user said or typed,
  /// [capabilities] what the camera can do. Return a settings map, or null if not understood.
  Future<Map<String, Object?>?> Function(String text, Map<String, Object?> capabilities)? onAdvise;

  /// The user tapped "enhance" on a clip the camera just saved: [kind] is `video`, [path] a copy to open.
  void Function(String kind, String path)? onEnhance;

  void _attach(int viewId) {
    _channel = MethodChannel('video_enhancer_native/scene_camera_$viewId')
      ..setMethodCallHandler((call) async {
        final arguments = call.arguments;
        if (call.method == 'enhance' && arguments is Map) {
          onEnhance?.call(arguments['kind'] as String? ?? '', arguments['path'] as String? ?? '');
          return null;
        }
        if (call.method != 'advise') throw MissingPluginException();
        final handler = onAdvise;
        if (handler == null || arguments is! Map) return null;
        final capabilities = arguments['capabilities'];
        return handler(
          arguments['text'] as String? ?? '',
          capabilities is Map ? capabilities.cast<String, Object?>() : const {},
        );
      });
    if (!_active) setActive(false);
  }

  @visibleForTesting
  void attachForTest(int viewId) => _attach(viewId);

  /// Starts or stops the camera session (stopped while the page is not visible).
  Future<void> setActive(bool active) async {
    _active = active;
    try {
      await _channel?.invokeMethod<void>('setActive', {'active': active});
    } on PlatformException {
      // View already disposed.
    } on MissingPluginException {
      // View not attached yet.
    }
  }

  Future<void> dispose() async {
    final channel = _channel;
    _channel = null;
    channel?.setMethodCallHandler(null);
    try {
      await channel?.invokeMethod<void>('dispose');
    } on PlatformException {
      // View already disposed.
    } on MissingPluginException {
      // View not attached.
    }
  }
}

/// Live iPhone camera with AI setup, lenses and RAW drawn by the native view.
class SceneCameraView extends StatelessWidget {
  const SceneCameraView({super.key, required this.controller, required this.labels});

  final SceneCameraController controller;

  /// Localised texts for the native controls (see `SceneCameraViewController`).
  final Map<String, String> labels;

  static const viewType = 'video_enhancer_native/scene_camera';

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return const SizedBox.shrink();
    return UiKitView(
      viewType: viewType,
      creationParams: labels,
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: controller._attach,
    );
  }
}
