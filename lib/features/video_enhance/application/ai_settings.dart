import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_enhancer_native/video_enhancer_native.dart';

/// How the camera's AI mode reaches an AI model. The key stays in the iOS Keychain on this phone.
class AiSettings {
  const AiSettings({
    this.enabled = false,
    this.provider = appleProvider,
    this.consented = false,
    this.baseUrl = defaultBaseUrl,
    this.model = '',
    this.apiKey = '',
  });

  static const defaultBaseUrl = 'https://api.openai.com/v1';
  static const appleProvider = 'apple';
  static const ownProvider = 'own';
  static const off = AiSettings();

  final bool enabled;

  /// `apple`: Apple Intelligence on this phone (no key, nothing leaves the phone). `own`: the user's own
  /// OpenAI-compatible service with their key.
  final String provider;
  bool get usesApple => provider == appleProvider;

  /// The user agreed that the text they type or say and the camera's abilities are sent to the provider.
  final bool consented;
  final String baseUrl;
  final String model;
  final String apiKey;

  bool get ready => enabled && (usesApple || ownReady);

  /// Own service: needs consent, a model, a key and an https address.
  bool get ownReady => consented && model.trim().isNotEmpty && apiKey.trim().isNotEmpty && _isHttps(baseUrl);

  static bool _isHttps(String url) => Uri.tryParse(url.trim())?.scheme == 'https';

  AiSettings copyWith({bool? enabled, String? provider, bool? consented, String? baseUrl, String? model, String? apiKey}) =>
      AiSettings(
        enabled: enabled ?? this.enabled,
        provider: provider ?? this.provider,
        consented: consented ?? this.consented,
        baseUrl: baseUrl ?? this.baseUrl,
        model: model ?? this.model,
        apiKey: apiKey ?? this.apiKey,
      );

  Map<String, Object?> toJson() => {
        'enabled': enabled,
        'provider': provider,
        'consented': consented,
        'baseUrl': baseUrl,
        'model': model,
        'apiKey': apiKey,
      };

  static AiSettings fromJson(Map<String, Object?> json) => AiSettings(
        enabled: json['enabled'] == true,
        provider: json['provider'] == ownProvider ? ownProvider : appleProvider,
        consented: json['consented'] == true,
        baseUrl: (json['baseUrl'] as String?) ?? defaultBaseUrl,
        model: (json['model'] as String?) ?? '',
        apiKey: (json['apiKey'] as String?) ?? '',
      );
}

abstract class AiSettingsStore {
  Future<AiSettings> load();
  Future<void> save(AiSettings settings);
}

/// One Keychain item holds the whole record, so the key never touches files or preferences.
class KeychainAiSettingsStore implements AiSettingsStore {
  KeychainAiSettingsStore([VideoEnhancerNative? native]) : _native = native ?? VideoEnhancerNative();
  final VideoEnhancerNative _native;
  static const _item = 'ai_settings';

  @override
  Future<AiSettings> load() async {
    try {
      final raw = await _native.secureRead(_item);
      if (raw == null) return AiSettings.off;
      final json = jsonDecode(raw);
      return json is Map<String, Object?> ? AiSettings.fromJson(json) : AiSettings.off;
    } on PlatformException {
      return AiSettings.off;
    } on MissingPluginException {
      return AiSettings.off;
    } on FormatException {
      return AiSettings.off;
    }
  }

  @override
  Future<void> save(AiSettings settings) async {
    try {
      await _native.secureWrite(_item, jsonEncode(settings.toJson()));
    } on PlatformException {
      // Not stored; the next launch starts with AI off.
    } on MissingPluginException {
      // Platform without a Keychain: AI stays off after a restart.
    }
  }
}

final aiSettingsStoreProvider = Provider<AiSettingsStore>((ref) => KeychainAiSettingsStore());

class AiSettingsController extends AsyncNotifier<AiSettings> {
  @override
  Future<AiSettings> build() => ref.read(aiSettingsStoreProvider).load();

  Future<void> replace(AiSettings settings) async {
    state = AsyncData(settings);
    await ref.read(aiSettingsStoreProvider).save(settings);
  }
}

final aiSettingsProvider = AsyncNotifierProvider<AiSettingsController, AiSettings>(AiSettingsController.new);
