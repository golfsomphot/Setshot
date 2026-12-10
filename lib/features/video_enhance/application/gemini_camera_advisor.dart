import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../firebase_options.dart';
import 'apple_camera_advisor.dart';
import 'camera_advisor.dart';
import 'openai_camera_advisor.dart';

typedef GeminiGenerate = Future<String?> Function(String instructions, String prompt, Uint8List image);

/// Sends one camera preview to Gemini through Firebase AI Logic.
class GeminiCameraAdvisor implements CameraAdvisor {
  GeminiCameraAdvisor({GeminiGenerate? generate}) : _generate = generate ?? _generateWithFirebase;

  final GeminiGenerate _generate;
  static Future<void>? _initialization;

  static Future<void> _initializeFirebase() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
    // Note: Do NOT touch FirebaseAppCheck.instance until App Check is registered for this iOS app
    // in Firebase Console; touching FirebaseAppCheck.instance registers it on FirebaseApp, causing
    // FirebaseAI to call appCheck.getToken() and fail before sending the Gemini request.
  }

  static Future<String?> _generateWithFirebase(String instructions, String prompt, Uint8List image) async {
    try {
      await (_initialization ??= _initializeFirebase());
      final model = FirebaseAI.googleAI().generativeModel(model: 'gemini-3.5-flash-lite');
      final response = await model.generateContent([
        Content.multi([TextPart('$instructions\n$prompt'), InlineDataPart('image/jpeg', image)]),
      ]);
      return response.text;
    } on Object catch (e) {
      _initialization = null;
      final detail = e.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
      final short = detail.length > 100 ? detail.substring(0, 100) : detail;
      throw AiRequestException('gemini ($short)');
    }
  }

  @override
  Future<CameraAdvice?> advise(String request, Map<String, Object?> capabilities) async {
    final imageBase64 = capabilities['imageBase64'];
    if (imageBase64 is! String || imageBase64.isEmpty || imageBase64.length > 1400000) {
      return null;
    }
    final Uint8List image;
    try {
      image = base64Decode(imageBase64);
    } on FormatException {
      return null;
    }
    final safeCapabilities = Map<String, Object?>.of(capabilities)
      ..remove('imageBase64')
      ..remove('provider');
    final prompt = jsonEncode({'request': request, 'capabilities': safeCapabilities});
    final text = await _generate(OpenAiCameraAdvisor.systemPrompt, prompt, image);
    final reply = AppleCameraAdvisor.firstJsonObject(text);
    return reply == null ? null : OpenAiCameraAdvisor.adviceFrom(reply, capabilities);
  }
}
