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

/// Home. On iPhone it is a pager that opens on the live camera (centre) with
/// Library on the left and Create on the right; other platforms keep the tabs.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  static const _cameraPage = 1;

  int _tab = 0;
  int _page = _cameraPage;
  bool _cameraActive = true;
  final _pageController = PageController(initialPage: _cameraPage);
  final _camera = SceneCameraController();

  @override
  void initState() {
    super.initState();
    _camera.onAdvise = _advise;
    _camera.onEnhance = _enhanceShot;
  }

  @override
  void dispose() {
    _pageController.dispose();
    _camera.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) => setState(() => _page = page);

  /// Starts or stops the camera only when a swipe or animation has settled, so it neither
  /// freezes mid-swipe nor spins up while passing through on the way to another page.
  void _syncCamera() {
    final settled = (_pageController.page ?? _page.toDouble()).round();
    final wanted = settled == _cameraPage;
    if (wanted == _cameraActive) return;
    _cameraActive = wanted;
    _camera.setActive(wanted);
  }

  void _goToPage(int page) {
    _pageController.animateToPage(page,
        duration: AppMotion.of(context, AppMotion.normal), curve: Curves.easeOut);
  }

  Future<void> _openSettings() async {
    ref.invalidate(sessionStorageBytesProvider);
    _cameraActive = false;
    await _camera.setActive(false);
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
    if (!mounted) return;
    _syncCamera();
  }

  /// A clip was just recorded and the user chose to enhance it: open it in the editor.
  void _enhanceShot(String kind, String path) {
    if (kind != 'video' || path.isEmpty) return;
    ref.read(sessionControllerProvider.notifier).importFile(path);
  }

  Future<Map<String, Object?>?> _advise(String text, Map<String, Object?> capabilities) async {
    final advice = await ref.read(cameraAdvisorProvider).advise(text, capabilities);
    return advice?.settings;
  }

  void _showCameraIphoneOnly() {
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.sceneCameraIphoneOnly)));
  }

  /// Language for on-device speech recognition, from the app language.
  String _speechLocale() {
    final locale = Localizations.localeOf(context);
    return locale.languageCode == 'th' ? 'th-TH' : (locale.languageCode == 'en' ? 'en-US' : locale.toLanguageTag());
  }

  Map<String, String> _cameraLabels(AppLocalizations l) => {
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
        'openSettings': l.sceneOpenSettings,
        'video': l.sceneVideo,
        'photo': l.scenePhoto,
        'record': l.sceneRecord,
        'stopRecording': l.sceneStopRecording,
        'flip': l.sceneFlip,
        'micDenied': l.sceneMicDenied,
        'moon': l.sceneMoon,
        'sunset': l.sceneSunset,
        'fireworks': l.sceneFireworks,
        'sports': l.sceneSports,
        'custom': l.sceneCustom,
        'flash': l.sceneFlash,
        'highRes': l.sceneHighRes,
        'scene': l.sceneMenuTitle,
        'aiMode': 'AI',
        'lang': Localizations.localeOf(context).languageCode,
        'enhanceShot': l.cameraEnhanceShot,
        'suggestTap': l.cameraSuggestTap,
        'starTrails': l.sceneStarTrails,
        'sceneSources': l.sceneSources,
        'sourcesAppChoices': l.sourcesAppChoices,
        'stackCancelled': l.stackCancelled,
        'aiModeA11y': l.cameraAsk,
        'aiHint': l.cameraAskHint,
        'aiNoMatch': l.cameraAskNoMatch,
        'aiDone': l.cameraAskDone,
        'mic': l.cameraMic,
        'send': l.cameraSend,
        'listening': l.cameraListening,
        'voiceUnsupported': l.cameraVoiceUnsupported,
        'voiceVideo': l.cameraVoiceVideo,
        'voiceDenied': l.cameraVoiceDenied,
        'voiceFailed': l.cameraVoiceFailed,
        'commandDone': l.cameraCommandDone,
        'commandNotNow': l.cameraCommandNotNow,
        'speechLocale': _speechLocale(),
        'ok': l.ok,
      };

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
    final overlay = busy
        ? _ImportOverlay(
            message: session.phase == SessionPhase.analyzing
                ? l.analyzingVideo
                : l.preparingVideo,
            onCancel: controller.cancelImport,
          )
        : null;

    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return _buildPager(l, busy: busy, overlay: overlay, onImport: controller.pickAndImport);
    }

    final pages = [
      _EditTab(
          onImport: busy ? null : controller.pickAndImport,
          onCamera: busy ? null : _showCameraIphoneOnly),
      _LibraryTab(onImport: busy ? null : controller.pickAndImport),
      const SettingsPage(embedded: true),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            IndexedStack(index: _tab, children: pages),
            if (overlay != null) overlay,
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

  Widget _buildPager(AppLocalizations l,
      {required bool busy, required Widget? overlay, required VoidCallback onImport}) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: Stack(
          children: [
            Column(
              children: [
                _PageSwitcher(
                  page: _page,
                  labels: [l.navLibrary, l.navCamera, l.navEdit],
                  settingsLabel: l.settings,
                  onSelect: busy ? null : _goToPage,
                  onSettings: busy ? null : _openSettings,
                ),
                Expanded(
                  child: NotificationListener<ScrollEndNotification>(
                    onNotification: (n) {
                      if (n.depth == 0) _syncCamera();
                      return false;
                    },
                    child: PageView(
                      controller: _pageController,
                      onPageChanged: _onPageChanged,
                      physics: busy ? const NeverScrollableScrollPhysics() : null,
                      children: [
                        _LibraryTab(
                          inPager: true,
                          onImport: busy ? null : onImport,
                          onCamera: busy ? null : () => _goToPage(_cameraPage),
                        ),
                        _CameraPage(controller: _camera, labels: _cameraLabels(l)),
                        _EditTab(inPager: true, onImport: busy ? null : onImport, onCamera: null),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (overlay != null) overlay,
          ],
        ),
      ),
    );
  }
}

/// The camera page. Kept alive so swiping away only pauses the session.
class _CameraPage extends ConsumerStatefulWidget {
  const _CameraPage({required this.controller, required this.labels});
  final SceneCameraController controller;
  final Map<String, String> labels;

  @override
  ConsumerState<_CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends ConsumerState<_CameraPage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!ref.watch(useNativeCameraProvider)) {
      return const ColoredBox(key: Key('sceneCameraPage'), color: Colors.black);
    }
    return ColoredBox(
      key: const Key('sceneCameraPage'),
      color: Colors.black,
      child: SceneCameraView(controller: widget.controller, labels: widget.labels),
    );
  }
}

/// Library · Camera · Create labels above the pager, plus the settings button.
class _PageSwitcher extends StatelessWidget {
  const _PageSwitcher(
      {required this.page,
      required this.labels,
      required this.settingsLabel,
      required this.onSelect,
      required this.onSettings});
  final int page;
  final List<String> labels;
  final String settingsLabel;
  final ValueChanged<int>? onSelect;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.bg,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
            child: Row(
              children: [
                const SizedBox(width: 48),
                Expanded(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.divider.withOpacity(0.4)),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < labels.length; i++)
                              Semantics(
                                button: true,
                                selected: i == page,
                                label: labels[i],
                                excludeSemantics: true,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: onSelect == null ? null : () => onSelect!(i),
                                  child: Container(
                                    constraints: const BoxConstraints(minHeight: 34, minWidth: 48),
                                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
                                    decoration: i == page
                                        ? BoxDecoration(
                                            color: AppColors.surfaceRaised,
                                            borderRadius: BorderRadius.circular(20),
                                          )
                                        : null,
                                    child: Center(
                                      child: Text(labels[i],
                                          style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: i == page ? FontWeight.w700 : FontWeight.w500,
                                              color: i == page ? AppColors.primary : AppColors.textSecondary)),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('settingsButton'),
                  tooltip: settingsLabel,
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: onSettings,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditTab extends StatelessWidget {
  const _EditTab({required this.onImport, required this.onCamera, this.inPager = false});
  final VoidCallback? onImport;
  final VoidCallback? onCamera;
  final bool inPager;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final onCamera = this.onCamera;
    final videoCard = _ActionCard(
      key: const Key('selectVideoButton'),
      icon: Icons.add,
      label: l.newVideo,
      onTap: onImport,
      primary: true,
    );
    return SafeArea(
      top: !inPager,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpace.lg, AppSpace.lg, AppSpace.lg, AppSpace.xl),
        children: [
          _Header(l: l),
          const SizedBox(height: AppSpace.xl),
          videoCard,
          if (onCamera != null) ...[
            const SizedBox(height: AppSpace.md),
            _ActionCard(
              key: const Key('sceneCameraButton'),
              icon: Icons.camera_alt_outlined,
              label: l.sceneCamera,
              onTap: onCamera,
            ),
          ],
          const SizedBox(height: AppSpace.xl),
          Container(
            padding: const EdgeInsets.all(AppSpace.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lock_outline, color: AppColors.primary, size: 22),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.offlineTitle, style: theme.textTheme.titleMedium),
                      const SizedBox(height: AppSpace.xs),
                      Text(
                        l.offlineBody,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.l});
  final AppLocalizations l;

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
        Text(l.heroTitle,
            style: theme.textTheme.headlineMedium?.copyWith(fontSize: 28)),
        const SizedBox(height: AppSpace.sm),
        Text(l.heroBody,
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

class _LibraryTab extends StatelessWidget {
  const _LibraryTab({this.onImport, this.onCamera, this.inPager = false});
  final VoidCallback? onImport;
  final VoidCallback? onCamera;
  final bool inPager;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      top: !inPager,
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
                    if (onImport != null || onCamera != null) ...[
                      const SizedBox(height: AppSpace.xl),
                      Wrap(
                        spacing: AppSpace.md,
                        runSpacing: AppSpace.sm,
                        alignment: WrapAlignment.center,
                        children: [
                          if (onImport != null)
                            FilledButton.icon(
                              onPressed: onImport,
                              icon: const Icon(Icons.add),
                              label: Text(l.newVideo),
                            ),
                          if (onCamera != null)
                            OutlinedButton.icon(
                              onPressed: onCamera,
                              icon: const Icon(Icons.camera_alt_outlined),
                              label: Text(l.sceneCamera),
                            ),
                        ],
                      ),
                    ],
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
