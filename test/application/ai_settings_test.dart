import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cliplift/features/video_enhance/application/ai_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('settings survive a JSON round trip and need every field to be ready', () {
    const full = AiSettings(enabled: true, provider: AiSettings.ownProvider, consented: true, model: 'm', apiKey: 'k');
    expect(AiSettings.fromJson(full.toJson()).ready, isTrue);
    expect(AiSettings.off.ready, isFalse);
    expect(full.copyWith(consented: false).ready, isFalse);
    expect(full.copyWith(baseUrl: 'http://insecure').ready, isFalse);
  });

  test('the Keychain store keeps one JSON item and falls back to off', () async {
    final items = <String, String>{};
    const channel = MethodChannel('video_enhancer_native/methods');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      final key = (call.arguments as Map)['key'] as String;
      switch (call.method) {
        case 'secureRead':
          return items[key];
        case 'secureWrite':
          items[key] = (call.arguments as Map)['value'] as String;
          return true;
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

    final store = KeychainAiSettingsStore();
    expect((await store.load()).ready, isFalse);
    await store.save(const AiSettings(enabled: true, provider: AiSettings.ownProvider, consented: true, model: 'm', apiKey: 'k'));
    expect(items.keys, ['ai_settings']);
    expect((await store.load()).apiKey, 'k');

    items['ai_settings'] = '{broken';
    expect((await store.load()).ready, isFalse);
  });

  test('a platform without a Keychain just keeps AI off', () async {
    expect((await KeychainAiSettingsStore().load()).ready, isFalse);
    await KeychainAiSettingsStore().save(AiSettings.off); // must not throw
  });
}
