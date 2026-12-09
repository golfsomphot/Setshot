import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cliplift/app/app.dart';
import 'package:cliplift/core/errors/engine_error.dart';
import 'package:cliplift/features/video_enhance/application/ai_settings.dart';
import 'package:cliplift/features/video_enhance/application/export_controller.dart';
import 'package:cliplift/features/video_enhance/application/session_controller.dart';
import 'package:cliplift/features/video_enhance/domain/export_job.dart';
import 'package:cliplift/features/video_enhance/domain/export_settings.dart';
import 'package:cliplift/features/video_enhance/domain/video_asset.dart';

import '../support/fakes.dart';

Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  required FakeEngine engine,
  FakeGallery? gallery,
  Size size = const Size(390, 844),
  double textScale = 1.0,
  Locale locale = const Locale('en'),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final container = ProviderContainer(overrides: testOverrides(engine, gallery: gallery));
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const VideoEnhanceApp()));
  await tester.pump();
  return container;
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> importVideo(WidgetTester tester) async {
  final card = find.byKey(const Key('selectVideoButton'));
  await tester.ensureVisible(card);
  await tester.pump();
  await tester.tap(find.descendant(of: card, matching: find.byIcon(Icons.add)));
  await settle(tester);
}

/// Scrolls the settings list until [key] is built, then centres it so a tap cannot miss.
Future<void> reveal(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(find.byKey(key), 200, scrollable: find.byType(Scrollable).first);
  await Scrollable.ensureVisible(tester.element(find.byKey(key)), alignment: 0.5);
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('home shows one primary action and privacy hint', (tester) async {
    await pumpApp(tester, engine: FakeEngine());
    expect(find.text('Setshot'), findsOneWidget);
    expect(find.text('New video'), findsOneWidget);
    expect(find.byKey(const Key('sceneCameraButton')), findsOneWidget);
    expect(find.text('Works offline · videos never leave your phone'), findsOneWidget);
    // CapCut-style bottom navigation: Edit · Library · Me.
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Me'), findsOneWidget);
    // No fake "Soon" placeholder chips; only working features are shown.
    expect(find.text('Soon'), findsNothing);
    await tester.tap(find.text('Me'));
    await settle(tester);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Temporary video files'), findsOneWidget);
    expect(find.byKey(const Key('appStorageValue')), findsOneWidget);
    expect(find.text('12 MB'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('appVersionTile')), 200);
    await settle(tester);
    expect(find.text('1.0.0 (1)'), findsOneWidget);
  });

  testWidgets('iPhone opens on the camera page and swipes to Library and Create', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await pumpApp(tester, engine: FakeEngine());
    await settle(tester);

    // Camera is the centre page; no bottom tab bar on iPhone.
    expect(find.byKey(const Key('sceneCameraPage')), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
    expect(find.byKey(const Key('settingsButton')), findsOneWidget);
    expect(find.byKey(const Key('selectVideoButton')), findsNothing);

    // Swipe left: Create page (import + tools). Camera card is not repeated there.
    await tester.drag(find.byKey(const Key('sceneCameraPage')), const Offset(-400, 0));
    await settle(tester);
    expect(find.byKey(const Key('selectVideoButton')), findsOneWidget);
    expect(find.byKey(const Key('sceneCameraButton')), findsNothing);
    expect(find.text('Soon'), findsNothing);

    // Swipe right twice: Library page.
    await tester.drag(find.byKey(const Key('selectVideoButton')), const Offset(400, 0));
    await settle(tester);
    await tester.drag(find.byKey(const Key('sceneCameraPage')), const Offset(400, 0));
    await settle(tester);
    expect(find.text('No projects yet'), findsOneWidget);

    // The labels on top also navigate.
    await tester.tap(find.text('Camera'));
    await settle(tester);
    expect(find.byKey(const Key('sceneCameraPage')), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('AI settings: consent first, then save keeps the key in the store', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final container = await pumpApp(tester, engine: FakeEngine());
    await settle(tester);
    await tester.tap(find.byKey(const Key('settingsButton')));
    await settle(tester);
    await reveal(tester, const Key('openAiSettingsTile'));
    await tester.tap(find.byKey(const Key('openAiSettingsTile')));
    await settle(tester);
    await reveal(tester, const Key('aiProvider'));
    // Apple Intelligence is the default and needs no key: no consent box, no fields.
    expect(find.byKey(const Key('aiAppleStatus')), findsOneWidget);
    expect(find.byKey(const Key('aiKeyField')), findsNothing);
    await tester.tap(find.text('My own AI service (key)'));
    await tester.pump();
    await reveal(tester, const Key('aiConsent'));

    // The switch cannot be used before consent.
    expect(tester.widget<SwitchListTile>(find.byKey(const Key('aiEnable'))).onChanged, isNull);
    await tester.tap(find.byKey(const Key('aiConsent')));
    await tester.pump();
    expect(tester.widget<SwitchListTile>(find.byKey(const Key('aiEnable'))).onChanged, isNotNull);
    await tester.tap(find.byKey(const Key('aiEnable')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('aiModelField')), 'my-model');
    await tester.enterText(find.byKey(const Key('aiKeyField')), 'sk-test');
    await reveal(tester, const Key('aiSave'));
    await tester.tap(find.byKey(const Key('aiSave')));
    await settle(tester);
    await reveal(tester, const Key('aiMessage'));

    final store = container.read(aiSettingsStoreProvider) as FakeAiStore;
    expect(store.saved.ready, isTrue);
    expect(store.saved.model, 'my-model');
    expect(find.byKey(const Key('aiMessage')), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('AI test needs a model and a key first; the key field is hidden', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await pumpApp(tester, engine: FakeEngine());
    await settle(tester);
    await tester.tap(find.byKey(const Key('settingsButton')));
    await settle(tester);
    await reveal(tester, const Key('openAiSettingsTile'));
    await tester.tap(find.byKey(const Key('openAiSettingsTile')));
    await settle(tester);
    await reveal(tester, const Key('aiProvider'));
    await tester.tap(find.text('My own AI service (key)'));
    await tester.pump();
    await reveal(tester, const Key('aiTest'));
    await tester.tap(find.byKey(const Key('aiTest')));
    await tester.pump();
    await reveal(tester, const Key('aiMessage'));
    expect(find.text('Fill in the model name and the key first.'), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const Key('aiKeyField'))).obscureText, isTrue);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('settings opens from the iPhone page switcher and returns', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await pumpApp(tester, engine: FakeEngine());
    await settle(tester);
    await tester.tap(find.byKey(const Key('settingsButton')));
    await settle(tester);
    expect(find.text('Language'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    expect(find.byKey(const Key('sceneCameraPage')), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('scene camera explains iPhone availability on Android', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await pumpApp(tester, engine: FakeEngine());
    await tester.tap(find.byKey(const Key('sceneCameraButton')));
    await tester.pump();
    expect(find.text('Scene camera is available on iPhone.'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Me storage and version fit a compact phone with larger text', (tester) async {
    await pumpApp(tester, engine: FakeEngine(), size: const Size(320, 568), textScale: 1.3);
    await tester.tap(find.text('Me'));
    await settle(tester);
    expect(find.byKey(const Key('appStorageValue')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('picker cancel stays on home without error', (tester) async {
    final engine = FakeEngine()..pickResult = null;
    await pumpApp(tester, engine: engine);
    await importVideo(tester);
    expect(find.text('New video'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('duration limit shows explanation', (tester) async {
    final engine = FakeEngine()
      ..source = const VideoMetadata(localPath: '/x', width: 1080, height: 1920, durationMs: 200000, nominalFps: 30);
    await pumpApp(tester, engine: engine);
    await importVideo(tester);
    expect(find.textContaining('180 seconds'), findsOneWidget);
  });

  testWidgets('editor: output indicator, presets, adjust and reset confirmation', (tester) async {
    await pumpApp(tester, engine: FakeEngine());
    await importVideo(tester);
    expect(find.byKey(const Key('outputIndicator')), findsOneWidget);
    expect(find.text('1080P'), findsOneWidget);
    expect(find.text('Preview unavailable'), findsOneWidget); // fake engine renders nothing

    expect(find.byKey(const Key('timelineScroll')), findsOneWidget);
    expect(find.text('00:00 / 00:45'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tool_enhance')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('preset_travel')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('toolDoneButton')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('tool_adjust')));
    await settle(tester);
    expect(find.text('Sharpness'), findsOneWidget);
    expect(find.text('Exposure'), findsOneWidget);
    await tester.drag(find.byKey(const Key('adjust_sharpen')), const Offset(40, 0));
    await settle(tester);
    await tester.tap(find.byKey(const Key('toolDoneButton')));
    await settle(tester);

    await tester.tap(find.byKey(const Key('resetButton')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Reset adjustments?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirmResetButton')));
    await settle(tester);
    expect(find.text('Reset adjustments?'), findsNothing);
  });

  testWidgets('editor toolbar shows active tools and quick compare toggles without opening a panel',
      (tester) async {
    await pumpApp(tester, engine: FakeEngine(), size: const Size(320, 568), textScale: 1.3);
    await importVideo(tester);
    expect(find.byKey(const Key('tool_enhance')), findsOneWidget);
    expect(find.byKey(const Key('tool_adjust')), findsOneWidget);
    expect(find.byKey(const Key('tool_compare')), findsOneWidget);
    expect(find.byKey(const Key('resetButton')), findsOneWidget);
    expect(find.byKey(const Key('timelineScroll')), findsOneWidget);

    await tester.tap(find.byKey(const Key('quickCompareButton')));
    await settle(tester);
    expect(find.text('Original'), findsOneWidget);
    expect(find.byKey(const Key('timelineScroll')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editor close returns through the tool panel and confirms unsaved edits', (tester) async {
    await pumpApp(tester, engine: FakeEngine());
    await importVideo(tester);

    await tester.tap(find.byKey(const Key('tool_enhance')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('preset_travel')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('editorCloseButton')));
    await settle(tester);
    expect(find.byKey(const Key('tool_enhance')), findsOneWidget);
    expect(find.byKey(const Key('editorCloseButton')), findsOneWidget);

    await tester.tap(find.byKey(const Key('editorCloseButton')));
    await tester.pump();
    expect(find.text('Leave this video?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.byKey(const Key('editorCloseButton')), findsOneWidget);

    await tester.tap(find.byKey(const Key('editorCloseButton')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('leaveEditorButton')));
    await settle(tester);
    expect(find.byKey(const Key('selectVideoButton')), findsOneWidget);
  });

  testWidgets('play control has its own touch area on a compact phone', (tester) async {
    await pumpApp(tester, engine: FakeEngine(), size: const Size(320, 568), textScale: 1.3);
    await importVideo(tester);
    final play = tester.getRect(find.byKey(const Key('playPauseButton')));
    final time = tester.getRect(find.byKey(const Key('timeLabel')));
    expect(play.width, greaterThanOrEqualTo(56));
    expect(play.height, greaterThanOrEqualTo(56));
    expect(time.right, lessThanOrEqualTo(play.left));
    expect(tester.takeException(), isNull);
  });

  testWidgets('auto enhance toggle disables strength slider', (tester) async {
    await pumpApp(tester, engine: FakeEngine());
    await importVideo(tester);
    await tester.tap(find.byKey(const Key('tool_enhance')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('autoEnhanceSwitch')));
    await tester.pump();
    final slider = tester.widget<Slider>(find.byKey(const Key('strengthSlider')));
    expect(slider.onChanged, isNull);
    await settle(tester);
  });

  for (final size in const [Size(320, 568), Size(430, 932)]) {
    testWidgets('responsive editor at ${size.width.toInt()}dp with text scale 1.3', (tester) async {
      await pumpApp(tester, engine: FakeEngine(), size: size, textScale: 1.3);
      expect(tester.takeException(), isNull);
      await importVideo(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('tool_adjust')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('toolDoneButton')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('outputIndicator')));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('quality panel (1080P ▾): CapCut stops, fps capped at source, crop needs confirmation', (tester) async {
    final engine = FakeEngine();
    final container = await pumpApp(tester, engine: engine);
    await importVideo(tester);
    expect(find.text('1080P'), findsOneWidget);
    await tester.tap(find.byKey(const Key('outputIndicator')));
    await settle(tester);
    expect(engine.requests, isEmpty); // opening the panel never exports

    await tester.dragUntilVisible(find.text('Bitrate (Mbps)'), find.byKey(const Key('exportSheetList')), const Offset(0, -100));
    await tester.drag(find.byKey(const Key('exportSheetList')), const Offset(0, -200));
    await settle(tester);
    for (final label in ['5', '100']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    await tester.drag(find.byKey(const Key('exportSheetList')), const Offset(0, 2000));
    await settle(tester);
    await tester.dragUntilVisible(find.text('60'), find.byKey(const Key('exportSheetList')), const Offset(0, -50));
    for (final label in ['480P', '720P', '2K', '4K', '24', '25', '30', '50', '60']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    await tester.drag(find.byKey(const Key('exportSheetList')), const Offset(0, 2000));
    await settle(tester);
    await tester.dragUntilVisible(find.text('Bitrate (Mbps)'), find.byKey(const Key('exportSheetList')), const Offset(0, -100));
    expect(find.text('Bitrate (Mbps)'), findsOneWidget);
    expect(find.text('Recommended for this video (15)'), findsOneWidget);
    await tester.dragUntilVisible(
      find.textContaining('Estimated file size'),
      find.byKey(const Key('exportSheetList')),
      const Offset(0, -200),
    );
    expect(find.textContaining('Estimated file size'), findsOneWidget);
    await tester.drag(find.byKey(const Key('exportSheetList')), const Offset(0, 2000));
    await settle(tester);

    // Drag resolution fully left → 480P (applies immediately).
    await tester.drag(find.descendant(of: find.byKey(const Key('resolutionSlider')), matching: find.byType(Slider)),
        const Offset(-500, 0));
    await settle(tester);
    expect(container.read(sessionControllerProvider).exportSettings.resolution, ExportResolution.p480);

    // Drag fps fully right → capped at the 30 fps source (original cadence).
    await tester.drag(
        find.descendant(of: find.byKey(const Key('fpsSlider')), matching: find.byType(Slider)), const Offset(500, 0));
    await settle(tester);
    expect(container.read(sessionControllerProvider).exportSettings.targetFps, isNull);

    await tester.dragUntilVisible(
        find.widgetWithText(ChoiceChip, '9:16 Crop'), find.byKey(const Key('exportSheetList')), const Offset(0, -150));
    await tester.drag(find.byKey(const Key('exportSheetList')), const Offset(0, -150));
    await settle(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '9:16 Crop'));
    await settle(tester);
    expect(find.text('Crop to 9:16?'), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await settle(tester);
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '9:16 Crop')).selected, isFalse);

    await tester.tap(find.byKey(const Key('qualityDoneButton')));
    await settle(tester);
    expect(find.text('480P'), findsOneWidget);
    expect(engine.requests, isEmpty);
  });

  testWidgets('export destination chips set a 9:16 encode and warn when the clip is too long', (tester) async {
    final engine = FakeEngine()
      ..source = const VideoMetadata(
          localPath: '/x', width: 1080, height: 1920, durationMs: 157000, nominalFps: 30, audioPresent: true);
    final container = await pumpApp(tester, engine: engine);
    await importVideo(tester);
    await tester.tap(find.byKey(const Key('outputIndicator')));
    await settle(tester);

    await tester.tap(find.byKey(const Key('destination_facebookReels')));
    await settle(tester);
    final s = container.read(sessionControllerProvider).exportSettings;
    expect(s.aspectMode, AspectMode.fit916);
    expect(s.resolution, ExportResolution.p1080);
    expect(tester.widget<ChoiceChip>(find.byKey(const Key('destination_facebookReels'))).selected, isTrue);
    expect(find.text('Facebook Reels accepts clips up to 90 s. This clip is 157 s.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('destination_tiktok')));
    await settle(tester);
    expect(find.byKey(const Key('destinationNote')), findsNothing);

    await tester.tap(find.byKey(const Key('destination_original')));
    await settle(tester);
    expect(container.read(sessionControllerProvider).exportSettings.resolution, ExportResolution.original);
    expect(tester.widget<ChoiceChip>(find.byKey(const Key('destination_tiktok'))).selected, isFalse);
    expect(engine.requests, isEmpty);
  });

  testWidgets('24 fps clip: frame rate cannot go above the source and the panel explains why', (tester) async {
    final engine = FakeEngine()
      ..source = const VideoMetadata(
          localPath: '/x', width: 2160, height: 2880, durationMs: 157000, nominalFps: 24, audioPresent: true);
    final container = await pumpApp(tester, engine: engine);
    await importVideo(tester);
    await tester.tap(find.byKey(const Key('outputIndicator')));
    await settle(tester);
    await tester.dragUntilVisible(
        find.byKey(const Key('fpsAboveSourceNote')), find.byKey(const Key('exportSheetList')), const Offset(0, -100));
    expect(find.text('Original: 24 fps'), findsOneWidget);
    expect(find.byKey(const Key('fpsAboveSourceNote')), findsOneWidget);
    await tester.drag(
        find.descendant(of: find.byKey(const Key('fpsSlider')), matching: find.byType(Slider)), const Offset(500, 0));
    await settle(tester);
    expect(container.read(sessionControllerProvider).exportSettings.targetFps, isNull);
  });

  testWidgets('Export inside the quality panel starts the export', (tester) async {
    final engine = FakeEngine();
    await pumpApp(tester, engine: engine);
    await importVideo(tester);
    await tester.tap(find.byKey(const Key('outputIndicator')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('sheetExportButton')));
    await settle(tester);
    expect(engine.requests, hasLength(1));
    expect(find.text('Exporting video'), findsOneWidget);
  });

  testWidgets('HDR source explains why export is unavailable before editing settings', (tester) async {
    final engine = FakeEngine()
      ..source = const VideoMetadata(
        localPath: '/x',
        width: 1080,
        height: 1920,
        durationMs: 43000,
        nominalFps: 30,
        isHdr: true,
      );
    await pumpApp(tester, engine: engine);
    await importVideo(tester);
    await tester.tap(find.byKey(const Key('outputIndicator')));
    await settle(tester);
    expect(find.byKey(const Key('hdrExportWarning')), findsOneWidget);
    expect(find.text("This version of Setshot can't export this HDR video yet. Choose an SDR video for now."),
        findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('sheetExportButton'))).onPressed, isNull);
    expect(engine.requests, isEmpty);
  });

  testWidgets('HDR source can export verified SDR and save the result', (tester) async {
    final engine = FakeEngine()
      ..source = const VideoMetadata(
        localPath: '/x',
        width: 1080,
        height: 1920,
        durationMs: 43000,
        nominalFps: 30,
        isHdr: true,
        hdrType: 'dolbyVision',
        audioPresent: true,
      )
      ..caps = const ExportCapabilities(supportedKeys: {}, freeDiskBytes: 64000000000, hdrToneMapping: true);
    final gallery = FakeGallery();
    await pumpApp(tester, engine: engine, gallery: gallery, size: const Size(320, 568), textScale: 1.3);
    await importVideo(tester);
    await tester.tap(find.byKey(const Key('outputIndicator')));
    await settle(tester);
    expect(find.byKey(const Key('hdrToSdrNotice')), findsOneWidget);
    expect(find.text('HDR → SDR export'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(tester.widget<FilledButton>(find.byKey(const Key('sheetExportButton'))).onPressed, isNotNull);
    await tester.tap(find.byKey(const Key('sheetExportButton')));
    await settle(tester);
    final request = engine.requests.single;
    expect(request.sourceIsHdr, isTrue);
    expect(request.outputCodec, 'h264');
    expect(request.colorMode, 'sdr');
    engine.emit(ExportEvent(
      jobId: request.jobId,
      sequence: 1,
      stage: ExportStage.completed,
      progress: 1,
      outputPath: '/ws/hdr_to_sdr.mp4',
      output: const VideoMetadata(
        localPath: '/ws/hdr_to_sdr.mp4',
        width: 1080,
        height: 1920,
        durationMs: 43000,
        nominalFps: 30,
        codec: 'h264',
        isHdr: false,
        hdrType: 'sdr',
        audioPresent: true,
      ),
    ));
    await settle(tester);
    expect(find.byKey(const Key('hdrResultSdr')), findsOneWidget);
    await tester.tap(find.byKey(const Key('saveButton')));
    await settle(tester);
    expect(gallery.saved, ['/ws/hdr_to_sdr.mp4']);
    expect(find.text('Saved to gallery'), findsOneWidget);
  });

  testWidgets('export → progress → cancel returns to editor', (tester) async {
    final engine = FakeEngine();
    final container = await pumpApp(tester, engine: engine);
    await importVideo(tester);
    // CapCut flow: Export starts immediately.
    await tester.tap(find.byKey(const Key('exportButton')));
    await settle(tester);
    expect(engine.requests, hasLength(1));
    expect(find.text('Exporting video'), findsOneWidget);

    final id = engine.requests.single.jobId;
    engine.emit(ExportEvent(jobId: id, sequence: 1, stage: ExportStage.encoding, progress: 0.64, processedMs: 29000));
    await tester.pump();
    expect(find.text('64%'), findsOneWidget);
    expect(find.text('00:29 / 00:45'), findsOneWidget);
    expect(find.text('Enhancing and encoding'), findsOneWidget);

    engine.statusSnapshot = ExportEvent(jobId: id, sequence: 2, stage: ExportStage.cancelled);
    await tester.tap(find.byKey(const Key('cancelExportButton')));
    await settle(tester);
    expect(find.text('Cancel export?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirmCancelExportButton')));
    await settle(tester);
    expect(engine.cancelled, [id]);
    expect(container.read(sessionControllerProvider).phase, SessionPhase.editing);
    expect(find.byKey(const Key('exportButton')), findsOneWidget);
  });

  testWidgets('a failed export explains itself back in the editor (also for unexpected errors)', (tester) async {
    for (final error in <Object>[const EngineException(EngineErrorCode.exportFailed), StateError('boom')]) {
      final engine = FakeEngine()..startError = error;
      final container = await pumpApp(tester, engine: engine);
      await importVideo(tester);
      await tester.tap(find.byKey(const Key('exportButton')));
      await settle(tester);
      expect(container.read(sessionControllerProvider).phase, SessionPhase.editing);
      expect(find.byKey(const Key('exportButton')), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget, reason: 'error must be shown after the editor is rebuilt');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('result: leaving without saving asks first; saved result leaves directly', (tester) async {
    final engine = FakeEngine();
    final container = await pumpApp(tester, engine: engine);
    await importVideo(tester);
    await container.read(exportControllerProvider.notifier).start();
    engine.emit(ExportEvent(
      jobId: engine.requests.single.jobId,
      sequence: 1,
      stage: ExportStage.completed,
      progress: 1,
      outputPath: '/ws/out.mp4',
      output: const VideoMetadata(
          localPath: '/ws/out.mp4', width: 1080, height: 1920, durationMs: 45000, nominalFps: 30, byteSize: 84000000),
    ));
    await settle(tester);

    await tester.tap(find.byKey(const Key('enhanceAnotherButton')));
    await settle(tester);
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(container.read(sessionControllerProvider).phase, SessionPhase.result);

    await tester.tap(find.byKey(const Key('enhanceAnotherButton')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('discardResultButton')));
    await settle(tester);
    expect(container.read(sessionControllerProvider).phase, SessionPhase.idle);
  });

  testWidgets('result shows actual output metadata, save waits for OS confirmation', (tester) async {
    final engine = FakeEngine();
    final gallery = FakeGallery();
    final container = await pumpApp(tester, engine: engine, gallery: gallery);
    await importVideo(tester);
    await container.read(exportControllerProvider.notifier).start();
    final id = engine.requests.single.jobId;
    engine.emit(ExportEvent(
      jobId: id,
      sequence: 1,
      stage: ExportStage.completed,
      progress: 1,
      outputPath: '/ws/out.mp4',
      output: const VideoMetadata(
          localPath: '/ws/out.mp4', width: 1080, height: 1920, durationMs: 45000, nominalFps: 30, byteSize: 84000000),
    ));
    await settle(tester);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('1080 × 1920 · 30fps · 84 MB'), findsOneWidget);
    await tester.tap(find.byKey(const Key('saveButton')));
    await settle(tester);
    expect(gallery.saved, ['/ws/out.mp4']);
    expect(find.text('Saved to gallery'), findsOneWidget); // button label after OS confirmation
    await tester.tap(find.byKey(const Key('shareButton')));
    await settle(tester);
    expect(gallery.shared, ['/ws/out.mp4']);

    await tester.tap(find.byKey(const Key('enhanceAnotherButton')));
    await settle(tester);
    expect(find.text('New video'), findsOneWidget);
  });

  testWidgets('Thai locale', (tester) async {
    await pumpApp(tester, engine: FakeEngine(), locale: const Locale('th'));
    expect(find.text('วิดีโอใหม่'), findsOneWidget);
    await importVideo(tester);
    expect(find.text('ปรับคม'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tool_enhance')));
    await settle(tester);
    expect(find.text('ปรับอัตโนมัติ'), findsOneWidget);
  });
}
