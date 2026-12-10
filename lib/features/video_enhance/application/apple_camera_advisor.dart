import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:video_enhancer_native/video_enhancer_native.dart';

import 'ai_settings.dart';
import 'camera_advisor.dart';
import 'openai_camera_advisor.dart';

typedef AppleRespond = Future<String?> Function(String instructions, String prompt);
typedef AppleRespondImage = Future<String?> Function(String instructions, String prompt, String imageBase64);

/// What Apple Intelligence reports on this phone.
class AppleModelStatus {
  const AppleModelStatus({required this.available, this.reason = ''});
  final bool available;
  final String reason;
}

Future<AppleModelStatus> readAppleModelStatus([VideoEnhancerNative? native]) async {
  try {
    final status = await (native ?? VideoEnhancerNative()).appleModelStatus();
    return AppleModelStatus(available: status['available'] == true, reason: '${status['reason'] ?? ''}');
  } on PlatformException {
    return const AppleModelStatus(available: false, reason: 'error');
  } on MissingPluginException {
    return const AppleModelStatus(available: false, reason: 'unsupported');
  }
}

/// Camera advice from Apple's on-device model: no key, no account, nothing leaves the phone. It gets the
/// same instructions as the online advisor and its answer goes through the same filter, so it can only
/// choose values inside the camera's limits.
class AppleCameraAdvisor implements CameraAdvisor {
  AppleCameraAdvisor(this.settings, {AppleRespond? respond, AppleRespondImage? respondWithImage})
      : _respond = respond ?? _native,
        _respondImage = respondWithImage ?? _nativeImage;
  final AiSettings settings;
  final AppleRespond _respond;
  final AppleRespondImage _respondImage;

  static Future<String?> _nativeImage(String instructions, String prompt, String imageBase64) =>
      VideoEnhancerNative().appleModelRespond(instructions, prompt, imageBase64: imageBase64);

  static Future<String?> _native(String instructions, String prompt) =>
      VideoEnhancerNative().appleModelRespond(instructions, prompt);

  @override
  Future<CameraAdvice?> advise(String request, Map<String, Object?> capabilities) async {
    if (!settings.enabled || !settings.usesApple) return null;
    final String? text;
    try {
      final imageBase64 = capabilities['imageBase64'] as String?;
      final safeCapabilities = Map<String, Object?>.of(capabilities)..remove('imageBase64');
      final prompt = jsonEncode({'request': request, 'capabilities': safeCapabilities});
      text = imageBase64 == null
          ? await _respond(OpenAiCameraAdvisor.systemPrompt, prompt)
          : await _respondImage(OpenAiCameraAdvisor.systemPrompt, prompt, imageBase64);
    } on PlatformException {
      throw const AiRequestException('apple');
    } on MissingPluginException {
      throw const AiRequestException('apple');
    }
    final reply = firstJsonObject(text);
    return reply == null ? null : OpenAiCameraAdvisor.adviceFrom(reply, capabilities);
  }

  /// The small model may wrap its JSON in words or a code fence: take the first `{…}` that parses.
  static Map<String, Object?>? firstJsonObject(String? text) {
    if (text == null) return null;
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end <= start) return null;
    try {
      final parsed = jsonDecode(text.substring(start, end + 1));
      return parsed is Map ? parsed.cast<String, Object?>() : null;
    } on FormatException {
      return null;
    }
  }
}
