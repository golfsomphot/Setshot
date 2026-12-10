import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cliplift/core/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/format.dart';
import '../../application/ai_settings.dart';
import '../../application/apple_camera_advisor.dart';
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
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: AppColors.divider.withValues(alpha: 0.5)),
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
    final statusLabel = isTh ? 'เลือกในกล้อง' : 'In camera';
    return ListTile(
      key: const Key('openAiSettingsTile'),
      leading: const Icon(Icons.auto_awesome_outlined),
      title: Text(l.aiSectionTitle),
      subtitle: Text('${l.aiProviderAppleShort} / ${l.aiProviderGemini}', style: Theme.of(context).textTheme.bodySmall),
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
            data: (_) => const _AiInfo(),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(child: Text(l.infoUnavailable)),
          ),
        ),
      ),
    );
  }
}

class _AiInfo extends StatelessWidget {
  const _AiInfo();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isTh = Localizations.localeOf(context).languageCode == 'th';
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.lg, AppSpace.xl),
      children: [
        Text(l.aiSectionBody, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
        _SectionHeader(
          title: l.aiProviderAppleShort,
          icon: Icons.phone_iphone_outlined,
        ),
        _GroupCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.aiProviderApple, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpace.sm),
                  FutureBuilder<AppleModelStatus>(
                    future: readAppleModelStatus(),
                    builder: (context, snapshot) {
                      final status = snapshot.data;
                      return Text(
                        status == null
                            ? l.aiAppleChecking
                            : status.available
                                ? l.aiAppleReady
                                : l.aiAppleOther,
                        key: const Key('aiAppleStatus'),
                        style: theme.textTheme.bodySmall,
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        _SectionHeader(
          title: l.aiProviderGemini,
          icon: Icons.auto_awesome_outlined,
        ),
        _GroupCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.aiProviderGemini, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    isTh
                        ? 'ทำงานผ่าน Firebase AI Logic โดยส่งภาพตัวอย่าง 1 เฟรมและคำขอ (ถ้ามี) ไปยัง Google เมื่อกดปุ่มส่งในหน้ากล้อง ไม่ต้องกรอก API key'
                        : 'Powered by Firebase AI Logic. Sends one preview frame and your optional prompt to Google only when you tap Send in the camera. No API key required.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
