// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Setshot';

  @override
  String get homeHeadline => 'Make your video\nclearer.';

  @override
  String get importCardTitle => 'Import video';

  @override
  String get importCardSubtitle => 'Enhance in one tap';

  @override
  String get selectVideo => 'Select video';

  @override
  String get offlineTitle => 'Offline processing';

  @override
  String get offlineBody => 'Your videos stay on device.';

  @override
  String get settings => 'Settings';

  @override
  String get appStorage => 'Storage';

  @override
  String get appStorageUsed => 'Temporary video files';

  @override
  String get appStorageHint =>
      'Videos saved to the photo library are not included.';

  @override
  String get appVersion => 'App version';

  @override
  String get infoUnavailable => 'Information unavailable';

  @override
  String get refresh => 'Refresh';

  @override
  String get preparingVideo => 'Preparing video…';

  @override
  String get analyzingVideo => 'Analyzing video…';

  @override
  String get cancel => 'Cancel';

  @override
  String get back => 'Back';

  @override
  String get leaveEditorTitle => 'Leave this video?';

  @override
  String get leaveEditorBody => 'Your adjustments will be lost.';

  @override
  String get leaveEditorAction => 'Leave video';

  @override
  String get export => 'Export';

  @override
  String outputIndicator(String resolution, String fps) {
    return '$resolution · ${fps}fps';
  }

  @override
  String get original => 'Original';

  @override
  String get compare => 'Compare';

  @override
  String get after => 'After';

  @override
  String get autoEnhance => 'Auto Enhance';

  @override
  String get strength => 'Strength';

  @override
  String get enhanceTab => 'Enhance';

  @override
  String get adjustTab => 'Adjust';

  @override
  String get reset => 'Reset';

  @override
  String get resetConfirmTitle => 'Reset adjustments?';

  @override
  String get resetConfirmBody =>
      'Your changes will be replaced with the recommended settings.';

  @override
  String get presetAutoHd => 'Auto HD';

  @override
  String get presetNatural => 'Natural';

  @override
  String get presetTravel => 'Travel';

  @override
  String get presetPortrait => 'Portrait';

  @override
  String get presetLowLight => 'Low Light';

  @override
  String get presetUltraSharp => 'Ultra Sharp';

  @override
  String get presetCustom => 'Custom';

  @override
  String get adjSharpen => 'Sharpness';

  @override
  String get adjDenoise => 'Denoise';

  @override
  String get adjClarity => 'Clarity';

  @override
  String get adjContrast => 'Contrast';

  @override
  String get adjSaturation => 'Saturation';

  @override
  String get adjExposure => 'Exposure';

  @override
  String get resetControlAction => 'Reset to recommended';

  @override
  String get updatingPreview => 'Updating preview…';

  @override
  String get previewFailed => 'Preview unavailable';

  @override
  String get playingOriginal => 'Playing original · pause to compare';

  @override
  String get analysisFallbackNotice =>
      'Couldn\'t analyze this video. Using the Natural preset.';

  @override
  String recommendedNotice(String preset) {
    return 'Recommended: $preset';
  }

  @override
  String get exportSettingsTitle => 'Export settings';

  @override
  String get exportDestinationTitle => 'Post to';

  @override
  String get destTiktok => 'TikTok';

  @override
  String get destInstagramReels => 'Instagram Reels';

  @override
  String get destFacebookReels => 'Facebook Reels';

  @override
  String get destYoutubeShorts => 'YouTube Shorts';

  @override
  String get destOriginal => 'Original';

  @override
  String destTooLong(String platform, String limit, String length) {
    return '$platform accepts clips up to $limit s. This clip is $length s.';
  }

  @override
  String destTooShort(String platform, String limit, String length) {
    return '$platform needs clips of at least $limit s. This clip is $length s.';
  }

  @override
  String get destMutedNote =>
      'This clip has no sound. TikTok may not recommend muted videos.';

  @override
  String get presetTiktokHd => 'TikTok HD';

  @override
  String get resolution => 'Resolution';

  @override
  String get frameRate => 'Frame rate';

  @override
  String get quality => 'Quality';

  @override
  String get qualityStandard => 'Standard';

  @override
  String get qualityHigh => 'High';

  @override
  String get qualityCustom => 'Custom';

  @override
  String get bitrate => 'Bitrate';

  @override
  String bitrateValue(String mbps) {
    return '$mbps Mbps';
  }

  @override
  String get aspectRatio => 'Aspect ratio';

  @override
  String get aspectFit => '9:16 Fit';

  @override
  String get aspectCrop => '9:16 Crop';

  @override
  String get cropConfirmTitle => 'Crop to 9:16?';

  @override
  String get cropConfirmBody =>
      'The edges of your video will be cut off to fill a 9:16 frame. Check the preview before exporting.';

  @override
  String get crop => 'Crop';

  @override
  String get format => 'Format';

  @override
  String get estimatedSize => 'Estimated size';

  @override
  String sizeMb(String mb) {
    return '$mb MB';
  }

  @override
  String storageWarning(String required, String free) {
    return 'Not enough free space. Needs $required, available $free.';
  }

  @override
  String get experimental => 'Beta';

  @override
  String get fps60Disabled => '60 FPS needs a 60 FPS source video.';

  @override
  String get exportingTitle => 'Exporting video';

  @override
  String get stagePreparing => 'Preparing';

  @override
  String get stageEncoding => 'Enhancing and encoding';

  @override
  String get stageFinalizing => 'Finalizing';

  @override
  String get stageVerifying => 'Verifying';

  @override
  String get keepAppOpen => 'Keep the app open while exporting.';

  @override
  String get cancelExport => 'Cancel export';

  @override
  String get cancelExportConfirmTitle => 'Cancel export?';

  @override
  String get cancelExportConfirmBody => 'Progress will be lost.';

  @override
  String get keepExporting => 'Keep exporting';

  @override
  String get done => 'Done';

  @override
  String get saveVideo => 'Save video';

  @override
  String get saved => 'Saved to gallery';

  @override
  String get saving => 'Saving…';

  @override
  String get share => 'Share';

  @override
  String get enhanceAnother => 'Enhance another';

  @override
  String get shareHint =>
      'If TikTok isn\'t listed, save the video and import it from the TikTok app.';

  @override
  String resultMeta(String width, String height, String fps, String size) {
    return '$width × $height · ${fps}fps · $size';
  }

  @override
  String get errUnsupportedCodec =>
      'This video format isn\'t supported. Please choose another video.';

  @override
  String errDurationLimit(String seconds) {
    return 'Videos up to $seconds seconds are supported in this version.';
  }

  @override
  String get errInvalidMedia => 'Can\'t open this video.';

  @override
  String get errHdrUnsupported =>
      'This version of Setshot can\'t export this HDR video yet. Choose an SDR video for now.';

  @override
  String get errStorageFull =>
      'Not enough storage. Free up space and try again.';

  @override
  String get errEncoderUnavailable =>
      'This device can\'t export with these settings. Choose a lower resolution or frame rate.';

  @override
  String get errPermissionDenied =>
      'Permission to save videos was denied. Allow access in Settings, or use Share instead.';

  @override
  String get errExportInterrupted =>
      'Export was interrupted. Keep the app open and try again.';

  @override
  String get errExportFailed => 'Export failed. Please try again.';

  @override
  String get errExportBusy => 'An export is already running.';

  @override
  String get errGeneric => 'Something went wrong.';

  @override
  String get retry => 'Retry';

  @override
  String get ok => 'OK';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'Device language';

  @override
  String get settingsKeepAwake => 'Keep screen awake during export';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get privacyBody =>
      'Video editing stays on your phone. Apple camera AI analyzes one preview frame on this iPhone. If you choose Gemini, one preview frame and your optional request are sent to Google to suggest camera settings.';

  @override
  String get settingsAbout => 'About';

  @override
  String get aboutBody =>
      'Automatic, natural-looking enhancement for everyday phone videos. Results depend on the source footage.';

  @override
  String get hdrNotice =>
      'HDR source · SDR output. You can save the exported video to Photos on the next screen.';

  @override
  String get hdrConversionTitle => 'HDR → SDR export';

  @override
  String get hdrResultSdr =>
      'Exported as SDR. Tap Save video to add it to Photos.';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get noAudio => 'No audio';

  @override
  String get doneButton => 'Done';

  @override
  String get rateLow => 'Lower';

  @override
  String get rateRecommended => 'Recommended';

  @override
  String get rateHigh => 'Higher';

  @override
  String get fpsNote =>
      'Frame rates above the original aren\'t offered (no made-up frames).';

  @override
  String get codeRate => 'Code rate';

  @override
  String get qualityButtonHint => 'Export quality settings';

  @override
  String get navEdit => 'Create';

  @override
  String get navLibrary => 'Library';

  @override
  String get navMe => 'Me';

  @override
  String get newVideo => 'New video';

  @override
  String get sceneCamera => 'Camera';

  @override
  String get toolSectionTitle => 'Tools';

  @override
  String get sceneCameraIphoneOnly => 'AI camera is available on iPhone.';

  @override
  String get sceneShutter => 'Take photo';

  @override
  String get sceneFormat => 'Photo format';

  @override
  String get sceneStandard => 'Photo';

  @override
  String get sceneRaw => 'RAW + Photo';

  @override
  String get sceneProRaw => 'ProRAW + Photo';

  @override
  String get sceneAutomatic => 'Auto';

  @override
  String get sceneConcert => 'Concert';

  @override
  String get sceneNightSky => 'Night sky';

  @override
  String get sceneWide => 'Wide';

  @override
  String get sceneUltraWide => 'Ultra wide';

  @override
  String get sceneTelephoto => 'Telephoto';

  @override
  String get sceneTripod => 'Use a tripod for a sharper night photo.';

  @override
  String get sceneSaved => 'Saved to Photos';

  @override
  String get scenePermissionDenied =>
      'Allow camera and photo access in Settings to take and save photos.';

  @override
  String get sceneSaveFailed =>
      'Could not save the photo. Check Photos access and free storage.';

  @override
  String get sceneCameraFailed => 'Could not open the camera on this device.';

  @override
  String get sceneModeUnavailable =>
      'This scene mode is not supported by the selected lens.';

  @override
  String get sceneWhiteBalanceLocked => 'Locked';

  @override
  String get sceneWhiteBalanceAuto => 'Auto';

  @override
  String get heroEyebrow => 'Setshot';

  @override
  String get heroTitle => 'Make every clip clearer';

  @override
  String get heroBody => 'Works offline · videos never leave your phone';

  @override
  String get toolAutoEnhance => 'Auto enhance';

  @override
  String get toolTrim => 'Trim';

  @override
  String get toolSpeed => 'Speed';

  @override
  String get toolFilters => 'Filters';

  @override
  String get toolText => 'Text';

  @override
  String get toolCaptions => 'Auto captions';

  @override
  String get toolRemoveBg => 'Remove background';

  @override
  String get toolAudio => 'Audio';

  @override
  String get toolStickers => 'Stickers';

  @override
  String get toolOverlay => 'Overlay';

  @override
  String get toolEffects => 'Effects';

  @override
  String get toolCanvas => 'Canvas';

  @override
  String get toolBackground => 'Background';

  @override
  String get toolCrop => 'Crop';

  @override
  String get comingSoon => 'Soon';

  @override
  String get comingSoonMessage => 'This tool is coming in a later update.';

  @override
  String get libraryEmptyTitle => 'No projects yet';

  @override
  String get libraryEmptyBody =>
      'Saving projects to edit later is coming in a later update.';

  @override
  String get toolEnhance => 'Enhance';

  @override
  String get toolAdjust => 'Adjust';

  @override
  String get toolCompare => 'Compare';

  @override
  String get close => 'Close';

  @override
  String get apply => 'Apply';

  @override
  String get exportAutoEnhanceTitle => 'Auto enhance';

  @override
  String get exportAutoEnhanceBody =>
      'Sharper, cleaner, more balanced colour, processed on your phone.';

  @override
  String get resolutionHint => 'Higher looks sharper but makes a bigger file';

  @override
  String get frameRateHint => 'Up to the original rate';

  @override
  String get bitrateTitle => 'Bitrate (Mbps)';

  @override
  String bitrateRecommended(String mbps) {
    return 'Recommended for this video ($mbps)';
  }

  @override
  String estimatedFileSize(String size) {
    return 'Estimated file size: $size';
  }

  @override
  String get videoTab => 'Video';

  @override
  String get playingEnhanced => 'Playing enhanced · pause to compare';

  @override
  String frameRateSourceHint(String fps) {
    return 'Original: $fps fps';
  }

  @override
  String fpsAboveSourceNote(String fps) {
    return 'This clip is $fps fps. Going higher needs new in-between frames (frame interpolation, like CapCut\'s Optical flow) — coming in a later update.';
  }

  @override
  String get navCamera => 'Camera';

  @override
  String get sceneOpenSettings => 'Open Settings';

  @override
  String get discardResultTitle => 'Leave without saving?';

  @override
  String get discardResultBody =>
      'This video is not saved to your photos yet. If you leave now it will be deleted.';

  @override
  String get discardResultAction => 'Leave';

  @override
  String get sceneVideo => 'Video';

  @override
  String get scenePhoto => 'Photo';

  @override
  String get sceneRecord => 'Record video';

  @override
  String get sceneStopRecording => 'Stop recording';

  @override
  String get sceneFlip => 'Flip camera';

  @override
  String get sceneMicDenied => 'Microphone is off: videos will have no sound.';

  @override
  String get sceneMenuTitle => 'Scene';

  @override
  String get sceneMoon => 'Moon';

  @override
  String get sceneSunset => 'Sunset';

  @override
  String get sceneFireworks => 'Fireworks';

  @override
  String get sceneSports => 'Sports';

  @override
  String get sceneCustom => 'Custom';

  @override
  String get sceneFlash => 'Flash';

  @override
  String get sceneHighRes => 'High resolution';

  @override
  String get cameraAsk => 'Ask camera';

  @override
  String get cameraAskHint => 'What do you want? (optional)';

  @override
  String get cameraAskNoMatch =>
      'AI could not set the camera from this preview. You can still shoot with the current settings.';

  @override
  String get cameraAskDone => 'Camera set by AI';

  @override
  String get cameraMic => 'Speak';

  @override
  String get cameraListening => 'Listening…';

  @override
  String get cameraVoiceUnsupported =>
      'Voice commands are not available on this iPhone for this language.';

  @override
  String get cameraVoiceVideo => 'Voice commands work in photo mode.';

  @override
  String get cameraVoiceDenied =>
      'Allow speech recognition in Settings to use voice.';

  @override
  String get cameraVoiceFailed => 'Could not hear you. Try again.';

  @override
  String get cameraCommandDone => 'Done';

  @override
  String get cameraCommandNotNow => 'Not possible right now';

  @override
  String get cameraSend => 'Send';

  @override
  String get aiSectionTitle => 'AI camera assistant';

  @override
  String get aiSectionBody =>
      'Choose Apple or Gemini in the camera, then send one preview frame with an optional request. AI suggests camera settings before you take a photo or record video. Apple runs on this iPhone; Gemini sends the frame to Google through Firebase. No account or API key is needed in the app.';

  @override
  String get aiEnable => 'Use AI';

  @override
  String get aiConsent =>
      'I understand that the text I type or say, and what my camera can do, is sent to the provider below. Photos and videos are never sent.';

  @override
  String get aiBaseUrl => 'Service address (https)';

  @override
  String get aiModel => 'Model name';

  @override
  String get aiKey => 'API key';

  @override
  String get aiSave => 'Save';

  @override
  String get aiSaved => 'Saved';

  @override
  String get aiTest => 'Test';

  @override
  String get aiTestOk => 'AI answered. It works.';

  @override
  String get aiErrUrl => 'The address must start with https://';

  @override
  String get aiErrKey => 'The key was rejected.';

  @override
  String get aiErrNetwork => 'No connection to the service.';

  @override
  String get aiErrTimeout => 'The service took too long to answer.';

  @override
  String get aiErrFormat =>
      'The answer was not in the expected format. Check the model name.';

  @override
  String get aiErrOther => 'The service returned an error.';

  @override
  String get aiErrIncomplete => 'Fill in the model name and the key first.';

  @override
  String get sceneSources => 'Where these settings come from';

  @override
  String get sourcesAppChoices => 'Chosen by the app';

  @override
  String get stackCancelled => 'Stopped';

  @override
  String get cameraEnhanceShot => 'Enhance';

  @override
  String get sceneStarTrails => 'Star trails';

  @override
  String get cameraSuggestTap => 'tap to set up';

  @override
  String get aiProviderApple => 'Apple Intelligence (on this iPhone, no key)';

  @override
  String get aiProviderAppleShort => 'Apple';

  @override
  String get aiProviderGemini => 'Gemini';

  @override
  String get aiProviderSelect => 'Choose AI provider';

  @override
  String get aiProviderOwn => 'My own AI service (key)';

  @override
  String get aiAppleReady =>
      'Ready on this iPhone. No key and no account; nothing leaves the phone.';

  @override
  String get aiAppleChecking => 'Checking Apple Intelligence…';

  @override
  String get aiAppleNotEligible =>
      'This iPhone does not support Apple Intelligence.';

  @override
  String get aiAppleNotEnabled =>
      'Apple Intelligence is off. Turn it on in the iPhone Settings.';

  @override
  String get aiAppleNotReady =>
      'The Apple model is still getting ready. Try again later.';

  @override
  String get aiAppleOsOld => 'Image analysis needs iOS 27 or later.';

  @override
  String get aiAppleOther => 'Apple Intelligence is not available right now.';

  @override
  String get aiAppleLanguages =>
      'Apple Intelligence availability depends on your iPhone and language.';

  @override
  String get aiPasteKey => 'Paste key';

  @override
  String get aiPickModel => 'Choose a model from the list';
}
