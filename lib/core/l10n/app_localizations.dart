import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_th.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('th')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Setshot'**
  String get appTitle;

  /// No description provided for @homeHeadline.
  ///
  /// In en, this message translates to:
  /// **'Make your video\nclearer.'**
  String get homeHeadline;

  /// No description provided for @importCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Import video'**
  String get importCardTitle;

  /// No description provided for @importCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enhance in one tap'**
  String get importCardSubtitle;

  /// No description provided for @selectVideo.
  ///
  /// In en, this message translates to:
  /// **'Select video'**
  String get selectVideo;

  /// No description provided for @offlineTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline processing'**
  String get offlineTitle;

  /// No description provided for @offlineBody.
  ///
  /// In en, this message translates to:
  /// **'Your videos stay on device.'**
  String get offlineBody;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @appStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get appStorage;

  /// No description provided for @appStorageUsed.
  ///
  /// In en, this message translates to:
  /// **'Temporary video files'**
  String get appStorageUsed;

  /// No description provided for @appStorageHint.
  ///
  /// In en, this message translates to:
  /// **'Videos saved to the photo library are not included.'**
  String get appStorageHint;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get appVersion;

  /// No description provided for @infoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Information unavailable'**
  String get infoUnavailable;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @preparingVideo.
  ///
  /// In en, this message translates to:
  /// **'Preparing video…'**
  String get preparingVideo;

  /// No description provided for @analyzingVideo.
  ///
  /// In en, this message translates to:
  /// **'Analyzing video…'**
  String get analyzingVideo;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @leaveEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this video?'**
  String get leaveEditorTitle;

  /// No description provided for @leaveEditorBody.
  ///
  /// In en, this message translates to:
  /// **'Your adjustments will be lost.'**
  String get leaveEditorBody;

  /// No description provided for @leaveEditorAction.
  ///
  /// In en, this message translates to:
  /// **'Leave video'**
  String get leaveEditorAction;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @outputIndicator.
  ///
  /// In en, this message translates to:
  /// **'{resolution} · {fps}fps'**
  String outputIndicator(String resolution, String fps);

  /// No description provided for @original.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get original;

  /// No description provided for @compare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get compare;

  /// No description provided for @after.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get after;

  /// No description provided for @autoEnhance.
  ///
  /// In en, this message translates to:
  /// **'Auto Enhance'**
  String get autoEnhance;

  /// No description provided for @strength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get strength;

  /// No description provided for @enhanceTab.
  ///
  /// In en, this message translates to:
  /// **'Enhance'**
  String get enhanceTab;

  /// No description provided for @adjustTab.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get adjustTab;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @resetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset adjustments?'**
  String get resetConfirmTitle;

  /// No description provided for @resetConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your changes will be replaced with the recommended settings.'**
  String get resetConfirmBody;

  /// No description provided for @presetAutoHd.
  ///
  /// In en, this message translates to:
  /// **'Auto HD'**
  String get presetAutoHd;

  /// No description provided for @presetNatural.
  ///
  /// In en, this message translates to:
  /// **'Natural'**
  String get presetNatural;

  /// No description provided for @presetTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get presetTravel;

  /// No description provided for @presetPortrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get presetPortrait;

  /// No description provided for @presetLowLight.
  ///
  /// In en, this message translates to:
  /// **'Low Light'**
  String get presetLowLight;

  /// No description provided for @presetUltraSharp.
  ///
  /// In en, this message translates to:
  /// **'Ultra Sharp'**
  String get presetUltraSharp;

  /// No description provided for @presetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get presetCustom;

  /// No description provided for @adjSharpen.
  ///
  /// In en, this message translates to:
  /// **'Sharpness'**
  String get adjSharpen;

  /// No description provided for @adjDenoise.
  ///
  /// In en, this message translates to:
  /// **'Denoise'**
  String get adjDenoise;

  /// No description provided for @adjClarity.
  ///
  /// In en, this message translates to:
  /// **'Clarity'**
  String get adjClarity;

  /// No description provided for @adjContrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get adjContrast;

  /// No description provided for @adjSaturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get adjSaturation;

  /// No description provided for @adjExposure.
  ///
  /// In en, this message translates to:
  /// **'Exposure'**
  String get adjExposure;

  /// No description provided for @resetControlAction.
  ///
  /// In en, this message translates to:
  /// **'Reset to recommended'**
  String get resetControlAction;

  /// No description provided for @updatingPreview.
  ///
  /// In en, this message translates to:
  /// **'Updating preview…'**
  String get updatingPreview;

  /// No description provided for @previewFailed.
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable'**
  String get previewFailed;

  /// No description provided for @playingOriginal.
  ///
  /// In en, this message translates to:
  /// **'Playing original · pause to compare'**
  String get playingOriginal;

  /// No description provided for @analysisFallbackNotice.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t analyze this video. Using the Natural preset.'**
  String get analysisFallbackNotice;

  /// No description provided for @recommendedNotice.
  ///
  /// In en, this message translates to:
  /// **'Recommended: {preset}'**
  String recommendedNotice(String preset);

  /// No description provided for @exportSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Export settings'**
  String get exportSettingsTitle;

  /// No description provided for @exportDestinationTitle.
  ///
  /// In en, this message translates to:
  /// **'Post to'**
  String get exportDestinationTitle;

  /// No description provided for @destTiktok.
  ///
  /// In en, this message translates to:
  /// **'TikTok'**
  String get destTiktok;

  /// No description provided for @destInstagramReels.
  ///
  /// In en, this message translates to:
  /// **'Instagram Reels'**
  String get destInstagramReels;

  /// No description provided for @destFacebookReels.
  ///
  /// In en, this message translates to:
  /// **'Facebook Reels'**
  String get destFacebookReels;

  /// No description provided for @destYoutubeShorts.
  ///
  /// In en, this message translates to:
  /// **'YouTube Shorts'**
  String get destYoutubeShorts;

  /// No description provided for @destOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get destOriginal;

  /// No description provided for @destTooLong.
  ///
  /// In en, this message translates to:
  /// **'{platform} accepts clips up to {limit} s. This clip is {length} s.'**
  String destTooLong(String platform, String limit, String length);

  /// No description provided for @destTooShort.
  ///
  /// In en, this message translates to:
  /// **'{platform} needs clips of at least {limit} s. This clip is {length} s.'**
  String destTooShort(String platform, String limit, String length);

  /// No description provided for @destMutedNote.
  ///
  /// In en, this message translates to:
  /// **'This clip has no sound. TikTok may not recommend muted videos.'**
  String get destMutedNote;

  /// No description provided for @presetTiktokHd.
  ///
  /// In en, this message translates to:
  /// **'TikTok HD'**
  String get presetTiktokHd;

  /// No description provided for @resolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get resolution;

  /// No description provided for @frameRate.
  ///
  /// In en, this message translates to:
  /// **'Frame rate'**
  String get frameRate;

  /// No description provided for @quality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get quality;

  /// No description provided for @qualityStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get qualityStandard;

  /// No description provided for @qualityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get qualityHigh;

  /// No description provided for @qualityCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get qualityCustom;

  /// No description provided for @bitrate.
  ///
  /// In en, this message translates to:
  /// **'Bitrate'**
  String get bitrate;

  /// No description provided for @bitrateValue.
  ///
  /// In en, this message translates to:
  /// **'{mbps} Mbps'**
  String bitrateValue(String mbps);

  /// No description provided for @aspectRatio.
  ///
  /// In en, this message translates to:
  /// **'Aspect ratio'**
  String get aspectRatio;

  /// No description provided for @aspectFit.
  ///
  /// In en, this message translates to:
  /// **'9:16 Fit'**
  String get aspectFit;

  /// No description provided for @aspectCrop.
  ///
  /// In en, this message translates to:
  /// **'9:16 Crop'**
  String get aspectCrop;

  /// No description provided for @cropConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop to 9:16?'**
  String get cropConfirmTitle;

  /// No description provided for @cropConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The edges of your video will be cut off to fill a 9:16 frame. Check the preview before exporting.'**
  String get cropConfirmBody;

  /// No description provided for @crop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get crop;

  /// No description provided for @format.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get format;

  /// No description provided for @estimatedSize.
  ///
  /// In en, this message translates to:
  /// **'Estimated size'**
  String get estimatedSize;

  /// No description provided for @sizeMb.
  ///
  /// In en, this message translates to:
  /// **'{mb} MB'**
  String sizeMb(String mb);

  /// No description provided for @storageWarning.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space. Needs {required}, available {free}.'**
  String storageWarning(String required, String free);

  /// No description provided for @experimental.
  ///
  /// In en, this message translates to:
  /// **'Beta'**
  String get experimental;

  /// No description provided for @fps60Disabled.
  ///
  /// In en, this message translates to:
  /// **'60 FPS needs a 60 FPS source video.'**
  String get fps60Disabled;

  /// No description provided for @exportingTitle.
  ///
  /// In en, this message translates to:
  /// **'Exporting video'**
  String get exportingTitle;

  /// No description provided for @stagePreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get stagePreparing;

  /// No description provided for @stageEncoding.
  ///
  /// In en, this message translates to:
  /// **'Enhancing and encoding'**
  String get stageEncoding;

  /// No description provided for @stageFinalizing.
  ///
  /// In en, this message translates to:
  /// **'Finalizing'**
  String get stageFinalizing;

  /// No description provided for @stageVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying'**
  String get stageVerifying;

  /// No description provided for @keepAppOpen.
  ///
  /// In en, this message translates to:
  /// **'Keep the app open while exporting.'**
  String get keepAppOpen;

  /// No description provided for @cancelExport.
  ///
  /// In en, this message translates to:
  /// **'Cancel export'**
  String get cancelExport;

  /// No description provided for @cancelExportConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel export?'**
  String get cancelExportConfirmTitle;

  /// No description provided for @cancelExportConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Progress will be lost.'**
  String get cancelExportConfirmBody;

  /// No description provided for @keepExporting.
  ///
  /// In en, this message translates to:
  /// **'Keep exporting'**
  String get keepExporting;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @saveVideo.
  ///
  /// In en, this message translates to:
  /// **'Save video'**
  String get saveVideo;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved to gallery'**
  String get saved;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @enhanceAnother.
  ///
  /// In en, this message translates to:
  /// **'Enhance another'**
  String get enhanceAnother;

  /// No description provided for @shareHint.
  ///
  /// In en, this message translates to:
  /// **'If TikTok isn\'t listed, save the video and import it from the TikTok app.'**
  String get shareHint;

  /// No description provided for @resultMeta.
  ///
  /// In en, this message translates to:
  /// **'{width} × {height} · {fps}fps · {size}'**
  String resultMeta(String width, String height, String fps, String size);

  /// No description provided for @errUnsupportedCodec.
  ///
  /// In en, this message translates to:
  /// **'This video format isn\'t supported. Please choose another video.'**
  String get errUnsupportedCodec;

  /// No description provided for @errDurationLimit.
  ///
  /// In en, this message translates to:
  /// **'Videos up to {seconds} seconds are supported in this version.'**
  String errDurationLimit(String seconds);

  /// No description provided for @errInvalidMedia.
  ///
  /// In en, this message translates to:
  /// **'Can\'t open this video.'**
  String get errInvalidMedia;

  /// No description provided for @errHdrUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This version of Setshot can\'t export this HDR video yet. Choose an SDR video for now.'**
  String get errHdrUnsupported;

  /// No description provided for @errStorageFull.
  ///
  /// In en, this message translates to:
  /// **'Not enough storage. Free up space and try again.'**
  String get errStorageFull;

  /// No description provided for @errEncoderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This device can\'t export with these settings. Choose a lower resolution or frame rate.'**
  String get errEncoderUnavailable;

  /// No description provided for @errPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission to save videos was denied. Allow access in Settings, or use Share instead.'**
  String get errPermissionDenied;

  /// No description provided for @errExportInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Export was interrupted. Keep the app open and try again.'**
  String get errExportInterrupted;

  /// No description provided for @errExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed. Please try again.'**
  String get errExportFailed;

  /// No description provided for @errExportBusy.
  ///
  /// In en, this message translates to:
  /// **'An export is already running.'**
  String get errExportBusy;

  /// No description provided for @errGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errGeneric;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get languageSystem;

  /// No description provided for @settingsKeepAwake.
  ///
  /// In en, this message translates to:
  /// **'Keep screen awake during export'**
  String get settingsKeepAwake;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'Video editing stays on your phone. Apple camera AI analyzes one preview frame on this iPhone. If you choose Gemini, one preview frame and your optional request are sent to Google to suggest camera settings.'**
  String get privacyBody;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @aboutBody.
  ///
  /// In en, this message translates to:
  /// **'Automatic, natural-looking enhancement for everyday phone videos. Results depend on the source footage.'**
  String get aboutBody;

  /// No description provided for @hdrNotice.
  ///
  /// In en, this message translates to:
  /// **'HDR source · SDR output. You can save the exported video to Photos on the next screen.'**
  String get hdrNotice;

  /// No description provided for @hdrConversionTitle.
  ///
  /// In en, this message translates to:
  /// **'HDR → SDR export'**
  String get hdrConversionTitle;

  /// No description provided for @hdrResultSdr.
  ///
  /// In en, this message translates to:
  /// **'Exported as SDR. Tap Save video to add it to Photos.'**
  String get hdrResultSdr;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @noAudio.
  ///
  /// In en, this message translates to:
  /// **'No audio'**
  String get noAudio;

  /// No description provided for @doneButton.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneButton;

  /// No description provided for @rateLow.
  ///
  /// In en, this message translates to:
  /// **'Lower'**
  String get rateLow;

  /// No description provided for @rateRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get rateRecommended;

  /// No description provided for @rateHigh.
  ///
  /// In en, this message translates to:
  /// **'Higher'**
  String get rateHigh;

  /// No description provided for @fpsNote.
  ///
  /// In en, this message translates to:
  /// **'Frame rates above the original aren\'t offered (no made-up frames).'**
  String get fpsNote;

  /// No description provided for @codeRate.
  ///
  /// In en, this message translates to:
  /// **'Code rate'**
  String get codeRate;

  /// No description provided for @qualityButtonHint.
  ///
  /// In en, this message translates to:
  /// **'Export quality settings'**
  String get qualityButtonHint;

  /// No description provided for @navEdit.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get navEdit;

  /// No description provided for @navLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// No description provided for @navMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get navMe;

  /// No description provided for @newVideo.
  ///
  /// In en, this message translates to:
  /// **'New video'**
  String get newVideo;

  /// No description provided for @sceneCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get sceneCamera;

  /// No description provided for @toolSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get toolSectionTitle;

  /// No description provided for @sceneCameraIphoneOnly.
  ///
  /// In en, this message translates to:
  /// **'AI camera is available on iPhone.'**
  String get sceneCameraIphoneOnly;

  /// No description provided for @sceneShutter.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get sceneShutter;

  /// No description provided for @sceneFormat.
  ///
  /// In en, this message translates to:
  /// **'Photo format'**
  String get sceneFormat;

  /// No description provided for @sceneStandard.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get sceneStandard;

  /// No description provided for @sceneRaw.
  ///
  /// In en, this message translates to:
  /// **'RAW + Photo'**
  String get sceneRaw;

  /// No description provided for @sceneProRaw.
  ///
  /// In en, this message translates to:
  /// **'ProRAW + Photo'**
  String get sceneProRaw;

  /// No description provided for @sceneAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get sceneAutomatic;

  /// No description provided for @sceneConcert.
  ///
  /// In en, this message translates to:
  /// **'Concert'**
  String get sceneConcert;

  /// No description provided for @sceneNightSky.
  ///
  /// In en, this message translates to:
  /// **'Night sky'**
  String get sceneNightSky;

  /// No description provided for @sceneWide.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get sceneWide;

  /// No description provided for @sceneUltraWide.
  ///
  /// In en, this message translates to:
  /// **'Ultra wide'**
  String get sceneUltraWide;

  /// No description provided for @sceneTelephoto.
  ///
  /// In en, this message translates to:
  /// **'Telephoto'**
  String get sceneTelephoto;

  /// No description provided for @sceneTripod.
  ///
  /// In en, this message translates to:
  /// **'Use a tripod for a sharper night photo.'**
  String get sceneTripod;

  /// No description provided for @sceneSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to Photos'**
  String get sceneSaved;

  /// No description provided for @scenePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow camera and photo access in Settings to take and save photos.'**
  String get scenePermissionDenied;

  /// No description provided for @sceneSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the photo. Check Photos access and free storage.'**
  String get sceneSaveFailed;

  /// No description provided for @sceneCameraFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the camera on this device.'**
  String get sceneCameraFailed;

  /// No description provided for @sceneModeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This scene mode is not supported by the selected lens.'**
  String get sceneModeUnavailable;

  /// No description provided for @sceneWhiteBalanceLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get sceneWhiteBalanceLocked;

  /// No description provided for @sceneWhiteBalanceAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get sceneWhiteBalanceAuto;

  /// No description provided for @heroEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Setshot'**
  String get heroEyebrow;

  /// No description provided for @heroTitle.
  ///
  /// In en, this message translates to:
  /// **'Make every clip clearer'**
  String get heroTitle;

  /// No description provided for @heroBody.
  ///
  /// In en, this message translates to:
  /// **'Works offline · videos never leave your phone'**
  String get heroBody;

  /// No description provided for @toolAutoEnhance.
  ///
  /// In en, this message translates to:
  /// **'Auto enhance'**
  String get toolAutoEnhance;

  /// No description provided for @toolTrim.
  ///
  /// In en, this message translates to:
  /// **'Trim'**
  String get toolTrim;

  /// No description provided for @toolSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get toolSpeed;

  /// No description provided for @toolFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get toolFilters;

  /// No description provided for @toolText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get toolText;

  /// No description provided for @toolCaptions.
  ///
  /// In en, this message translates to:
  /// **'Auto captions'**
  String get toolCaptions;

  /// No description provided for @toolRemoveBg.
  ///
  /// In en, this message translates to:
  /// **'Remove background'**
  String get toolRemoveBg;

  /// No description provided for @toolAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get toolAudio;

  /// No description provided for @toolStickers.
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get toolStickers;

  /// No description provided for @toolOverlay.
  ///
  /// In en, this message translates to:
  /// **'Overlay'**
  String get toolOverlay;

  /// No description provided for @toolEffects.
  ///
  /// In en, this message translates to:
  /// **'Effects'**
  String get toolEffects;

  /// No description provided for @toolCanvas.
  ///
  /// In en, this message translates to:
  /// **'Canvas'**
  String get toolCanvas;

  /// No description provided for @toolBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get toolBackground;

  /// No description provided for @toolCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get toolCrop;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get comingSoon;

  /// No description provided for @comingSoonMessage.
  ///
  /// In en, this message translates to:
  /// **'This tool is coming in a later update.'**
  String get comingSoonMessage;

  /// No description provided for @libraryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get libraryEmptyTitle;

  /// No description provided for @libraryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Saving projects to edit later is coming in a later update.'**
  String get libraryEmptyBody;

  /// No description provided for @toolEnhance.
  ///
  /// In en, this message translates to:
  /// **'Enhance'**
  String get toolEnhance;

  /// No description provided for @toolAdjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get toolAdjust;

  /// No description provided for @toolCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get toolCompare;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @exportAutoEnhanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto enhance'**
  String get exportAutoEnhanceTitle;

  /// No description provided for @exportAutoEnhanceBody.
  ///
  /// In en, this message translates to:
  /// **'Sharper, cleaner, more balanced colour, processed on your phone.'**
  String get exportAutoEnhanceBody;

  /// No description provided for @resolutionHint.
  ///
  /// In en, this message translates to:
  /// **'Higher looks sharper but makes a bigger file'**
  String get resolutionHint;

  /// No description provided for @frameRateHint.
  ///
  /// In en, this message translates to:
  /// **'Up to the original rate'**
  String get frameRateHint;

  /// No description provided for @bitrateTitle.
  ///
  /// In en, this message translates to:
  /// **'Bitrate (Mbps)'**
  String get bitrateTitle;

  /// No description provided for @bitrateRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended for this video ({mbps})'**
  String bitrateRecommended(String mbps);

  /// No description provided for @estimatedFileSize.
  ///
  /// In en, this message translates to:
  /// **'Estimated file size: {size}'**
  String estimatedFileSize(String size);

  /// No description provided for @videoTab.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get videoTab;

  /// No description provided for @playingEnhanced.
  ///
  /// In en, this message translates to:
  /// **'Playing enhanced · pause to compare'**
  String get playingEnhanced;

  /// No description provided for @frameRateSourceHint.
  ///
  /// In en, this message translates to:
  /// **'Original: {fps} fps'**
  String frameRateSourceHint(String fps);

  /// No description provided for @fpsAboveSourceNote.
  ///
  /// In en, this message translates to:
  /// **'This clip is {fps} fps. Going higher needs new in-between frames (frame interpolation, like CapCut\'s Optical flow) — coming in a later update.'**
  String fpsAboveSourceNote(String fps);

  /// No description provided for @navCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get navCamera;

  /// No description provided for @sceneOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get sceneOpenSettings;

  /// No description provided for @discardResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get discardResultTitle;

  /// No description provided for @discardResultBody.
  ///
  /// In en, this message translates to:
  /// **'This video is not saved to your photos yet. If you leave now it will be deleted.'**
  String get discardResultBody;

  /// No description provided for @discardResultAction.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get discardResultAction;

  /// No description provided for @sceneVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get sceneVideo;

  /// No description provided for @scenePhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get scenePhoto;

  /// No description provided for @sceneRecord.
  ///
  /// In en, this message translates to:
  /// **'Record video'**
  String get sceneRecord;

  /// No description provided for @sceneStopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get sceneStopRecording;

  /// No description provided for @sceneFlip.
  ///
  /// In en, this message translates to:
  /// **'Flip camera'**
  String get sceneFlip;

  /// No description provided for @sceneMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone is off: videos will have no sound.'**
  String get sceneMicDenied;

  /// No description provided for @sceneMenuTitle.
  ///
  /// In en, this message translates to:
  /// **'Scene'**
  String get sceneMenuTitle;

  /// No description provided for @sceneMoon.
  ///
  /// In en, this message translates to:
  /// **'Moon'**
  String get sceneMoon;

  /// No description provided for @sceneSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get sceneSunset;

  /// No description provided for @sceneFireworks.
  ///
  /// In en, this message translates to:
  /// **'Fireworks'**
  String get sceneFireworks;

  /// No description provided for @sceneSports.
  ///
  /// In en, this message translates to:
  /// **'Sports'**
  String get sceneSports;

  /// No description provided for @sceneCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get sceneCustom;

  /// No description provided for @sceneFlash.
  ///
  /// In en, this message translates to:
  /// **'Flash'**
  String get sceneFlash;

  /// No description provided for @sceneHighRes.
  ///
  /// In en, this message translates to:
  /// **'High resolution'**
  String get sceneHighRes;

  /// No description provided for @cameraAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask camera'**
  String get cameraAsk;

  /// No description provided for @cameraAskHint.
  ///
  /// In en, this message translates to:
  /// **'What do you want? (optional)'**
  String get cameraAskHint;

  /// No description provided for @cameraAskNoMatch.
  ///
  /// In en, this message translates to:
  /// **'AI could not set the camera from this preview. You can still shoot with the current settings.'**
  String get cameraAskNoMatch;

  /// No description provided for @cameraAskDone.
  ///
  /// In en, this message translates to:
  /// **'Camera set by AI'**
  String get cameraAskDone;

  /// No description provided for @cameraMic.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get cameraMic;

  /// No description provided for @cameraListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get cameraListening;

  /// No description provided for @cameraVoiceUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Voice commands are not available on this iPhone for this language.'**
  String get cameraVoiceUnsupported;

  /// No description provided for @cameraVoiceVideo.
  ///
  /// In en, this message translates to:
  /// **'Voice commands work in photo mode.'**
  String get cameraVoiceVideo;

  /// No description provided for @cameraVoiceDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow speech recognition in Settings to use voice.'**
  String get cameraVoiceDenied;

  /// No description provided for @cameraVoiceFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not hear you. Try again.'**
  String get cameraVoiceFailed;

  /// No description provided for @cameraCommandDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get cameraCommandDone;

  /// No description provided for @cameraCommandNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not possible right now'**
  String get cameraCommandNotNow;

  /// No description provided for @cameraSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get cameraSend;

  /// No description provided for @aiSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'AI camera assistant'**
  String get aiSectionTitle;

  /// No description provided for @aiSectionBody.
  ///
  /// In en, this message translates to:
  /// **'Choose Apple or Gemini in the camera, then send one preview frame with an optional request. AI suggests camera settings before you take a photo or record video. Apple runs on this iPhone; Gemini sends the frame to Google through Firebase. No account or API key is needed in the app.'**
  String get aiSectionBody;

  /// No description provided for @aiEnable.
  ///
  /// In en, this message translates to:
  /// **'Use AI'**
  String get aiEnable;

  /// No description provided for @aiConsent.
  ///
  /// In en, this message translates to:
  /// **'I understand that the text I type or say, and what my camera can do, is sent to the provider below. Photos and videos are never sent.'**
  String get aiConsent;

  /// No description provided for @aiBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'Service address (https)'**
  String get aiBaseUrl;

  /// No description provided for @aiModel.
  ///
  /// In en, this message translates to:
  /// **'Model name'**
  String get aiModel;

  /// No description provided for @aiKey.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get aiKey;

  /// No description provided for @aiSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get aiSave;

  /// No description provided for @aiSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get aiSaved;

  /// No description provided for @aiTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get aiTest;

  /// No description provided for @aiTestOk.
  ///
  /// In en, this message translates to:
  /// **'AI answered. It works.'**
  String get aiTestOk;

  /// No description provided for @aiErrUrl.
  ///
  /// In en, this message translates to:
  /// **'The address must start with https://'**
  String get aiErrUrl;

  /// No description provided for @aiErrKey.
  ///
  /// In en, this message translates to:
  /// **'The key was rejected.'**
  String get aiErrKey;

  /// No description provided for @aiErrNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection to the service.'**
  String get aiErrNetwork;

  /// No description provided for @aiErrTimeout.
  ///
  /// In en, this message translates to:
  /// **'The service took too long to answer.'**
  String get aiErrTimeout;

  /// No description provided for @aiErrFormat.
  ///
  /// In en, this message translates to:
  /// **'The answer was not in the expected format. Check the model name.'**
  String get aiErrFormat;

  /// No description provided for @aiErrOther.
  ///
  /// In en, this message translates to:
  /// **'The service returned an error.'**
  String get aiErrOther;

  /// No description provided for @aiErrIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Fill in the model name and the key first.'**
  String get aiErrIncomplete;

  /// No description provided for @sceneSources.
  ///
  /// In en, this message translates to:
  /// **'Where these settings come from'**
  String get sceneSources;

  /// No description provided for @sourcesAppChoices.
  ///
  /// In en, this message translates to:
  /// **'Chosen by the app'**
  String get sourcesAppChoices;

  /// No description provided for @stackCancelled.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get stackCancelled;

  /// No description provided for @cameraEnhanceShot.
  ///
  /// In en, this message translates to:
  /// **'Enhance'**
  String get cameraEnhanceShot;

  /// No description provided for @sceneStarTrails.
  ///
  /// In en, this message translates to:
  /// **'Star trails'**
  String get sceneStarTrails;

  /// No description provided for @cameraSuggestTap.
  ///
  /// In en, this message translates to:
  /// **'tap to set up'**
  String get cameraSuggestTap;

  /// No description provided for @aiProviderApple.
  ///
  /// In en, this message translates to:
  /// **'Apple Intelligence (on this iPhone, no key)'**
  String get aiProviderApple;

  /// No description provided for @aiProviderAppleShort.
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get aiProviderAppleShort;

  /// No description provided for @aiProviderGemini.
  ///
  /// In en, this message translates to:
  /// **'Gemini'**
  String get aiProviderGemini;

  /// No description provided for @aiProviderSelect.
  ///
  /// In en, this message translates to:
  /// **'Choose AI provider'**
  String get aiProviderSelect;

  /// No description provided for @aiProviderOwn.
  ///
  /// In en, this message translates to:
  /// **'My own AI service (key)'**
  String get aiProviderOwn;

  /// No description provided for @aiAppleReady.
  ///
  /// In en, this message translates to:
  /// **'Ready on this iPhone. No key and no account; nothing leaves the phone.'**
  String get aiAppleReady;

  /// No description provided for @aiAppleChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking Apple Intelligence…'**
  String get aiAppleChecking;

  /// No description provided for @aiAppleNotEligible.
  ///
  /// In en, this message translates to:
  /// **'This iPhone does not support Apple Intelligence.'**
  String get aiAppleNotEligible;

  /// No description provided for @aiAppleNotEnabled.
  ///
  /// In en, this message translates to:
  /// **'Apple Intelligence is off. Turn it on in the iPhone Settings.'**
  String get aiAppleNotEnabled;

  /// No description provided for @aiAppleNotReady.
  ///
  /// In en, this message translates to:
  /// **'The Apple model is still getting ready. Try again later.'**
  String get aiAppleNotReady;

  /// No description provided for @aiAppleOsOld.
  ///
  /// In en, this message translates to:
  /// **'Image analysis needs iOS 27 or later.'**
  String get aiAppleOsOld;

  /// No description provided for @aiAppleOther.
  ///
  /// In en, this message translates to:
  /// **'Apple Intelligence is not available right now.'**
  String get aiAppleOther;

  /// No description provided for @aiAppleLanguages.
  ///
  /// In en, this message translates to:
  /// **'Apple Intelligence availability depends on your iPhone and language.'**
  String get aiAppleLanguages;

  /// No description provided for @aiPasteKey.
  ///
  /// In en, this message translates to:
  /// **'Paste key'**
  String get aiPasteKey;

  /// No description provided for @aiPickModel.
  ///
  /// In en, this message translates to:
  /// **'Choose a model from the list'**
  String get aiPickModel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'th'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'th':
      return AppLocalizationsTh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
