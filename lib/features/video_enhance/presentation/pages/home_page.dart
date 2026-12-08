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

    // The Create tab starts with a dark header; Library and Me are white.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _tab == 0 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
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
              border: Border(top: BorderSide(color: LightColors.divider))),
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
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _Hero(l: l, cameraFirst: cameraFirst)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              AppSpace.lg, AppSpace.xl, AppSpace.lg, 0),
          sliver: SliverToBoxAdapter(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 3,
                    child: _BigCard(
                      key: Key(cameraFirst ? 'sceneCameraButton' : 'selectVideoButton'),
                      icon: cameraFirst ? Icons.camera_alt_outlined : Icons.add,
                      label: cameraFirst ? l.sceneCamera : l.newVideo,
                      onTap: cameraFirst ? onCamera : onImport,
                      primary: true,
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    flex: 2,
                    child: _BigCard(
                      key: Key(cameraFirst ? 'selectVideoButton' : 'sceneCameraButton'),
                      icon: cameraFirst ? Icons.add : Icons.camera_alt_outlined,
                      label: cameraFirst ? l.newVideo : l.sceneCamera,
                      onTap: cameraFirst ? onImport : onCamera,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              AppSpace.lg, AppSpace.xl, AppSpace.lg, 0),
          sliver: SliverToBoxAdapter(
            child: Text(l.toolSectionTitle,
                style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              AppSpace.sm, AppSpace.sm, AppSpace.sm, AppSpace.xl),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 160,
              mainAxisExtent: 96,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, i) => _ToolTile(
                  tool: tools[i].$1, enabled: tools[i].$2, onTap: tools[i].$3),
              childCount: tools.length,
            ),
          ),
        ),
      ],
    );
  }
}

class _Tool {
  const _Tool(this.icon, this.label);
  final IconData icon;
  final String label;
}

/// A quiet header keeps the two actions immediately below it in focus.
class _Hero extends StatelessWidget {
  const _Hero({required this.l, required this.cameraFirst});
  final AppLocalizations l;
  final bool cameraFirst;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final compact = MediaQuery.sizeOf(context).height < 720;
    return Container(
      padding: EdgeInsets.fromLTRB(AppSpace.lg + 4, top + AppSpace.lg,
          AppSpace.lg, compact ? AppSpace.xl : 40),
      decoration: const BoxDecoration(
        color: Color(0xFF141414),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 28),
              const SizedBox(width: AppSpace.sm),
              Text(l.appTitle,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
              const Spacer(),
            ],
          ),
          SizedBox(height: compact ? AppSpace.lg : 36),
          Text(cameraFirst ? l.cameraHeroTitle : l.heroTitle,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 20 : 26,
                  fontWeight: FontWeight.w700,
                  height: 1.2)),
          const SizedBox(height: AppSpace.sm),
          Text(cameraFirst ? l.cameraHeroBody : l.heroBody,
              style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 14)),
        ],
      ),
    );
  }
}

class _BigCard extends StatelessWidget {
  const _BigCard(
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
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: primary ? const Color(0xFF141414) : LightColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                vertical: AppSpace.lg, horizontal: AppSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon,
                    color: primary ? Colors.white : Colors.black, size: 30),
                const SizedBox(height: AppSpace.xl),
                Text(
                  label,
                  textAlign: TextAlign.start,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: primary ? Colors.white : Colors.black,
                        fontSize: 17,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile(
      {required this.tool, required this.enabled, required this.onTap});
  final _Tool tool;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final color = enabled ? LightColors.textPrimary : LightColors.disabled;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.button),
      onTap: enabled
          ? onTap
          : () => ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l.comingSoonMessage))),
      child: Semantics(
        button: true,
        enabled: enabled,
        label: enabled ? tool.label : '${tool.label} (${l.comingSoon})',
        excludeSemantics: true,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(tool.icon, size: 30, color: color),
                if (!enabled)
                  Positioned(
                    right: -26,
                    top: -8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: LightColors.surfaceRaised,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(l.comingSoon,
                          style: const TextStyle(
                              fontSize: 9, color: LightColors.textSecondary)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              tool.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, color: color),
            ),
          ],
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
                        size: 56, color: LightColors.disabled),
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
        color: const Color(0xE6FFFFFF),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Colors.black),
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
