import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/format.dart';
import '../../application/ai_settings.dart';
import '../../application/apple_camera_advisor.dart';
import '../../application/openai_camera_advisor.dart';
import '../../application/providers.dart';

/// Local app information and settings for the Me tab.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key, this.embedded = false});

  /// Shown as the "Me" tab (no app bar back button).
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final prefs = ref.watch(appPreferencesProvider);
    final storage = ref.watch(sessionStorageBytesProvider);
    final version = ref.watch(appVersionProvider);
    final ctl = ref.read(appPreferencesProvider.notifier);
    final current = prefs.locale?.languageCode;

    Widget languageTile(String? code, String label) => RadioListTile<String?>(
          value: code,
          groupValue: current,
          title: Text(label),
          onChanged: (v) => ctl.setLocale(v == null ? null : Locale(v)),
        );

    final list = ListView(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      children: [
        _Header(l.appStorage),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          child: Card(
            color: AppColors.surface,
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.folder_outlined),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(child: Text(l.appStorageUsed, style: theme.textTheme.titleMedium)),
                      IconButton(
                        key: const Key('refreshStorageButton'),
                        tooltip: l.refresh,
                        onPressed: () => ref.invalidate(sessionStorageBytesProvider),
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),
                  storage.when(
                    data: (bytes) => Text(
                      formatBytes(l, bytes),
                      key: const Key('appStorageValue'),
                      style: theme.textTheme.headlineMedium,
                    ),
                    loading: () => const SizedBox(height: 28, width: 28, child: CircularProgressIndicator()),
                    error: (_, __) => Text(l.infoUnavailable, style: theme.textTheme.bodyMedium),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(l.appStorageHint, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
        const Divider(),
        _Header(l.settingsLanguage),
        languageTile(null, l.languageSystem),
        languageTile('th', 'ไทย'),
        languageTile('en', 'English'),
        const Divider(),
        SwitchListTile(
          title: Text(l.settingsKeepAwake),
          value: prefs.keepScreenAwake,
          onChanged: ctl.setKeepScreenAwake,
        ),
        if (Theme.of(context).platform == TargetPlatform.iOS) ...[
          const Divider(),
          const _AiSection(),
        ],
        const Divider(),
        _Header(l.settingsPrivacy),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.sm),
          child: Text(l.privacyBody, style: theme.textTheme.bodyMedium),
        ),
        const Divider(),
        _Header(l.settingsAbout),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.sm),
          child: Text(l.aboutBody, style: theme.textTheme.bodyMedium),
        ),
        ListTile(
          key: const Key('appVersionTile'),
          title: Text(l.appVersion),
          trailing: version.when(
            data: (value) => Text(value),
            loading: () => const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            error: (_, __) => TextButton(
              onPressed: () => ref.invalidate(appVersionProvider),
              child: Text(l.retry),
            ),
          ),
        ),
      ],
    );
    if (embedded) {
      return SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.lg, AppSpace.lg, 0),
              child: Text(l.navMe, style: theme.textTheme.headlineMedium),
            ),
            Expanded(child: list),
          ],
        ),
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        appBar: AppBar(title: Text(l.settings)),
        body: SafeArea(top: false, child: list),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.lg, AppSpace.lg, AppSpace.xs),
        child: Text(text,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).colorScheme.secondary)),
      );
}

/// Connects the camera's AI mode to the user's own AI service (OpenAI-compatible). Off by default;
/// needs consent, a model name and a key. The key is kept in the iOS Keychain.
class _AiSection extends ConsumerWidget {
  const _AiSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(aiSettingsProvider);
    return settings.when(
      data: (value) => _AiForm(initial: value),
      loading: () => const Padding(padding: EdgeInsets.all(AppSpace.lg), child: LinearProgressIndicator()),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

class _AiForm extends ConsumerStatefulWidget {
  const _AiForm({required this.initial});
  final AiSettings initial;

  @override
  ConsumerState<_AiForm> createState() => _AiFormState();
}

class _AiFormState extends ConsumerState<_AiForm> {
  late AiSettings _draft = widget.initial;
  late final _baseUrl = TextEditingController(text: widget.initial.baseUrl);
  late final _model = TextEditingController(text: widget.initial.model);
  late final _key = TextEditingController(text: widget.initial.apiKey);
  late final Future<AppleModelStatus> _apple = readAppleModelStatus();
  String? _message;
  bool _busy = false;

  @override
  void dispose() {
    _baseUrl.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  AiSettings _current() =>
      _draft.copyWith(baseUrl: _baseUrl.text.trim(), model: _model.text.trim(), apiKey: _key.text.trim());

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    await ref.read(aiSettingsProvider.notifier).replace(_current());
    if (mounted) setState(() => _message = l.aiSaved);
  }

  String _reasonText(AppLocalizations l, String reason) {
    switch (reason) {
      case 'url':
        return l.aiErrUrl;
      case 'key':
        return l.aiErrKey;
      case 'network':
        return l.aiErrNetwork;
      case 'timeout':
        return l.aiErrTimeout;
      case 'format':
        return l.aiErrFormat;
      default:
        return l.aiErrOther;
    }
  }

  String _appleReasonText(AppLocalizations l, String reason) {
    if (reason.contains('deviceNotEligible')) return l.aiAppleNotEligible;
    if (reason.contains('appleIntelligenceNotEnabled')) return l.aiAppleNotEnabled;
    if (reason.contains('modelNotReady')) return l.aiAppleNotReady;
    if (reason == 'osTooOld') return l.aiAppleOsOld;
    return l.aiAppleOther;
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty && mounted) setState(() => _key.text = text);
  }

  /// Lists the models the key can use, so one can be picked instead of typed.
  Future<void> _pickModel() async {
    final l = AppLocalizations.of(context);
    final settings = _current();
    if (settings.apiKey.isEmpty) {
      setState(() => _message = l.aiErrIncomplete);
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final ids = await OpenAiCameraAdvisor.listModels(settings);
      if (!mounted) return;
      setState(() => _busy = false);
      final picked = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpace.lg),
                  child: Text(l.aiPickModel, style: Theme.of(context).textTheme.titleMedium),
                ),
                for (final id in ids) ListTile(title: Text(id), onTap: () => Navigator.pop(context, id)),
              ],
            ),
          ),
        ),
      );
      if (picked != null && mounted) setState(() => _model.text = picked);
    } on AiRequestException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = _reasonText(l, e.reason);
        });
      }
    }
  }

  Future<void> _test() async {
    final l = AppLocalizations.of(context);
    final settings = _current();
    if (!settings.usesApple && (settings.model.isEmpty || settings.apiKey.isEmpty)) {
      setState(() => _message = l.aiErrIncomplete);
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    const caps = {
      'scenes': ['automatic', 'nightSky'],
      'kind': 'photo',
    };
    String message;
    try {
      if (settings.usesApple) {
        final status = await _apple;
        if (!status.available) {
          message = _appleReasonText(l, status.reason);
        } else {
          await AppleCameraAdvisor(settings.copyWith(enabled: true)).advise('stars', caps);
          message = l.aiTestOk;
        }
      } else {
        // The draft is tested as if switched on, so the test works before the user saves.
        await OpenAiCameraAdvisor(settings.copyWith(enabled: true, consented: true)).ask('stars', caps);
        message = l.aiTestOk;
      }
    } on AiRequestException catch (e) {
      message = _reasonText(l, e.reason);
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  Widget _appleSection(AppLocalizations l, ThemeData theme) {
    return FutureBuilder<AppleModelStatus>(
      future: _apple,
      builder: (context, snapshot) {
        final status = snapshot.data;
        final text = status == null
            ? l.aiAppleChecking
            : (status.available ? l.aiAppleReady : _appleReasonText(l, status.reason));
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, key: const Key('aiAppleStatus'), style: theme.textTheme.bodyMedium),
              const SizedBox(height: AppSpace.sm),
              Text(l.aiAppleLanguages, style: theme.textTheme.bodySmall),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final own = !_draft.usesApple;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(l.aiSectionTitle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          child: Text(l.aiSectionBody, style: theme.textTheme.bodyMedium),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: SegmentedButton<String>(
            key: const Key('aiProvider'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: AiSettings.appleProvider, label: Text(l.aiProviderApple, textAlign: TextAlign.center)),
              ButtonSegment(value: AiSettings.ownProvider, label: Text(l.aiProviderOwn, textAlign: TextAlign.center)),
            ],
            selected: {_draft.provider},
            onSelectionChanged: (value) => setState(() => _draft = _draft.copyWith(provider: value.first)),
          ),
        ),
        if (!own) _appleSection(l, theme),
        if (own)
          CheckboxListTile(
            key: const Key('aiConsent'),
            value: _draft.consented,
            title: Text(l.aiConsent, style: theme.textTheme.bodySmall),
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(consented: v ?? false)),
          ),
        SwitchListTile(
          key: const Key('aiEnable'),
          title: Text(l.aiEnable),
          value: _draft.enabled,
          onChanged: own && !_draft.consented ? null : (v) => setState(() => _draft = _draft.copyWith(enabled: v)),
        ),
        if (own) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.xs),
            child: TextField(
              controller: _baseUrl,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(labelText: l.aiBaseUrl),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.xs),
            child: TextField(
              key: const Key('aiKeyField'),
              controller: _key,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l.aiKey,
                suffixIcon: IconButton(
                  key: const Key('aiPasteKey'),
                  tooltip: l.aiPasteKey,
                  icon: const Icon(Icons.content_paste),
                  onPressed: _paste,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.xs),
            child: TextField(
              key: const Key('aiModelField'),
              controller: _model,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l.aiModel,
                suffixIcon: IconButton(
                  key: const Key('aiPickModel'),
                  tooltip: l.aiPickModel,
                  icon: const Icon(Icons.list),
                  onPressed: _busy ? null : _pickModel,
                ),
              ),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Row(
            children: [
              Expanded(
                child: FilledButton(key: const Key('aiSave'), onPressed: _busy ? null : _save, child: Text(l.aiSave)),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: OutlinedButton(key: const Key('aiTest'), onPressed: _busy ? null : _test, child: Text(l.aiTest)),
              ),
            ],
          ),
        ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.lg, 0, AppSpace.lg, AppSpace.md),
            child: Text(_message!, key: const Key('aiMessage'), style: theme.textTheme.bodyMedium),
          ),
      ],
    );
  }
}
