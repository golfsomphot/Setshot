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
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key, this.embedded = false});

  /// Shown as the "Me" tab (no app bar back button).
  final bool embedded;

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  // Mock preferences (UI preview until wired to persistent storage).
  String _defaultResolution = '1080p';
  String _defaultFps = '30 FPS';
  bool _autoSaveToPhotos = false;
  bool _cameraGrid = true;
  bool _lockWhiteBalance = false;
  bool _hapticFeedback = true;

  String _tr(BuildContext context, String th, String en) =>
      Localizations.localeOf(context).languageCode == 'th' ? th : en;

  Future<void> _pickOption({
    required String title,
    required List<(String value, String label)> options,
    required String current,
    required ValueChanged<String> onSelected,
  }) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.lg, AppSpace.sm),
              child: Text(title, style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final opt in options)
              ListTile(
                title: Text(opt.$2),
                trailing: opt.$1 == current ? const Icon(Icons.check, color: AppColors.primary) : null,
                onTap: () => Navigator.pop(context, opt.$1),
              ),
            const SizedBox(height: AppSpace.sm),
          ],
        ),
      ),
    );
    if (picked != null && mounted) onSelected(picked);
  }

  Future<void> _pickLanguage(AppLocalizations l, String? current) async {
    final ctl = ref.read(appPreferencesProvider.notifier);
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.lg, AppSpace.sm),
              child: Text(l.settingsLanguage, style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final opt in <(String, String)>[
              ('system', l.languageSystem),
              ('th', 'ไทย'),
              ('en', 'English'),
            ])
              ListTile(
                title: Text(opt.$2),
                trailing: (current ?? 'system') == opt.$1
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(context, opt.$1),
              ),
            const SizedBox(height: AppSpace.sm),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    ctl.setLocale(picked == 'system' ? null : Locale(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final prefs = ref.watch(appPreferencesProvider);
    final storage = ref.watch(sessionStorageBytesProvider);
    final version = ref.watch(appVersionProvider);
    final ctl = ref.read(appPreferencesProvider.notifier);
    final currentLang = prefs.locale?.languageCode;
    final langLabel = switch (currentLang) {
      'th' => 'ไทย',
      'en' => 'English',
      _ => l.languageSystem,
    };

    final list = ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.lg, AppSpace.xl),
      children: [
        _SectionHeader(title: l.appStorage, icon: Icons.folder_outlined),
        _GroupCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(l.appStorageUsed, style: theme.textTheme.titleMedium)),
                      IconButton(
                        key: const Key('refreshStorageButton'),
                        tooltip: l.refresh,
                        onPressed: () => ref.invalidate(sessionStorageBytesProvider),
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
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
          ],
        ),

        _SectionHeader(title: _tr(context, 'ทั่วไป', 'General'), icon: Icons.tune_outlined),
        _GroupCard(
          children: [
            ListTile(
              leading: const Icon(Icons.language_outlined),
              title: Text(l.settingsLanguage),
              trailing: _TrailingValue(langLabel),
              onTap: () => _pickLanguage(l, currentLang),
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.light_mode_outlined),
              title: Text(l.settingsKeepAwake),
              value: prefs.keepScreenAwake,
              onChanged: ctl.setKeepScreenAwake,
            ),
          ],
        ),

        _SectionHeader(
          title: _tr(context, 'การส่งออกและวิดีโอ', 'Export & Video'),
          icon: Icons.movie_creation_outlined,
          badge: _tr(context, 'ตัวอย่าง', 'Preview'),
        ),
        _GroupCard(
          children: [
            ListTile(
              leading: const Icon(Icons.high_quality_outlined),
              title: Text(_tr(context, 'ความละเอียดเริ่มต้น', 'Default resolution')),
              trailing: _TrailingValue(_defaultResolution),
              onTap: () => _pickOption(
                title: _tr(context, 'ความละเอียดเริ่มต้น', 'Default resolution'),
                current: _defaultResolution,
                options: const [('720p', '720p'), ('1080p', '1080p'), ('2K', '2K'), ('4K', '4K')],
                onSelected: (v) => setState(() => _defaultResolution = v),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.speed_outlined),
              title: Text(_tr(context, 'อัตราเฟรมเริ่มต้น', 'Default frame rate')),
              trailing: _TrailingValue(_defaultFps),
              onTap: () => _pickOption(
                title: _tr(context, 'อัตราเฟรมเริ่มต้น', 'Default frame rate'),
                current: _defaultFps,
                options: [
                  ('source', _tr(context, 'ตามต้นฉบับ', 'Match source')),
                  ('30 FPS', '30 FPS'),
                  ('60 FPS', '60 FPS'),
                ],
                onSelected: (v) => setState(() => _defaultFps = v),
              ),
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.save_alt_outlined),
              title: Text(_tr(context, 'บันทึกลงคลังรูปอัตโนมัติ', 'Auto-save to Photos')),
              subtitle: Text(_tr(context, 'บันทึกทันทีหลังส่งออกเสร็จ', 'Save automatically when export finishes'),
                  style: theme.textTheme.bodySmall),
              value: _autoSaveToPhotos,
              onChanged: (v) => setState(() => _autoSaveToPhotos = v),
            ),
          ],
        ),

        _SectionHeader(
          title: _tr(context, 'กล้อง', 'Camera'),
          icon: Icons.camera_alt_outlined,
          badge: _tr(context, 'ตัวอย่าง', 'Preview'),
        ),
        _GroupCard(
          children: [
            SwitchListTile(
              secondary: const Icon(Icons.grid_on_outlined),
              title: Text(_tr(context, 'เส้นตาราง 3×3', 'Grid lines (3×3)')),
              value: _cameraGrid,
              onChanged: (v) => setState(() => _cameraGrid = v),
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.wb_sunny_outlined),
              title: Text(_tr(context, 'ล็อคสมดุลแสงขาวอัตโนมัติ', 'Auto-lock white balance')),
              value: _lockWhiteBalance,
              onChanged: (v) => setState(() => _lockWhiteBalance = v),
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.vibration_outlined),
              title: Text(_tr(context, 'สั่นตอบสนองเมื่อกดถ่าย', 'Shutter haptic feedback')),
              value: _hapticFeedback,
              onChanged: (v) => setState(() => _hapticFeedback = v),
            ),
          ],
        ),

        if (Theme.of(context).platform == TargetPlatform.iOS) ...[
          _SectionHeader(title: l.aiSectionTitle, icon: Icons.auto_awesome_outlined),
          const _GroupCard(children: [_AiSummaryTile()]),
        ],

        _SectionHeader(title: l.settingsAbout, icon: Icons.info_outline),
        _GroupCard(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.lg, AppSpace.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.settingsPrivacy, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpace.xs),
                  Text(l.privacyBody, style: theme.textTheme.bodySmall),
                  const SizedBox(height: AppSpace.md),
                  Text(l.aboutBody, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              key: const Key('appVersionTile'),
              title: Text(l.appVersion),
              trailing: version.when(
                data: (value) => Text(value, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                loading: () => const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                error: (_, __) => TextButton(
                  onPressed: () => ref.invalidate(appVersionProvider),
                  child: Text(l.retry),
                ),
              ),
            ),
          ],
        ),
      ],
    );

    if (widget.embedded) {
      return SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.lg, AppSpace.lg, AppSpace.xs),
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon, this.badge});
  final String title;
  final IconData icon;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.xs, AppSpace.lg, AppSpace.xs, AppSpace.sm),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(color: AppColors.textPrimary),
            ),
          ),
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: Text(badge!, style: theme.textTheme.labelSmall),
            ),
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.divider.withOpacity(0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _TrailingValue extends StatelessWidget {
  const _TrailingValue(this.value);
  final String value;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 140),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 20),
        ],
      ),
    );
  }
}

/// Compact summary row on SettingsPage that opens the dedicated AI settings page.
class _AiSummaryTile extends ConsumerWidget {
  const _AiSummaryTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final isTh = Localizations.localeOf(context).languageCode == 'th';
    final settings = ref.watch(aiSettingsProvider);
    final providerLabel = settings.maybeWhen(
      data: (s) => s.usesApple ? l.aiProviderApple : l.aiProviderOwn,
      orElse: () => l.aiProviderApple,
    );
    final statusLabel = settings.maybeWhen(
      data: (s) => s.enabled ? (isTh ? 'เปิด' : 'On') : (isTh ? 'ปิด' : 'Off'),
      orElse: () => '–',
    );
    return ListTile(
      key: const Key('openAiSettingsTile'),
      leading: const Icon(Icons.auto_awesome_outlined),
      title: Text(l.aiSectionTitle),
      subtitle: Text(providerLabel, style: Theme.of(context).textTheme.bodySmall),
      trailing: _TrailingValue(statusLabel),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const _AiSettingsPage()),
      ),
    );
  }
}

/// Dedicated page for configuring Camera AI so the main Settings screen stays clean.
class _AiSettingsPage extends ConsumerWidget {
  const _AiSettingsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final settings = ref.watch(aiSettingsProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        appBar: AppBar(title: Text(l.aiSectionTitle)),
        body: SafeArea(
          top: false,
          child: settings.when(
            data: (value) => _AiForm(initial: value),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(child: Text(l.infoUnavailable)),
          ),
        ),
      ),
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
    final isTh = Localizations.localeOf(context).languageCode == 'th';
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.lg, AppSpace.xl),
      children: [
        Text(l.aiSectionBody, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
        _SectionHeader(
          title: isTh ? 'ผู้ให้บริการ AI' : 'AI Provider',
          icon: Icons.hub_outlined,
        ),
        _GroupCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpace.md),
              child: SegmentedButton<String>(
                key: const Key('aiProvider'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                      value: AiSettings.appleProvider, label: Text(l.aiProviderApple, textAlign: TextAlign.center)),
                  ButtonSegment(
                      value: AiSettings.ownProvider, label: Text(l.aiProviderOwn, textAlign: TextAlign.center)),
                ],
                selected: {_draft.provider},
                onSelectionChanged: (value) => setState(() => _draft = _draft.copyWith(provider: value.first)),
              ),
            ),
            if (!own) _appleSection(l, theme),
            if (own) ...[
              const Divider(height: 1),
              CheckboxListTile(
                key: const Key('aiConsent'),
                value: _draft.consented,
                title: Text(l.aiConsent, style: theme.textTheme.bodySmall),
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (v) => setState(() => _draft = _draft.copyWith(consented: v ?? false)),
              ),
            ],
            const Divider(height: 1),
            SwitchListTile(
              key: const Key('aiEnable'),
              title: Text(l.aiEnable),
              value: _draft.enabled,
              onChanged: own && !_draft.consented ? null : (v) => setState(() => _draft = _draft.copyWith(enabled: v)),
            ),
          ],
        ),
        if (own) ...[
          _SectionHeader(
            title: isTh ? 'การเชื่อมต่อ API' : 'API Configuration',
            icon: Icons.key_outlined,
          ),
          _GroupCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpace.lg),
                child: Column(
                  children: [
                    TextField(
                      controller: _baseUrl,
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: l.aiBaseUrl,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    TextField(
                      key: const Key('aiKeyField'),
                      controller: _key,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l.aiKey,
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          key: const Key('aiPasteKey'),
                          tooltip: l.aiPasteKey,
                          icon: const Icon(Icons.content_paste),
                          onPressed: _paste,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    TextField(
                      key: const Key('aiModelField'),
                      controller: _model,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: l.aiModel,
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          key: const Key('aiPickModel'),
                          tooltip: l.aiPickModel,
                          icon: const Icon(Icons.list),
                          onPressed: _busy ? null : _pickModel,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpace.xl),
        Row(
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
        if (_message != null) ...[
          const SizedBox(height: AppSpace.md),
          Container(
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(color: AppColors.divider),
            ),
            child: Text(_message!, key: const Key('aiMessage'), style: theme.textTheme.bodyMedium),
          ),
        ],
      ],
    );
  }
}
