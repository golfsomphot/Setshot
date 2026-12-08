import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_enhancer_native/video_enhancer_native.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/format.dart';
import '../../application/providers.dart';
import '../../application/session_controller.dart';
import 'settings_page.dart';

/// Home for starting an edit or opening the scene camera.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _tab = 0;

  Future<void> _openSceneCamera() async {
    final l = AppLocalizations.of(context);
    if (Theme.of(context).platform != TargetPlatform.iOS) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.sceneCameraIphoneOnly)));
      return;
    }
    try {
      await VideoEnhancerNative().openSceneCamera({
        'title': l.sceneCamera,
        'close': l.close,
        'shutter': l.sceneShutter,
        'format': l.sceneFormat,
        'standard': l.sceneStandard,
        'raw': l.sceneRaw,
        'proRaw': l.sceneProRaw,
        'automatic': l.sceneAutomatic,
        'concert': l.sceneConcert,
        'nightSky': l.sceneNightSky,
        'wide': l.sceneWide,
        'ultraWide': l.sceneUltraWide,
        'telephoto': l.sceneTelephoto,
        'tripod': l.sceneTripod,
        'saved': l.sceneSaved,
        'permissionDenied': l.scenePermissionDenied,
        'saveFailed': l.sceneSaveFailed,
        'cameraFailed': l.sceneCameraFailed,
        'modeUnavailable': l.sceneModeUnavailable,
        'wbLocked': l.sceneWhiteBalanceLocked,
        'wbAuto': l.sceneWhiteBalanceAuto,
        'ok': l.ok,
      });
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.sceneCameraFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider);
    final controller = ref.read(sessionControllerProvider.notifier);

    ref.listen(sessionControllerProvider.select((s) => s.error), (prev, error) {
      if (error == null) return;
      final message = errorMessage(l, error);
      controller.clearError();
      if (message.isEmpty) return;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(message),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context), child: Text(l.ok))
          ],
        ),
      );
    });

    final busy = session.isBusyImporting;
    final pages = [
      _EditTab(
          onImport: busy ? null : controller.pickAndImport,
          onCamera: busy ? null : _openSceneCamera),
      const _LibraryTab(),
      const SettingsPage(embedded: true),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            IndexedStack(index: _tab, children: pages),
            if (busy)
              _ImportOverlay(
                message: session.phase == SessionPhase.analyzing
                    ? l.analyzingVideo
                    : l.preparingVideo,
                onCancel: controller.cancelImport,
              ),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.divider))),
          child: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: busy
                ? null
                : (i) {
                    if (i == 2) ref.invalidate(sessionStorageBytesProvider);
                    setState(() => _tab = i);
                  },
            destinations: [
              NavigationDestination(
                  icon: const Icon(Icons.content_cut_outlined),
                  selectedIcon: const Icon(Icons.content_cut),
                  label: l.navEdit),
              NavigationDestination(
                  icon: const Icon(Icons.folder_outlined),
                  selectedIcon: const Icon(Icons.folder),
                  label: l.navLibrary),
              NavigationDestination(
                  icon: const Icon(Icons.person_outline),
                  selectedIcon: const Icon(Icons.person),
                  label: l.navMe),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditTab extends StatelessWidget {
  const _EditTab({required this.onImport, required this.onCamera});
  final VoidCallback? onImport;
  final VoidCallback? onCamera;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cameraFirst = Theme.of(context).platform == TargetPlatform.iOS;
    final tools = <(_Tool, bool, VoidCallback?)>[
      (_Tool(Icons.auto_fix_high, l.toolAutoEnhance), true, onImport),
      (_Tool(Icons.content_cut, l.toolTrim), false, null),
      (_Tool(Icons.speed, l.toolSpeed), false, null),
      (_Tool(Icons.filter_vintage_outlined, l.toolFilters), false, null),
      (_Tool(Icons.crop, l.toolCrop), false, null),
      (_Tool(Icons.text_fields, l.toolText), false, null),
      (_Tool(Icons.closed_caption_outlined, l.toolCaptions), false, null),
      (_Tool(Icons.person_remove_outlined, l.toolRemoveBg), false, null),
      (_Tool(Icons.music_note_outlined, l.toolAudio), false, null),
    ];
    final cameraCard = _ActionCard(
      key: const Key('sceneCameraButton'),
      icon: Icons.camera_alt_outlined,
      label: l.sceneCamera,
      onTap: onCamera,
      primary: cameraFirst,
    );
    final videoCard = _ActionCard(
      key: const Key('selectVideoButton'),
      icon: Icons.add,
      label: l.newVideo,
      onTap: onImport,
      primary: !cameraFirst,
    );
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpace.lg, AppSpace.lg, AppSpace.lg, AppSpace.xl),
        children: [
          _Header(l: l, cameraFirst: cameraFirst),
          const SizedBox(height: AppSpace.xl),
          cameraFirst ? cameraCard : videoCard,
          const SizedBox(height: AppSpace.md),
          cameraFirst ? videoCard : cameraCard,
          const SizedBox(height: AppSpace.xl),
          Text(l.toolSectionTitle,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              for (final t in tools)
                _ToolChip(tool: t.$1, enabled: t.$2, onTap: t.$3),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tool {
  const _Tool(this.icon, this.label);
  final IconData icon;
  final String label;
}

class _Header extends StatelessWidget {
  const _Header({required this.l, required this.cameraFirst});
  final AppLocalizations l;
  final bool cameraFirst;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.play_arrow_rounded,
                color: AppColors.primary, size: 28),
            const SizedBox(width: AppSpace.sm),
            Text(l.appTitle, style: theme.textTheme.titleLarge),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        Text(cameraFirst ? l.cameraHeroTitle : l.heroTitle,
            style: theme.textTheme.headlineMedium?.copyWith(fontSize: 28)),
        const SizedBox(height: AppSpace.sm),
        Text(cameraFirst ? l.cameraHeroBody : l.heroBody,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary)),
      ],
    );
  }
}

/// Full-width action: one tap target per task, the main one in the accent colour.
class _ActionCard extends StatelessWidget {
  const _ActionCard(
      {super.key,
      required this.icon,
      required this.label,
      required this.onTap,
      this.primary = false});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final foreground = primary ? AppColors.onPrimary : AppColors.textPrimary;
    final badge = primary ? AppColors.onPrimary : AppColors.surface;
    const badgeIcon = AppColors.primary;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: primary ? AppColors.primary : AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  vertical: AppSpace.md, horizontal: AppSpace.lg),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: badge, shape: BoxShape.circle),
                    child: Icon(icon, color: badgeIcon, size: 28),
                  ),
                  const SizedBox(width: AppSpace.lg),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: foreground,
                          fontSize: 18,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: foreground),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolChip extends StatelessWidget {
  const _ToolChip(
      {required this.tool, required this.enabled, required this.onTap});
  final _Tool tool;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final color = enabled ? AppColors.primary : AppColors.disabled;
    final labelColor = enabled ? AppColors.textPrimary : AppColors.disabled;
    return Semantics(
      button: true,
      enabled: enabled,
      label: enabled ? tool.label : '${tool.label} (${l.comingSoon})',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: StadiumBorder(
            side: BorderSide(color: enabled ? AppColors.primary : AppColors.divider)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled
              ? onTap
              : () => ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l.comingSoonMessage))),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(tool.icon, size: 20, color: color),
                  const SizedBox(width: AppSpace.sm),
                  Flexible(
                    child: Text(tool.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, color: labelColor)),
                  ),
                  if (!enabled) ...[
                    const SizedBox(width: AppSpace.sm),
                    Text(l.comingSoon,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryTab extends StatelessWidget {
  const _LibraryTab();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpace.lg, AppSpace.lg, AppSpace.lg, 0),
            child: Text(l.navLibrary, style: theme.textTheme.headlineMedium),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.video_library_outlined,
                        size: 56, color: AppColors.disabled),
                    const SizedBox(height: AppSpace.lg),
                    Text(l.libraryEmptyTitle,
                        style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpace.sm),
                    Text(l.libraryEmptyBody,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImportOverlay extends StatelessWidget {
  const _ImportOverlay({required this.message, required this.onCancel});
  final String message;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Positioned.fill(
      child: ColoredBox(
        color: AppColors.bg.withOpacity(0.9),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: AppSpace.lg),
              Text(message, key: const Key('importProgressMessage')),
              const SizedBox(height: AppSpace.lg),
              OutlinedButton(onPressed: onCancel, child: Text(l.cancel)),
            ],
          ),
        ),
      ),
    );
  }
}
