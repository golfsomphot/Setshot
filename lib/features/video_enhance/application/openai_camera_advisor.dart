import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'ai_settings.dart';
import 'camera_advisor.dart';

class AiHttpResponse {
  const AiHttpResponse(this.statusCode, this.body);
  final int statusCode;
  final String body;
}

typedef AiHttpPost = Future<AiHttpResponse> Function(
    Uri uri, Map<String, String> headers, String body, Duration timeout);
typedef AiHttpGet = Future<AiHttpResponse> Function(Uri uri, Map<String, String> headers, Duration timeout);

Future<AiHttpResponse> _ioGet(Uri uri, Map<String, String> headers, Duration timeout) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final request = await client.getUrl(uri).timeout(timeout);
    headers.forEach(request.headers.set);
    final response = await request.close().timeout(timeout);
    final text = await response.transform(utf8.decoder).join().timeout(timeout);
    return AiHttpResponse(response.statusCode, text);
  } finally {
    client.close(force: true);
  }
}

Future<AiHttpResponse> _ioPost(Uri uri, Map<String, String> headers, String body, Duration timeout) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final request = await client.postUrl(uri).timeout(timeout);
    headers.forEach(request.headers.set);
    request.add(utf8.encode(body));
    final response = await request.close().timeout(timeout);
    final text = await response.transform(utf8.decoder).join().timeout(timeout);
    return AiHttpResponse(response.statusCode, text);
  } finally {
    client.close(force: true);
  }
}

/// Asks an OpenAI-compatible chat model (`{baseUrl}/chat/completions`) which camera settings fit a
/// request. The answer is untrusted: only known keys are kept and every number is clamped to what the
/// camera reported, so the model can only choose values, never reach beyond the camera's limits.
class OpenAiCameraAdvisor implements CameraAdvisor {
  OpenAiCameraAdvisor(this.settings, {AiHttpPost? post, this.timeout = const Duration(seconds: 8)})
      : _post = post ?? _ioPost;

  final AiSettings settings;
  final Duration timeout;
  final AiHttpPost _post;

  static const systemPrompt = 'You set up a phone camera. Reply with ONE JSON object only, no markdown. '
      'Allowed keys: shutter (seconds), iso, bias (EV), '
      'kelvin, focus ("infinity" or omit), fps; zoom (1 = main camera) may go with either; '
      'name (a short title, max 24 characters, in the request language or capabilities.language if empty); '
      'explanation (one or two plain sentences, in the request language or capabilities.language if empty, saying why these settings suit the request). '
      'Stay inside the ranges in capabilities. For stars or night sky use a long shutter, high ISO and '
      'infinity focus. For moving subjects use a short shutter. In video the shutter cannot be longer than '
      'capabilities.videoShutterSecondsMax. capabilities.lensAperture is the phone lens f-number: guides written '
      'for f/8 or f/11 need much shorter shutters on a phone (light scales with the f-number squared). '
      'If an image is attached, inspect the live camera preview and choose settings even when request is empty. If no image is attached and the request is not about taking photos or video, reply {}. '
      'The user message is JSON: {request, language, capabilities}.';

  @override
  Future<CameraAdvice?> advise(String request, Map<String, Object?> capabilities) async {
    if (!settings.enabled || !settings.ownReady) return null;
    final reply = await ask(request, capabilities);
    return reply == null ? null : adviceFrom(reply, capabilities);
  }

  /// The model's JSON object, or null. Throws [AiRequestException] when the call itself fails
  /// (used by the "test" button; [advise] callers fall back to the offline rules).
  Future<Map<String, Object?>?> ask(String request, Map<String, Object?> capabilities) async {
    final base = settings.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse('$base/chat/completions');
    if (uri == null || uri.scheme != 'https') throw const AiRequestException('url');
    final body = jsonEncode({
      'model': settings.model.trim(),
      'temperature': 0.2,
      'response_format': {'type': 'json_object'},
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {
          'role': 'user',
          'content': jsonEncode({'request': request, 'language': _language(request), 'capabilities': capabilities}),
        },
      ],
    });
    final AiHttpResponse response;
    try {
      response = await _post(
        uri,
        {'Content-Type': 'application/json', 'Authorization': 'Bearer ${settings.apiKey.trim()}'},
        body,
        timeout,
      );
    } on TimeoutException {
      throw const AiRequestException('timeout');
    } on SocketException {
      throw const AiRequestException('network');
    } on HandshakeException {
      throw const AiRequestException('network');
    }
    if (response.statusCode == 401 || response.statusCode == 403) throw const AiRequestException('key');
    if (response.statusCode != 200) throw AiRequestException('http ${response.statusCode}');
    try {
      final content = (((jsonDecode(response.body) as Map)['choices'] as List).first as Map)['message'] as Map;
      final parsed = jsonDecode(content['content'] as String);
      return parsed is Map ? parsed.cast<String, Object?>() : null;
    } on Object {
      throw const AiRequestException('format');
    }
  }

  /// Model ids from `GET {baseUrl}/models` (OpenAI-compatible: `data[].id`), so the user can pick one
  /// instead of typing it.
  static Future<List<String>> listModels(AiSettings settings, {AiHttpGet? get}) async {
    final base = settings.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse('$base/models');
    if (uri == null || uri.scheme != 'https') throw const AiRequestException('url');
    final AiHttpResponse response;
    try {
      response = await (get ?? _ioGet)(uri, {'Authorization': 'Bearer ${settings.apiKey.trim()}'}, const Duration(seconds: 8));
    } on TimeoutException {
      throw const AiRequestException('timeout');
    } on SocketException {
      throw const AiRequestException('network');
    } on HandshakeException {
      throw const AiRequestException('network');
    }
    if (response.statusCode == 401 || response.statusCode == 403) throw const AiRequestException('key');
    if (response.statusCode != 200) throw AiRequestException('http ${response.statusCode}');
    try {
      final data = (jsonDecode(response.body) as Map)['data'] as List;
      final ids = [for (final item in data) if (item is Map && item['id'] is String) item['id'] as String]..sort();
      return ids;
    } on Object {
      throw const AiRequestException('format');
    }
  }

  static String _language(String text) => RegExp(r'[฀-๿]').hasMatch(text) ? 'th' : 'en';

  /// Keeps only known keys and clamps numbers to the camera's ranges. null = nothing usable.
  static CameraAdvice? adviceFrom(Map<String, Object?> reply, Map<String, Object?> capabilities) {
    double? number(String key) {
      final value = reply[key];
      return value is num && value.isFinite ? value.toDouble() : null;
    }

    double? clamped(String key, Object? range) {
      final value = number(key);
      if (value == null) return null;
      if (range is List && range.length == 2 && range[0] is num && range[1] is num) {
        return value.clamp((range[0] as num).toDouble(), (range[1] as num).toDouble()).toDouble();
      }
      return value;
    }

    final settings = <String, Object?>{};
    final zoom = clamped('zoom', capabilities['zoomRange']);
    final scene = reply['scene'];
    final scenes = capabilities['scenes'];
    if (scene is String && scenes is List && scenes.contains(scene)) {
      settings['scene'] = scene;
      if (zoom != null) settings['zoom'] = zoom;
      return CameraAdvice(scene: scene, settings: settings);
    }
    final isVideo = capabilities['kind'] == 'video';
    final shutterRange = capabilities['photoShutterSeconds'];
    var shutter = clamped('shutter', shutterRange);
    final videoMax = capabilities['videoShutterSecondsMax'];
    if (shutter != null && isVideo && videoMax is num && shutter > videoMax) shutter = videoMax.toDouble();
    if (shutter != null) settings['shutter'] = shutter;
    final iso = clamped('iso', capabilities['isoRange']);
    if (iso != null) settings['iso'] = iso;
    final bias = clamped('bias', capabilities['exposureBiasRange']);
    if (bias != null) settings['bias'] = bias;
    final kelvin = clamped('kelvin', capabilities['whiteBalanceKelvinRange']);
    if (kelvin != null) settings['kelvin'] = kelvin;
    if (reply['focus'] == 'infinity') settings['focus'] = 'infinity';
    final fps = number('fps');
    if (fps != null && (fps == 24 || fps == 30)) settings['fps'] = fps.toInt();
    if (zoom != null) settings['zoom'] = zoom;
    final name = reply['name'];
    if (name is String) {
      final clean = name.replaceAll(RegExp(r'[\u0000-\u001F]'), '').trim();
      if (clean.isNotEmpty) settings['name'] = clean.length > 24 ? clean.substring(0, 24) : clean;
    }
    if (settings.isEmpty || settings.keys.every((key) => key == 'name')) return null;
    final explanation = reply['explanation'];
    if (explanation is String) {
      final clean = explanation.replaceAll(RegExp(r'[\u0000-\u001F]'), ' ').trim();
      if (clean.isNotEmpty) settings['explanation'] = clean.length > 240 ? clean.substring(0, 240) : clean;
    }
    return CameraAdvice(settings: settings);
  }
}

/// Why an AI call failed; never contains the key or the request.
class AiRequestException implements Exception {
  const AiRequestException(this.reason);
  final String reason;

  @override
  String toString() => 'AiRequestException($reason)';
}

/// Button presses ("ถ่าย") are handled instantly by the rules; everything else goes to the AI when it
/// is configured, and falls back to the rules when the AI is off, offline or answers nothing usable.
class AiFirstCameraAdvisor implements CameraAdvisor {
  const AiFirstCameraAdvisor({required this.rules, this.ai});
  final CameraAdvisor rules;
  final CameraAdvisor? ai;

  @override
  Future<CameraAdvice?> advise(String request, Map<String, Object?> capabilities) async {
    final fromRules = await rules.advise(request, capabilities);
    if (fromRules?.command != null) return fromRules;
    final ai = this.ai;
    if (ai != null) {
      try {
        final fromAi = await ai.advise(request, capabilities);
        if (fromAi != null) return fromAi;
      } on AiRequestException {
        // Offline, bad key, timeout: the rules still answer.
      }
    }
    return fromRules;
  }
}
