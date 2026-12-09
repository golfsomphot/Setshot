import AVFoundation
import CoreImage
import CoreMotion
import Photos
import UIKit

private enum SceneCameraMode: String, CaseIterable {
    case automatic, concert, nightSky, starTrails, moon, sunset, fireworks, sports
}

private enum CaptureKind: String {
    case video, photo
}

private enum ScenePhotoFormat: String {
    case standard, raw, proRaw, highRes
}

private enum FlashChoice: String {
    case off, auto, on
}

/// Scene presets and where their numbers come from, read once from scene_guides.json.
/// If the file cannot be read only the automatic scene is offered.
private let sceneGuides: [String: SceneGuide] = {
    let bundle = Bundle(for: SceneCameraViewController.self)
    guard let path = bundle.path(forResource: "video_enhancer_native_scenes", ofType: "bundle"),
          let resources = Bundle(path: path),
          let file = resources.url(forResource: "scene_guides", withExtension: "json"),
          let data = try? Data(contentsOf: file) else {
        NSLog("[SceneCamera] scene_guides.json missing: only the automatic scene is available")
        return [:]
    }
    return SceneGuides.parse(data)
}()

private extension SceneCameraMode {
    /// Automatic plus every scene the guide data enables.
    static var available: [SceneCameraMode] {
        allCases.filter { $0 == .automatic || sceneGuides[$0.rawValue]?.enabled == true }
    }

    /// nil = fully automatic.
    func settings(for kind: CaptureKind) -> SceneSettings? {
        sceneGuides[rawValue]?.settings(video: kind == .video)
    }
}

/// Round button with a 48 pt touch area around the drawn circle.
private final class RoundButton: UIButton {
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: -4, dy: -4).contains(point)
    }
}

/// iOS-Camera-style shutter: white ring; white disc (photo), red disc (video), red square (recording).
private final class ShutterButton: UIControl {
    private let disc = UIView()
    private var video = false
    private var recording = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.borderColor = UIColor.white.cgColor
        layer.borderWidth = 4
        disc.isUserInteractionEnabled = false
        addSubview(disc)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override var isEnabled: Bool {
        didSet { alpha = isEnabled ? 1 : 0.4 }
    }

    override var isHighlighted: Bool {
        didSet { disc.alpha = isHighlighted ? 0.7 : 1 }
    }

    func apply(video: Bool, recording: Bool) {
        self.video = video
        self.recording = recording
        UIView.animate(withDuration: 0.2) {
            self.setNeedsLayout()
            self.layoutIfNeeded()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.width / 2
        let side: CGFloat = recording ? 30 : bounds.width - 14
        disc.frame = CGRect(x: (bounds.width - side) / 2, y: (bounds.height - side) / 2, width: side, height: side)
        disc.layer.cornerRadius = recording ? 8 : side / 2
        disc.backgroundColor = video ? UIColor(red: 1, green: 0.23, blue: 0.19, alpha: 1) : .white
    }
}

/// Camera page modelled on the iOS Camera app: VIDEO / PHOTO, zoom buttons, shutter,
/// flip. Our addition is the scene menu (Auto / Concert / Night sky) that sets exposure,
/// white balance and focus for the chosen kind so nothing has to be tuned by hand.
final class SceneCameraViewController: UIViewController, UIGestureRecognizerDelegate, AVCaptureFileOutputRecordingDelegate, UITextFieldDelegate, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let labels: [String: String]
    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "cliplift.scene-camera")
    private let photoOutput = AVCapturePhotoOutput()
    private let movieOutput = AVCaptureMovieFileOutput()
    private let previewLayer = AVCaptureVideoPreviewLayer()
    private var videoInput: AVCaptureDeviceInput?
    private var audioInput: AVCaptureDeviceInput?
    private var kind = CaptureKind.photo
    private var mode = SceneCameraMode.automatic
    private var zoomBase: CGFloat = 1
    private var ultraWideDisplayZoom: CGFloat = 0.5
    private var teleDisplayZoom: CGFloat?
    private var zoomStops: [CGFloat] = [1]
    private var zoomRange: ClosedRange<CGFloat> = 1...1
    private var currentZoom: CGFloat = 1
    private var pinchStart: CGFloat = 1
    private var position = AVCaptureDevice.Position.back
    private var isCapturing = false
    private var recordingPending = false
    private var isRecording = false
    private var recordingStart = Date()
    private var recordTimer: Timer?
    private var photoFormat = ScenePhotoFormat.standard
    private var availableFormats = ["standard"]
    private var rawAvailable = false
    private var proRawAvailable = false
    private var highResMegapixels: Int?
    private var largestPhotoDimensions: CMVideoDimensions?
    private var videoPreset = AVCaptureSession.Preset.hd1920x1080
    private var supports4K = false
    private var flashMode = FlashChoice.off
    private var flashAvailable = false
    private var customSceneName: String?
    private var longExposure = false
    private var captureDelegate: AVCapturePhotoCaptureDelegate?
    private var observers: [NSObjectProtocol] = []
    private var toastTask: DispatchWorkItem?

    private let stateLock = NSLock()
    private var configuredValue = false
    private var closedValue = false
    private var activeValue = true
    private var blocked = false
    private var configured: Bool {
        get { locked { configuredValue } }
        set { locked { configuredValue = newValue } }
    }
    private var closed: Bool {
        get { locked { closedValue } }
        set { locked { closedValue = newValue } }
    }
    private var active: Bool {
        get { locked { activeValue } }
        set { locked { activeValue = newValue } }
    }

    private let bottomPanel = UIView()
    private let statusLabel = UILabel()
    private let recordingLabel = UILabel()
    private let tripodLabel = UILabel()
    private let toastLabel = UILabel()
    private let shutterButton = ShutterButton()
    private let formatButton = RoundButton(type: .system)
    private let flipButton = RoundButton(type: .system)
    private let sceneButton = UIButton(type: .system)
    private let flashButton = UIButton(type: .system)
    private let aiBar = UIView()
    private let aiField = UITextField()
    private let micButton = RoundButton(type: .system)
    private let sendButton = RoundButton(type: .system)
    private let aiSpinner = UIActivityIndicatorView(style: .medium)
    private let speech = SpeechListener()
    private var aiMode = false
    private var aiBusy = false
    private var listening = false
    private var micUsable = false
    private var customSettings: SceneSettings?
    private var lastRejection: String?
    private var stackFrames: Int?
    private let frameOutput = AVCaptureVideoDataOutput()
    private let frameQueue = DispatchQueue(label: "cliplift.scene-camera.frames")
    private let motion = CMMotionManager()
    private var elevationValue = 0.0
    private var lastFrameCheck = Date.distantPast
    private var suggestionVotes = 0
    private var suggestedScene: String?
    private var lastSuggestion = (scene: "", at: Date.distantPast)
    private let suggestButton = UIButton(type: .system)
    private var suggestHide: DispatchWorkItem?
    private let coachCard = UIView()
    private let coachTitle = UILabel()
    private let coachValues = UILabel()
    private let coachWhy = UILabel()
    private let coachSourcesButton = UIButton(type: .system)
    private let coachClose = RoundButton(type: .system)
    private let enhanceButton = UIButton(type: .system)
    private var coachHide: DispatchWorkItem?
    private var enhanceHide: DispatchWorkItem?
    private var lastShotPath: String?

    /// Set by the platform view: the user chose "enhance" for a clip just recorded.
    var shotHandler: ((String, String) -> Void)?
    private var stackBlendMode = "sum"
    private var stacking = false
    private var stackCancelled = false
    private let stackQueue = DispatchQueue(label: "cliplift.scene-camera.stack")

    /// Set by the platform view: asks Flutter (keyword rules now, an AI model later) for settings.
    var adviseHandler: ((String, [String: Any], @escaping ([String: Any]?) -> Void) -> Void)?
    private let kindRow = UIStackView()
    private let lensRow = UIStackView()
    private let blockedLabel = UILabel()
    private let settingsButton = UIButton(type: .system)

    init(labels: [String: String]) {
        self.labels = labels
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func viewDidLoad() {
        super.viewDidLoad()
        buildInterface()
        observeAppLifecycle()
        requestCameraAccess()
    }

    deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutPreview()
    }

    /// Photo shows the full 4:3 frame the photo will have; video fills the screen.
    private func layoutPreview() {
        let size = view.bounds.size
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if kind == .photo && size.height > size.width {
            previewLayer.frame = CGRect(x: 0, y: view.safeAreaInsets.top + 8, width: size.width, height: size.width * 4 / 3)
        } else {
            previewLayer.frame = view.bounds
        }
        CATransaction.commit()
        updatePreviewOrientation()
    }

    private func updatePreviewOrientation() {
        if let connection = previewLayer.connection, connection.isVideoOrientationSupported {
            connection.videoOrientation = currentVideoOrientation()
        }
    }

    /// The camera lives inside a rotating Flutter view: keep preview and saved media upright.
    private func currentVideoOrientation() -> AVCaptureVideoOrientation {
        let interface = view.window?.windowScene?.interfaceOrientation ?? .portrait
        return AVCaptureVideoOrientation(rawValue: interface.rawValue) ?? .portrait
    }

    // ── Flutter-facing lifecycle ──

    /// Called by Flutter when the camera page becomes visible / hidden (pager swipe, route on top).
    func setActive(_ value: Bool) {
        active = value
        if value {
            startMotion()
            updatePreviewOrientation()
            recoverIfNeeded()
        } else if stacking {
            stopMotion()
            stackCancelled = true
        } else if listening {
            speech.stop()
        } else if isRecording || recordingPending {
            stopMotion()
            // Finish and save the clip first; recordingDidFinish stops the session afterwards.
            stopRecordingIfNeeded()
            return
        } else if isCapturing {
            refreshShutter()
            return
        }
        if !value { stopMotion() }
        sessionQueue.async {
            guard !self.closed else { return }
            if value {
                if self.configured && !self.session.isRunning { self.session.startRunning() }
            } else if self.session.isRunning {
                self.session.stopRunning()
            }
            DispatchQueue.main.async {
                if value && self.configured && self.session.isRunning { self.hideBlocked() }
                self.refreshShutter()
            }
        }
    }

    /// Called when the Flutter page is disposed.
    func dispose() {
        closed = true
        speech.stop()
        stopMotion()
        toastTask?.cancel()
        recordTimer?.invalidate()
        if movieOutput.isRecording { movieOutput.stopRecording() }
        sessionQueue.async {
            if self.session.isRunning && !self.movieOutput.isRecording { self.session.stopRunning() }
        }
    }

    /// Not set up yet (permission was missing or the camera was busy): try again.
    private func recoverIfNeeded() {
        guard !configured, !closed else { return }
        requestCameraAccess()
    }

    private func locked<T>(_ body: () -> T) -> T {
        stateLock.lock()
        defer { stateLock.unlock() }
        return body()
    }

    private func label(_ key: String) -> String { labels[key] ?? key }

    /// The one place that decides whether the shutter can be pressed (main thread).
    private func refreshShutter() {
        shutterButton.isEnabled = active && !blocked && (stacking || (!isCapturing && !recordingPending)) && session.isRunning
        let idle = !isRecording && !isCapturing && !recordingPending
        for item in kindRow.arrangedSubviews { (item as? UIButton)?.isEnabled = idle }
        lensRow.isUserInteractionEnabled = idle
        flipButton.isEnabled = idle
        formatButton.isEnabled = idle
        sceneButton.isEnabled = idle
        flashButton.isEnabled = idle || isRecording
    }

    // ── Interface ──

    private func buildInterface() {
        view.backgroundColor = .black
        previewLayer.videoGravity = .resizeAspect
        previewLayer.session = session
        view.layer.insertSublayer(previewLayer, at: 0)

        let focusTap = UITapGestureRecognizer(target: self, action: #selector(tapToFocus(_:)))
        focusTap.cancelsTouchesInView = false
        focusTap.delegate = self
        view.addGestureRecognizer(focusTap)

        recordingLabel.textColor = .white
        recordingLabel.font = .monospacedDigitSystemFont(ofSize: 15, weight: .semibold)
        recordingLabel.textAlignment = .center
        recordingLabel.text = "00:00"
        recordingLabel.backgroundColor = UIColor(red: 1, green: 0.23, blue: 0.19, alpha: 1)
        recordingLabel.layer.cornerRadius = 12
        recordingLabel.layer.masksToBounds = true
        recordingLabel.isHidden = true
        recordingLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(recordingLabel)

        statusLabel.textColor = UIColor.cameraAccent
        statusLabel.font = .monospacedSystemFont(ofSize: 12, weight: .bold)
        statusLabel.numberOfLines = 2
        statusLabel.textAlignment = .center
        statusLabel.backgroundColor = UIColor(white: 0.08, alpha: 0.85)
        statusLabel.layer.cornerRadius = 14
        statusLabel.layer.borderWidth = 1
        statusLabel.layer.borderColor = UIColor.cameraAccent.withAlphaComponent(0.45).cgColor
        statusLabel.layer.masksToBounds = true
        statusLabel.isHidden = true
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)

        tripodLabel.text = label("tripod")
        tripodLabel.textColor = .white
        tripodLabel.textAlignment = .center
        tripodLabel.font = .systemFont(ofSize: 13, weight: .medium)
        tripodLabel.numberOfLines = 2
        tripodLabel.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        tripodLabel.layer.cornerRadius = 10
        tripodLabel.layer.masksToBounds = true
        tripodLabel.isHidden = true
        tripodLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tripodLabel)

        bottomPanel.backgroundColor = .black
        bottomPanel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bottomPanel)

        kindRow.axis = .horizontal
        kindRow.alignment = .center
        kindRow.spacing = 8
        kindRow.translatesAutoresizingMaskIntoConstraints = false
        for (index, value) in [CaptureKind.video, CaptureKind.photo].enumerated() {
            let button = UIButton(type: .system)
            button.tag = index
            button.setTitle(label(value.rawValue).uppercased(), for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
            button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
            button.heightAnchor.constraint(equalToConstant: 44).isActive = true
            button.addTarget(self, action: #selector(selectKind(_:)), for: .touchUpInside)
            kindRow.addArrangedSubview(button)
        }
        let aiButton = UIButton(type: .system)
        aiButton.tag = 2
        aiButton.setTitle(label("aiMode"), for: .normal)
        aiButton.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        aiButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        aiButton.heightAnchor.constraint(equalToConstant: 44).isActive = true
        aiButton.addTarget(self, action: #selector(selectKind(_:)), for: .touchUpInside)
        aiButton.accessibilityLabel = label("aiModeA11y")
        kindRow.addArrangedSubview(aiButton)
        bottomPanel.addSubview(kindRow)

        shutterButton.accessibilityLabel = label("shutter")
        shutterButton.isEnabled = false
        shutterButton.addTarget(self, action: #selector(shutterTapped), for: .touchUpInside)
        shutterButton.translatesAutoresizingMaskIntoConstraints = false
        bottomPanel.addSubview(shutterButton)

        styleCircle(formatButton)
        formatButton.accessibilityLabel = label("format")
        formatButton.showsMenuAsPrimaryAction = true
        bottomPanel.addSubview(formatButton)

        styleCircle(flipButton)
        flipButton.setImage(UIImage(systemName: "arrow.triangle.2.circlepath.camera"), for: .normal)
        flipButton.accessibilityLabel = label("flip")
        flipButton.addTarget(self, action: #selector(flipCamera), for: .touchUpInside)
        bottomPanel.addSubview(flipButton)

        lensRow.axis = .horizontal
        lensRow.alignment = .center
        lensRow.spacing = 10
        lensRow.translatesAutoresizingMaskIntoConstraints = false
        bottomPanel.addSubview(lensRow)
        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched(_:)))
        view.addGestureRecognizer(pinch)

        var sceneConfiguration = UIButton.Configuration.plain()
        sceneConfiguration.image = UIImage(systemName: "camera.filters")
        sceneConfiguration.imagePadding = 6
        sceneConfiguration.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
        sceneButton.configuration = sceneConfiguration
        sceneButton.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        sceneButton.layer.cornerRadius = 16
        sceneButton.showsMenuAsPrimaryAction = true
        sceneButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(sceneButton)

        var flashConfiguration = UIButton.Configuration.plain()
        flashConfiguration.baseForegroundColor = .white
        flashConfiguration.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 10, bottom: 6, trailing: 10)
        flashButton.configuration = flashConfiguration
        flashButton.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        flashButton.layer.cornerRadius = 16
        flashButton.accessibilityLabel = label("flash")
        flashButton.addTarget(self, action: #selector(cycleFlash), for: .touchUpInside)
        flashButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(flashButton)

        blockedLabel.textColor = .white
        blockedLabel.textAlignment = .center
        blockedLabel.font = .systemFont(ofSize: 16, weight: .medium)
        blockedLabel.numberOfLines = 0
        blockedLabel.isHidden = true
        blockedLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(blockedLabel)

        var settingsConfiguration = UIButton.Configuration.filled()
        settingsConfiguration.baseBackgroundColor = UIColor.cameraAccent
        settingsConfiguration.baseForegroundColor = UIColor.cameraAccentInk
        settingsConfiguration.cornerStyle = .capsule
        settingsConfiguration.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 24, bottom: 14, trailing: 24)
        settingsConfiguration.title = label("openSettings")
        settingsButton.configuration = settingsConfiguration
        settingsButton.isHidden = true
        settingsButton.addTarget(self, action: #selector(openAppSettings), for: .touchUpInside)
        settingsButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(settingsButton)

        toastLabel.textColor = .white
        toastLabel.textAlignment = .center
        toastLabel.font = .systemFont(ofSize: 14, weight: .medium)
        toastLabel.backgroundColor = UIColor.black.withAlphaComponent(0.75)
        toastLabel.layer.cornerRadius = 12
        toastLabel.layer.masksToBounds = true
        toastLabel.numberOfLines = 2
        toastLabel.alpha = 0
        toastLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toastLabel)

        aiBar.backgroundColor = UIColor(white: 0.12, alpha: 0.92)
        aiBar.layer.cornerRadius = 22
        aiBar.isHidden = true
        aiBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(aiBar)

        aiField.textColor = .white
        aiField.font = .systemFont(ofSize: 15)
        aiField.returnKeyType = .send
        aiField.autocorrectionType = .no
        aiField.delegate = self
        aiField.translatesAutoresizingMaskIntoConstraints = false
        aiBar.addSubview(aiField)

        styleCircle(micButton, size: 36)
        micButton.accessibilityLabel = label("mic")
        micButton.addTarget(self, action: #selector(toggleMic), for: .touchUpInside)
        aiBar.addSubview(micButton)

        styleCircle(sendButton, size: 36)
        sendButton.setImage(UIImage(systemName: "arrow.up"), for: .normal)
        sendButton.tintColor = UIColor.cameraAccentInk
        sendButton.backgroundColor = UIColor.cameraAccent
        sendButton.accessibilityLabel = label("send")
        sendButton.addTarget(self, action: #selector(submitTapped), for: .touchUpInside)
        aiBar.addSubview(sendButton)
        aiField.addTarget(self, action: #selector(aiTextChanged), for: .editingChanged)

        aiSpinner.color = .white
        aiSpinner.hidesWhenStopped = true
        aiSpinner.translatesAutoresizingMaskIntoConstraints = false
        aiBar.addSubview(aiSpinner)
        updateMicUI()

        NSLayoutConstraint.activate([
            aiBar.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 12),
            aiBar.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -12),
            aiBar.bottomAnchor.constraint(equalTo: bottomPanel.topAnchor, constant: -12),
            aiBar.heightAnchor.constraint(equalToConstant: 44),
            aiField.leadingAnchor.constraint(equalTo: aiBar.leadingAnchor, constant: 16),
            aiField.centerYAnchor.constraint(equalTo: aiBar.centerYAnchor),
            aiField.trailingAnchor.constraint(equalTo: micButton.leadingAnchor, constant: -8),
            micButton.trailingAnchor.constraint(equalTo: aiBar.trailingAnchor, constant: -4),
            sendButton.trailingAnchor.constraint(equalTo: aiBar.trailingAnchor, constant: -4),
            sendButton.centerYAnchor.constraint(equalTo: aiBar.centerYAnchor),
            micButton.centerYAnchor.constraint(equalTo: aiBar.centerYAnchor),
            aiSpinner.centerXAnchor.constraint(equalTo: micButton.centerXAnchor),
            aiSpinner.centerYAnchor.constraint(equalTo: micButton.centerYAnchor),
        ])

        // Coach card: what was set and why (shown after a scene or the AI sets the camera).
        coachCard.backgroundColor = UIColor(white: 0.1, alpha: 0.94)
        coachCard.layer.cornerRadius = 16
        coachCard.isHidden = true
        coachCard.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(coachCard)
        coachTitle.font = .systemFont(ofSize: 15, weight: .bold)
        coachTitle.textColor = .white
        coachValues.font = .monospacedSystemFont(ofSize: 12, weight: .semibold)
        coachValues.textColor = UIColor.cameraAccent
        coachValues.numberOfLines = 2
        coachWhy.font = .systemFont(ofSize: 13)
        coachWhy.textColor = UIColor(white: 1, alpha: 0.78)
        coachWhy.numberOfLines = 0
        coachSourcesButton.setTitle(label("sceneSources"), for: .normal)
        coachSourcesButton.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold)
        coachSourcesButton.tintColor = UIColor.cameraAccent
        coachSourcesButton.contentHorizontalAlignment = .leading
        coachSourcesButton.addTarget(self, action: #selector(coachSourcesTapped), for: .touchUpInside)
        let coachStack = UIStackView(arrangedSubviews: [coachTitle, coachValues, coachWhy, coachSourcesButton])
        coachStack.axis = .vertical
        coachStack.spacing = 6
        coachStack.translatesAutoresizingMaskIntoConstraints = false
        coachCard.addSubview(coachStack)
        styleCircle(coachClose, size: 32)
        coachClose.setImage(UIImage(systemName: "xmark"), for: .normal)
        coachClose.accessibilityLabel = label("close")
        coachClose.addTarget(self, action: #selector(hideCoach), for: .touchUpInside)
        coachCard.addSubview(coachClose)

        var enhanceConfiguration = UIButton.Configuration.filled()
        enhanceConfiguration.baseBackgroundColor = UIColor.cameraAccent
        enhanceConfiguration.baseForegroundColor = UIColor.cameraAccentInk
        enhanceConfiguration.cornerStyle = .capsule
        enhanceConfiguration.image = UIImage(systemName: "wand.and.stars")
        enhanceConfiguration.imagePadding = 6
        enhanceConfiguration.title = label("enhanceShot")
        enhanceConfiguration.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16)
        enhanceButton.configuration = enhanceConfiguration
        enhanceButton.isHidden = true
        enhanceButton.addTarget(self, action: #selector(enhanceTapped), for: .touchUpInside)

        var suggestConfiguration = UIButton.Configuration.filled()
        suggestConfiguration.baseBackgroundColor = UIColor(white: 0.1, alpha: 0.94)
        suggestConfiguration.baseForegroundColor = UIColor.cameraAccent
        suggestConfiguration.cornerStyle = .capsule
        suggestConfiguration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
        suggestButton.configuration = suggestConfiguration
        suggestButton.isHidden = true
        suggestButton.addTarget(self, action: #selector(suggestionTapped), for: .touchUpInside)
        suggestButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(suggestButton)
        enhanceButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(enhanceButton)

        NSLayoutConstraint.activate([
            coachCard.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 12),
            coachCard.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -12),
            coachCard.bottomAnchor.constraint(equalTo: aiBar.topAnchor, constant: -58),
            coachStack.topAnchor.constraint(equalTo: coachCard.topAnchor, constant: 12),
            coachStack.leadingAnchor.constraint(equalTo: coachCard.leadingAnchor, constant: 14),
            coachStack.trailingAnchor.constraint(equalTo: coachCard.trailingAnchor, constant: -48),
            coachStack.bottomAnchor.constraint(equalTo: coachCard.bottomAnchor, constant: -8),
            coachClose.topAnchor.constraint(equalTo: coachCard.topAnchor, constant: 6),
            coachClose.trailingAnchor.constraint(equalTo: coachCard.trailingAnchor, constant: -6),
            enhanceButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            enhanceButton.bottomAnchor.constraint(equalTo: aiBar.topAnchor, constant: -58),
            suggestButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            suggestButton.bottomAnchor.constraint(equalTo: sceneButton.topAnchor, constant: -10),
        ])
        NSLayoutConstraint.activate([
            recordingLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            recordingLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            recordingLabel.widthAnchor.constraint(equalToConstant: 72),
            recordingLabel.heightAnchor.constraint(equalToConstant: 28),
            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 46),
            statusLabel.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -32),
            statusLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 28),
            bottomPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottomPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomPanel.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bottomPanel.topAnchor.constraint(equalTo: lensRow.topAnchor, constant: -6),
            kindRow.centerXAnchor.constraint(equalTo: bottomPanel.centerXAnchor),
            kindRow.bottomAnchor.constraint(equalTo: shutterButton.topAnchor, constant: -6),
            shutterButton.centerXAnchor.constraint(equalTo: bottomPanel.centerXAnchor),
            shutterButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            shutterButton.widthAnchor.constraint(equalToConstant: 72),
            shutterButton.heightAnchor.constraint(equalToConstant: 72),
            formatButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 28),
            formatButton.centerYAnchor.constraint(equalTo: shutterButton.centerYAnchor),
            formatButton.widthAnchor.constraint(equalToConstant: 44),
            formatButton.heightAnchor.constraint(equalToConstant: 44),
            flipButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -28),
            flipButton.centerYAnchor.constraint(equalTo: shutterButton.centerYAnchor),
            flipButton.widthAnchor.constraint(equalToConstant: 44),
            flipButton.heightAnchor.constraint(equalToConstant: 44),
            lensRow.centerXAnchor.constraint(equalTo: bottomPanel.centerXAnchor),
            lensRow.bottomAnchor.constraint(equalTo: kindRow.topAnchor, constant: -6),
            lensRow.heightAnchor.constraint(equalToConstant: 40),
            sceneButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            sceneButton.bottomAnchor.constraint(equalTo: bottomPanel.topAnchor, constant: -12),
            sceneButton.heightAnchor.constraint(equalToConstant: 32),
            flashButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            flashButton.bottomAnchor.constraint(equalTo: bottomPanel.topAnchor, constant: -12),
            flashButton.widthAnchor.constraint(equalToConstant: 44),
            flashButton.heightAnchor.constraint(equalToConstant: 32),
            tripodLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            tripodLabel.bottomAnchor.constraint(equalTo: aiBar.topAnchor, constant: -10),
            tripodLabel.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -32),
            blockedLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            blockedLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -40),
            blockedLabel.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -48),
            settingsButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            settingsButton.topAnchor.constraint(equalTo: blockedLabel.bottomAnchor, constant: 20),
            settingsButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 48),
            toastLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            toastLabel.bottomAnchor.constraint(equalTo: aiBar.topAnchor, constant: -10),
            toastLabel.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -40),
            toastLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 36),
        ])
        updateKindUI()
        updateSceneMenu()
        updateFormatButton()
        updateLensButtons()
        updateFlashButton()
    }

    private func styleCircle(_ button: UIButton, size: CGFloat = 44) {
        button.tintColor = .white
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = UIColor.white.withAlphaComponent(0.16)
        button.layer.cornerRadius = size / 2
        button.translatesAutoresizingMaskIntoConstraints = false
        if size != 44 {
            button.widthAnchor.constraint(equalToConstant: size).isActive = true
            button.heightAnchor.constraint(equalToConstant: size).isActive = true
        }
    }

    /// Back: the multi-lens camera when the phone has one (continuous zoom across lenses in Auto mode).
    private func virtualBackDevice() -> AVCaptureDevice? {
        let types: [AVCaptureDevice.DeviceType] = [.builtInTripleCamera, .builtInDualWideCamera, .builtInDualCamera, .builtInWideAngleCamera]
        for type in types {
            if let device = AVCaptureDevice.default(type, for: .video, position: .back) { return device }
        }
        return nil
    }

    private func captureDevice(for position: AVCaptureDevice.Position) -> AVCaptureDevice? {
        if position == .front { return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) }
        return virtualBackDevice()
    }

    /// Virtual multi-camera devices on iPhone Pro do not support `.custom` shutter/ISO, locked lens position,
    /// or custom Kelvin white balance gains. When a manual scene or AI preset is active on the back camera,
    /// switch to the matching physical lens so all hardware controls actually lock onto the sensor.
    private func preferredBackDevice(manual: Bool, displayZoom: CGFloat) -> AVCaptureDevice? {
        if !manual { return virtualBackDevice() }
        if displayZoom < 0.95,
           let ultra = AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) {
            return ultra
        }
        if let teleStart = teleDisplayZoom, displayZoom >= teleStart - 0.05,
           let tele = AVCaptureDevice.default(.builtInTelephotoCamera, for: .video, position: .back) {
            return tele
        }
        return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) ?? virtualBackDevice()
    }

    private func rawPerDisplayZoom(for device: AVCaptureDevice) -> CGFloat {
        switch device.deviceType {
        case .builtInTripleCamera, .builtInDualWideCamera:
            let first = device.virtualDeviceSwitchOverVideoZoomFactors.first.map { CGFloat(truncating: $0) } ?? 1
            return device.constituentDevices.contains { $0.deviceType == .builtInUltraWideCamera } ? first : 1
        case .builtInUltraWideCamera:
            return ultraWideDisplayZoom > 0 ? (1.0 / ultraWideDisplayZoom) : 2.0
        case .builtInTelephotoCamera:
            if let tele = teleDisplayZoom, tele > 0 { return 1.0 / tele }
            return 0.25
        default:
            return 1.0
        }
    }

    /// Ensures `videoInput` uses the right physical or virtual back camera on `sessionQueue`.
    private func ensureBackInput(manual: Bool, displayZoom: CGFloat, kind selectedKind: CaptureKind) {
        guard position == .back, let target = preferredBackDevice(manual: manual, displayZoom: displayZoom) else { return }
        if videoInput?.device.uniqueID != target.uniqueID {
            guard let nextInput = try? AVCaptureDeviceInput(device: target), let previous = videoInput else { return }
            session.beginConfiguration()
            session.removeInput(previous)
            if session.canAddInput(nextInput) {
                session.addInput(nextInput)
                videoInput = nextInput
                if selectedKind == .photo { photoOutput.isAppleProRAWEnabled = photoOutput.isAppleProRAWSupported }
                session.commitConfiguration()
                zoomBase = rawPerDisplayZoom(for: target)
                refreshAvailableFormats(for: selectedKind)
            } else {
                session.addInput(previous)
                session.commitConfiguration()
            }
        }
        if let activeDevice = videoInput?.device {
            zoomBase = rawPerDisplayZoom(for: activeDevice)
            let factor = min(max(displayZoom * zoomBase, activeDevice.minAvailableVideoZoomFactor), activeDevice.maxAvailableVideoZoomFactor)
            do {
                try activeDevice.lockForConfiguration()
                defer { activeDevice.unlockForConfiguration() }
                shielded("zoom") {
                    activeDevice.cancelVideoZoomRamp()
                    activeDevice.videoZoomFactor = factor
                }
            } catch {}
        }
    }

    /// Zoom stops shown to the user: 1× is the main camera. On a multi-lens camera the raw
    /// zoom factor 1.0 is the ultra wide, so the main camera sits at the first switch-over factor.
    private func setupZoom(_ device: AVCaptureDevice) -> (base: CGFloat, stops: [CGFloat], range: ClosedRange<CGFloat>) {
        let switches = device.virtualDeviceSwitchOverVideoZoomFactors.map { CGFloat(truncating: $0) }
        let hasUltraWide = device.constituentDevices.contains { $0.deviceType == .builtInUltraWideCamera }
        let hasTele = device.constituentDevices.contains { $0.deviceType == .builtInTelephotoCamera }
        let base: CGFloat = hasUltraWide ? (switches.first ?? 1) : 1
        if device.position == .back {
            ultraWideDisplayZoom = hasUltraWide ? (1 / base) : 1
            let teleSwitches = hasUltraWide ? Array(switches.dropFirst()) : switches
            teleDisplayZoom = (hasTele && !teleSwitches.isEmpty) ? (teleSwitches.last! / base) : nil
        }
        let maxDisplay = min(device.maxAvailableVideoZoomFactor / base, 10)
        var stops: [CGFloat] = []
        if hasUltraWide { stops.append(1 / base) }
        stops.append(1)
        for factor in (hasUltraWide ? Array(switches.dropFirst()) : switches) { stops.append(factor / base) }
        for crop: CGFloat in [2, 8] where maxDisplay >= crop && !stops.contains(where: { abs($0 - crop) < 0.3 }) {
            stops.append(crop)
        }
        stops = stops.filter { $0 <= maxDisplay + 0.01 }.sorted()
        do {
            try device.lockForConfiguration()
            shielded("zoom") {
                device.videoZoomFactor = min(max(base, device.minAvailableVideoZoomFactor), device.maxAvailableVideoZoomFactor)
            }
            device.unlockForConfiguration()
        } catch {}
        return (base, stops, (hasUltraWide ? 1 / base : 1)...max(maxDisplay, 1))
    }

    private func useZoom(_ zoom: (base: CGFloat, stops: [CGFloat], range: ClosedRange<CGFloat>)) {
        zoomBase = zoom.base
        zoomStops = zoom.stops
        zoomRange = zoom.range
        currentZoom = 1
        rebuildZoomButtons()
    }

    private func zoomText(_ value: CGFloat) -> String {
        value == value.rounded() ? "\(Int(value))" : String(format: "%.1f", Double(value))
    }

    private func rebuildZoomButtons() {
        for item in lensRow.arrangedSubviews {
            lensRow.removeArrangedSubview(item)
            item.removeFromSuperview()
        }
        for (index, stop) in zoomStops.enumerated() {
            let button = RoundButton(type: .system)
            styleCircle(button, size: 40)
            button.tag = index
            button.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold)
            button.accessibilityLabel = zoomText(stop) + "×"
            button.addTarget(self, action: #selector(selectZoom(_:)), for: .touchUpInside)
            lensRow.addArrangedSubview(button)
        }
        updateLensButtons()
    }

    private func updateKindUI() {
        for case let button as UIButton in kindRow.arrangedSubviews {
            let selected: Bool
            switch button.tag {
            case 0: selected = !aiMode && kind == .video
            case 1: selected = !aiMode && kind == .photo
            default: selected = aiMode
            }
            button.setTitleColor(selected ? UIColor.cameraAccent : .white, for: .normal)
            button.setTitleColor(selected ? UIColor.cameraAccent : .white, for: .disabled)
        }
        aiBar.isHidden = !aiMode
        sceneButton.isHidden = aiMode
        shutterButton.apply(video: kind == .video, recording: isRecording)
        shutterButton.accessibilityLabel = label(kind == .video ? (isRecording ? "stopRecording" : "record") : "shutter")
        updateFormatButton()
        updateFlashButton()
        bottomPanel.backgroundColor = kind == .photo ? .black : UIColor.black.withAlphaComponent(0.35)
        updateTripodHint()
        layoutPreview()
    }

    /// The stop closest to the current zoom is highlighted and shows the exact value, like iOS.
    private func updateLensButtons() {
        lensRow.isHidden = position == .front || zoomStops.count < 2
        let nearest = zoomStops.indices.min { abs(zoomStops[$0] - currentZoom) < abs(zoomStops[$1] - currentZoom) } ?? 0
        for case let button as UIButton in lensRow.arrangedSubviews {
            let selected = button.tag == nearest
            button.setTitle(selected ? zoomText(currentZoom) + "×" : zoomText(zoomStops[button.tag]), for: .normal)
            button.setTitleColor(selected ? UIColor.cameraAccentInk : .white, for: .normal)
            button.backgroundColor = selected ? UIColor.cameraAccent : UIColor(white: 0.15, alpha: 0.9)
        }
    }

    private func updateSceneMenu() {
        var configuration = sceneButton.configuration ?? UIButton.Configuration.plain()
        var title = AttributedString(customSceneName ?? label(mode.rawValue))
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        configuration.attributedTitle = title
        configuration.baseForegroundColor = mode == .automatic && customSceneName == nil ? .white : UIColor.cameraAccent
        sceneButton.configuration = configuration
        sceneButton.accessibilityLabel = label("scene")
        let scenes = UIMenu(title: label("scene"), options: .displayInline, children: SceneCameraMode.available.map { value in
            UIAction(title: label(value.rawValue), state: value == mode ? .on : .off) { [weak self] _ in
                self?.selectScene(value)
            }
        })
        var children: [UIMenuElement] = [scenes]
        if customSceneName == nil, sceneGuides[mode.rawValue] != nil {
            children.append(UIAction(title: label("sceneSources"), image: UIImage(systemName: "info.circle")) { [weak self] _ in
                self?.showSources()
            })
        }
        sceneButton.menu = UIMenu(children: children)
    }

    /// Where the current scene's numbers come from: each source with its quote, then what the app chose itself.
    private func showSources() {
        guard let guide = sceneGuides[mode.rawValue], presentedViewController == nil else { return }
        var lines = guide.sources.map { "• \($0.title)\n\"\($0.quote)\"\n\($0.url)" }
        if !guide.appChoices.isEmpty {
            lines.append(label("sourcesAppChoices") + ":\n" + guide.appChoices.map { "– \($0)" }.joined(separator: "\n"))
        }
        let alert = UIAlertController(title: label(mode.rawValue), message: lines.joined(separator: "\n\n"), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: label("ok"), style: .default))
        present(alert, animated: true)
    }

    private func formatTitle(_ format: ScenePhotoFormat) -> String {
        guard format == .highRes, let megapixels = highResMegapixels else { return label(format.rawValue) }
        return "\(label("highRes")) · \(megapixels)MP"
    }

    /// Photo: file format (RAW, ProRAW, full resolution). Video: 1080p or 4K.
    private func updateFormatButton() {
        formatButton.titleLabel?.font = .systemFont(ofSize: 11, weight: .bold)
        if kind == .video {
            let is4K = videoPreset == .hd4K3840x2160
            formatButton.setImage(nil, for: .normal)
            formatButton.setTitle(is4K ? "4K" : "HD", for: .normal)
            formatButton.setTitleColor(is4K ? UIColor.cameraAccent : .white, for: .normal)
            var choices: [(String, AVCaptureSession.Preset)] = [("1080p", .hd1920x1080)]
            if supports4K { choices.append(("4K", .hd4K3840x2160)) }
            formatButton.menu = UIMenu(children: choices.map { choice in
                UIAction(title: choice.0, state: choice.1 == videoPreset ? .on : .off) { [weak self] _ in
                    self?.choose(videoPreset: choice.1)
                }
            })
            return
        }
        if photoFormat == .raw && !rawAvailable || photoFormat == .proRaw && !proRawAvailable
            || photoFormat == .highRes && highResMegapixels == nil {
            photoFormat = .standard
        }
        let choices: [ScenePhotoFormat] = [.standard]
            + (rawAvailable ? [.raw] : [])
            + (proRawAvailable ? [.proRaw] : [])
            + (highResMegapixels != nil ? [.highRes] : [])
        availableFormats = choices.map { $0.rawValue }
        switch photoFormat {
        case .standard: formatButton.setTitle("", for: .normal)
        case .raw: formatButton.setTitle("RAW", for: .normal)
        case .proRaw: formatButton.setTitle("PRO", for: .normal)
        case .highRes: formatButton.setTitle("\(highResMegapixels ?? 0)MP", for: .normal)
        }
        formatButton.setImage(photoFormat == .standard ? UIImage(systemName: "photo") : nil, for: .normal)
        formatButton.setTitleColor(photoFormat == .standard ? .white : UIColor.cameraAccent, for: .normal)
        formatButton.menu = UIMenu(children: choices.map { choice in
            UIAction(title: formatTitle(choice), state: choice == photoFormat ? .on : .off) { [weak self] _ in
                guard let self = self, !self.isCapturing else { return }
                self.photoFormat = choice
                self.updateFormatButton()
            }
        })
    }

    private func choose(videoPreset preset: AVCaptureSession.Preset) {
        guard !isRecording, !recordingPending, preset != videoPreset else { return }
        videoPreset = preset
        updateFormatButton()
        let selectedMode = mode
        let custom = customSettings
        sessionQueue.async {
            guard self.configured, !self.closed, self.session.canSetSessionPreset(preset) else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = preset
            self.session.commitConfiguration()
            if let custom { self.applyScene(custom, kind: .video) } else { self.applyMode(selectedMode, kind: .video) }
        }
    }

    // ── Flash / torch ──

    private func updateFlashButton() {
        flashButton.isHidden = !flashAvailable || position == .front || aiMode
        let name: String
        switch flashMode {
        case .off: name = "bolt.slash.fill"
        case .auto: name = "bolt.badge.a.fill"
        case .on: name = "bolt.fill"
        }
        var configuration = flashButton.configuration ?? UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: name)
        configuration.baseForegroundColor = flashMode == .off ? .white : UIColor.cameraAccent
        flashButton.configuration = configuration
    }

    @objc private func cycleFlash() {
        switch (flashMode, kind) {
        case (.off, .photo): flashMode = .auto
        case (.auto, _): flashMode = .on
        case (.off, .video): flashMode = .on
        case (.on, _): flashMode = .off
        }
        updateFlashButton()
        applyTorch()
    }

    /// In video the flash button is a torch; in photo the flash fires with the shot.
    private func applyTorch() {
        let on = kind == .video && flashMode == .on
        sessionQueue.async {
            guard let device = self.videoInput?.device, device.hasTorch else { return }
            do {
                try device.lockForConfiguration()
                defer { device.unlockForConfiguration() }
                self.shielded("torch") { device.torchMode = on ? .on : .off }
            } catch {}
        }
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        let point = touch.location(in: view)
        guard previewLayer.frame.contains(point), !bottomPanel.frame.contains(point) else { return false }
        var target = touch.view
        while let view = target {
            if view is UIControl { return false }
            target = view.superview
        }
        return true
    }

    private func observeAppLifecycle() {
        observers.append(NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            self.shutterButton.isEnabled = false
            self.stopRecordingIfNeeded()
            self.sessionQueue.async {
                if self.session.isRunning && !self.movieOutput.isRecording { self.session.stopRunning() }
            }
        })
        observers.append(NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main
        ) { [weak self] _ in
            guard let self = self, !self.closed, self.active else { return }
            self.recoverIfNeeded()
            self.sessionQueue.async {
                if self.configured && !self.session.isRunning { self.session.startRunning() }
                DispatchQueue.main.async {
                    if self.configured && self.session.isRunning { self.hideBlocked() }
                    self.refreshShutter()
                }
            }
        })
        let center = NotificationCenter.default
        observers.append(center.addObserver(
            forName: AVCaptureSession.didStartRunningNotification, object: session, queue: .main
        ) { [weak self] _ in
            guard let self = self, self.configured else { return }
            self.hideBlocked()
            self.refreshShutter()
        })
        observers.append(center.addObserver(
            forName: AVCaptureSession.wasInterruptedNotification, object: session, queue: .main
        ) { [weak self] _ in
            self?.shutterButton.isEnabled = false
        })
        observers.append(center.addObserver(
            forName: AVCaptureSession.interruptionEndedNotification, object: session, queue: .main
        ) { [weak self] _ in
            self?.refreshShutter()
        })
        observers.append(center.addObserver(
            forName: AVCaptureSession.runtimeErrorNotification, object: session, queue: .main
        ) { [weak self] _ in
            guard let self = self, !self.closed, self.active else { return }
            self.sessionQueue.async {
                if !self.session.isRunning { self.session.startRunning() }
                DispatchQueue.main.async { self.refreshShutter() }
            }
        })
    }

    // ── Permission and session setup ──

    private func requestCameraAccess() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            hideBlocked()
            configureCamera()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    guard !self.closed else { return }
                    if granted { self.configureCamera() }
                    else { self.showBlocked("permissionDenied", offerSettings: true) }
                }
            }
        default: showBlocked("permissionDenied", offerSettings: true)
        }
    }

    private func configureCamera() {
        let startKind = kind
        let startMode = mode
        sessionQueue.async {
            guard !self.configured, !self.closed else { return }
            guard let device = self.captureDevice(for: .back),
                  let cameraInput = try? AVCaptureDeviceInput(device: device) else {
                return self.failCamera("E1")
            }
            self.session.beginConfiguration()
            guard self.session.canAddInput(cameraInput) else {
                self.session.commitConfiguration()
                return self.failCamera("E2")
            }
            self.session.addInput(cameraInput)
            self.videoInput = cameraInput
            let outputsReady = self.configureOutputs(for: startKind)
            self.session.commitConfiguration()
            guard outputsReady else { return self.failCamera("E3") }
            self.configured = true
            let zoom = self.setupZoom(device)
            self.refreshAvailableFormats(for: startKind)
            self.applyMode(startMode, kind: startKind)
            if self.active { self.session.startRunning() }
            DispatchQueue.main.async {
                if self.active { self.startMotion() }
                self.useZoom(zoom)
                self.updatePreviewOrientation()
                if self.session.isRunning { self.hideBlocked() }
                self.refreshShutter()
                // isRunning can lag behind startRunning(): only call it a failure if it stays off.
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    if self.configured, self.active, !self.session.isRunning {
                        self.showBlocked("cameraFailed", offerSettings: false, code: "E4")
                    }
                }
            }
        }
    }

    /// Photo uses the photo preset with the photo output; video uses the video preset with
    /// the movie output and the microphone. Call between begin/commitConfiguration.
    private func configureOutputs(for kind: CaptureKind) -> Bool {
        switch kind {
        case .photo:
            if session.outputs.contains(movieOutput) { session.removeOutput(movieOutput) }
            if let audio = audioInput {
                session.removeInput(audio)
                audioInput = nil
            }
            session.sessionPreset = .photo
            if !session.outputs.contains(photoOutput) {
                guard session.canAddOutput(photoOutput) else { return false }
                session.addOutput(photoOutput)
            }
            photoOutput.isAppleProRAWEnabled = photoOutput.isAppleProRAWSupported
            photoOutput.maxPhotoQualityPrioritization = .quality
            // Small preview frames feed the offline scene suggestion; skipped if the session refuses them.
            if !session.outputs.contains(frameOutput), session.canAddOutput(frameOutput) {
                frameOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
                frameOutput.alwaysDiscardsLateVideoFrames = true
                frameOutput.setSampleBufferDelegate(self, queue: frameQueue)
                session.addOutput(frameOutput)
            }
        case .video:
            if session.outputs.contains(frameOutput) { session.removeOutput(frameOutput) }
            if session.outputs.contains(photoOutput) { session.removeOutput(photoOutput) }
            session.sessionPreset = session.canSetSessionPreset(videoPreset) ? videoPreset : .high
            if !session.outputs.contains(movieOutput) {
                guard session.canAddOutput(movieOutput) else { return false }
                session.addOutput(movieOutput)
            }
            if audioInput == nil, AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
               let microphone = AVCaptureDevice.default(for: .audio),
               let input = try? AVCaptureDeviceInput(device: microphone), session.canAddInput(input) {
                session.addInput(input)
                audioInput = input
            }
        }
        return true
    }

    /// The camera cannot be set up at all (no device / input refused).
    private func failCamera(_ code: String) {
        DispatchQueue.main.async { self.showBlocked("cameraFailed", offerSettings: false, code: code) }
    }

    /// A one-off failure (focus lock, lens switch): say so briefly and keep the camera usable.
    private func transientFailure() {
        DispatchQueue.main.async {
            self.showToast(self.label("cameraFailed"))
            self.refreshShutter()
        }
    }

    // ── Controls ──

    @objc private func selectKind(_ sender: UIButton) {
        guard !isRecording, !isCapturing, !recordingPending, !aiBusy else { return }
        if sender.tag == 2 {
            // Voice cannot share the microphone with video, so AI mode starts in photo; the
            // settings it sets carry over when VIDEO is chosen afterwards.
            aiMode = true
            if kind == .video { changeKind(to: .photo) } else { updateKindUI() }
            return refreshMic()
        }
        if aiMode { setAIMode(false) }
        changeKind(to: sender.tag == 0 ? .video : .photo)
    }

    private func changeKind(to next: CaptureKind) {
        guard next != kind else { return }
        kind = next
        updateKindUI()
        shutterButton.isEnabled = false
        let selectedMode = mode
        let custom = customSettings
        let prepare: () -> Void = { [weak self] in
            guard let self = self else { return }
            self.sessionQueue.async {
                guard self.configured, !self.closed else { return }
                self.session.beginConfiguration()
                let ready = self.configureOutputs(for: next)
                self.session.commitConfiguration()
                if !ready { return self.transientFailure() }
                self.refreshAvailableFormats(for: next)
                if let custom { self.applyScene(custom, kind: next) } else { self.applyMode(selectedMode, kind: next) }
                DispatchQueue.main.async {
                    self.updatePreviewOrientation()
                    self.updateFlashButton()
                    self.applyTorch()
                    self.refreshShutter()
                }
            }
        }
        guard next == .video, AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined else {
            if next == .video, AVCaptureDevice.authorizationStatus(for: .audio) != .authorized { showToast(label("micDenied")) }
            return prepare()
        }
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            DispatchQueue.main.async {
                if !granted { self.showToast(self.label("micDenied")) }
                prepare()
            }
        }
    }

    private func updateTripodHint() {
        tripodLabel.isHidden = !(kind == .photo && longExposure)
    }

    private func selectScene(_ value: SceneCameraMode) {
        guard !isRecording, !isCapturing, !recordingPending, value != mode || customSceneName != nil else { return }
        choose(scene: value)
    }

    /// Applies a built-in scene; `completion` gets the values that were really set.
    private func choose(scene value: SceneCameraMode, completion: (([String: Any]) -> Void)? = nil) {
        customSceneName = nil
        customSettings = nil
        mode = value
        updateSceneMenu()
        let selectedKind = kind
        sessionQueue.async {
            let applied = self.applyScene(value.settings(for: selectedKind), kind: selectedKind)
            DispatchQueue.main.async {
                if value == .automatic || applied["error"] != nil {
                    self.hideCoach()
                } else {
                    self.showCoach(title: "✓ " + self.label(value.rawValue), why: sceneGuides[value.rawValue]?.why[self.language],
                                   canShowSources: sceneGuides[value.rawValue] != nil)
                }
                completion?(applied)
            }
        }
    }

    @objc private func selectZoom(_ sender: UIButton) {
        setZoom(zoomStops[sender.tag], animated: true)
    }

    @objc private func pinched(_ gesture: UIPinchGestureRecognizer) {
        guard position == .back else { return }
        if gesture.state == .began { pinchStart = currentZoom }
        guard gesture.state == .changed else { return }
        setZoom(min(max(pinchStart * gesture.scale, zoomRange.lowerBound), zoomRange.upperBound), animated: false)
    }

    /// `display` is what the user sees (1 = main camera); a tap ramps smoothly, a pinch follows the fingers.
    private func setZoom(_ display: CGFloat, animated: Bool) {
        let clamped = min(max(display, zoomRange.lowerBound), zoomRange.upperBound)
        currentZoom = clamped
        updateLensButtons()
        let currentPos = position
        let selectedKind = kind
        let activeSettings = customSettings ?? (mode == .automatic ? nil : mode.settings(for: selectedKind))
        sessionQueue.async {
            if currentPos == .back, let wantedSettings = activeSettings,
               let target = self.preferredBackDevice(manual: true, displayZoom: clamped),
               target.uniqueID != self.videoInput?.device.uniqueID {
                self.ensureBackInput(manual: true, displayZoom: clamped, kind: selectedKind)
                var withoutPresetZoom = wantedSettings
                withoutPresetZoom.zoom = nil
                self.applyScene(withoutPresetZoom, kind: selectedKind, allowDeviceSwitch: false)
                return
            }
            guard let device = self.videoInput?.device else { return }
            let base = self.rawPerDisplayZoom(for: device)
            self.zoomBase = base
            let factor = min(max(clamped * base, device.minAvailableVideoZoomFactor), device.maxAvailableVideoZoomFactor)
            do {
                try device.lockForConfiguration()
                defer { device.unlockForConfiguration() }
                self.shielded("zoom") {
                    if animated {
                        device.ramp(toVideoZoomFactor: factor, withRate: 8)
                    } else {
                        device.cancelVideoZoomRamp()
                        device.videoZoomFactor = factor
                    }
                }
            } catch { self.transientFailure() }
        }
    }

    @objc private func flipCamera() {
        changeCamera(position: position == .back ? .front : .back)
    }

    /// Swaps the video input (front/back) and re-applies the scene for the current kind.
    private func changeCamera(position selectedPosition: AVCaptureDevice.Position) {
        guard !isRecording, !isCapturing, !recordingPending else { return }
        let selectedMode = mode
        let selectedKind = kind
        let custom = customSettings
        shutterButton.isEnabled = false
        sessionQueue.async {
            guard let device = self.captureDevice(for: selectedPosition),
                  let nextInput = try? AVCaptureDeviceInput(device: device), let previous = self.videoInput else {
                return self.transientFailure()
            }
            self.session.beginConfiguration()
            self.session.removeInput(previous)
            if self.session.canAddInput(nextInput) {
                self.session.addInput(nextInput)
                self.videoInput = nextInput
                if selectedKind == .photo { self.photoOutput.isAppleProRAWEnabled = self.photoOutput.isAppleProRAWSupported }
                self.session.commitConfiguration()
                let zoom = self.setupZoom(device)
                self.refreshAvailableFormats(for: selectedKind)
                if let custom { self.applyScene(custom, kind: selectedKind) } else { self.applyMode(selectedMode, kind: selectedKind) }
                DispatchQueue.main.async {
                    self.position = selectedPosition
                    self.useZoom(zoom)
                    self.updatePreviewOrientation()
                    self.refreshShutter()
                }
            } else {
                self.session.addInput(previous)
                self.session.commitConfiguration()
                self.transientFailure()
            }
        }
    }

    /// Session queue: what this camera can offer in the current kind, then hand it to the UI.
    private func refreshAvailableFormats(for selectedKind: CaptureKind) {
        let flash = videoInput?.device.hasFlash ?? false
        if selectedKind == .video {
            let supports = session.canSetSessionPreset(.hd4K3840x2160)
            DispatchQueue.main.async {
                self.supports4K = supports
                self.flashAvailable = flash
                self.updateFormatButton()
                self.updateFlashButton()
            }
            return
        }
        let formats = photoOutput.availableRawPhotoPixelFormatTypes
        let raw = formats.contains(where: AVCapturePhotoOutput.isBayerRAWPixelFormat)
        let proRaw = formats.contains(where: AVCapturePhotoOutput.isAppleProRAWPixelFormat)
        var megapixels: Int?
        if #available(iOS 16.0, *), let device = videoInput?.device,
           let largest = device.activeFormat.supportedMaxPhotoDimensions.max(by: { Int($0.width) * Int($0.height) < Int($1.width) * Int($1.height) }),
           Int(largest.width) * Int(largest.height) > 13_000_000 {
            session.beginConfiguration()
            photoOutput.maxPhotoDimensions = largest
            session.commitConfiguration()
            largestPhotoDimensions = largest
            megapixels = Int((Double(largest.width) * Double(largest.height) / 1_000_000).rounded())
        }
        DispatchQueue.main.async {
            self.rawAvailable = raw
            self.proRawAvailable = proRaw
            self.highResMegapixels = megapixels
            self.flashAvailable = flash
            self.updateFormatButton()
            self.updateFlashButton()
        }
    }

    private func applyMode(_ selected: SceneCameraMode, kind selectedKind: CaptureKind) {
        applyScene(selected.settings(for: selectedKind), kind: selectedKind)
    }

    /// AVFoundation rejects bad values by throwing an Objective-C exception that Swift cannot catch
    /// and that would close the app. Runs [body]; returns false (and logs why) if it threw.
    @discardableResult
    private func shielded(_ what: String, _ body: () -> Void) -> Bool {
        guard let exception = VECatchException(body) else { return true }
        let reason = exception.reason ?? exception.name.rawValue
        NSLog("[SceneCamera] %@ rejected: %@", what, reason)
        lastRejection = "\(what): \(reason.prefix(90))"
        return false
    }

    private func resetToAutomatic(_ device: AVCaptureDevice) {
        shielded("reset") {
            if device.isFocusModeSupported(.continuousAutoFocus) { device.focusMode = .continuousAutoFocus }
            if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                device.whiteBalanceMode = .continuousAutoWhiteBalance
            }
            if device.isExposureModeSupported(.continuousAutoExposure) { device.exposureMode = .continuousAutoExposure }
            device.setExposureTargetBias(0, completionHandler: nil)
            device.activeVideoMinFrameDuration = .invalid
            device.activeVideoMaxFrameDuration = .invalid
        }
    }

    private func clampedGains(_ gains: AVCaptureDevice.WhiteBalanceGains, _ device: AVCaptureDevice) -> AVCaptureDevice.WhiteBalanceGains {
        let maximum = device.maxWhiteBalanceGain
        return AVCaptureDevice.WhiteBalanceGains(redGain: min(max(gains.redGain, 1), maximum),
                                                 greenGain: min(max(gains.greenGain, 1), maximum),
                                                 blueGain: min(max(gains.blueGain, 1), maximum))
    }

    /// Photo can use long exposures; video exposure is limited by the frame time. Runs on the
    /// session queue; returns what was actually set (after clamping to the device).
    @discardableResult
    private func applyScene(_ settings: SceneSettings?, kind selectedKind: CaptureKind, allowDeviceSwitch: Bool = true) -> [String: Any] {
        if allowDeviceSwitch && position == .back {
            let targetZoom = CGFloat(settings?.zoom ?? Double(currentZoom))
            ensureBackInput(manual: settings != nil, displayZoom: targetZoom, kind: selectedKind)
        }
        guard let device = videoInput?.device else { return ["error": "noCamera"] }
        var applied: [String: Any] = [:]
        var parts: [String] = []
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            resetToAutomatic(device)
            guard let wanted = settings else {
                DispatchQueue.main.async {
                    self.statusLabel.isHidden = true
                    self.stackFrames = nil
                    self.longExposure = false
                    self.updateTripodHint()
                }
                return applied
            }
            let format = device.activeFormat
            var frameSeconds: Double?
            if selectedKind == .video {
                let fps = wanted.fps.map { supportsFrameRate(format, $0) ? $0 : 30 }
                if let fps {
                    let frame = CMTime(value: 1, timescale: fps)
                    if shielded("frame rate", {
                        device.activeVideoMinFrameDuration = frame
                        device.activeVideoMaxFrameDuration = frame
                    }) { applied["fps"] = Int(fps) }
                }
                frameSeconds = 1.0 / Double(fps ?? 30)
            }
            let bias = min(max(wanted.bias, device.minExposureTargetBias), device.maxExposureTargetBias)
            var requestedShutter = wanted.shutter
            var requestedISO = wanted.iso.map { Double($0) }
            if let extreme = wanted.isoExtreme { requestedISO = Double(extreme == "min" ? format.minISO : format.maxISO) }
            var stackFrames: Int?
            var stackBlend = "sum"
            let aperture = Double(device.lensAperture)
            if let reference = wanted.reference, aperture > 0 {
                if let shutter = requestedShutter, requestedISO == nil {
                    requestedISO = reference.isoValue(forShutter: shutter, lensAperture: aperture)
                } else if let iso = requestedISO, requestedShutter == nil {
                    requestedShutter = reference.shutterSeconds(forISO: iso, lensAperture: aperture)
                }
            }
            if let requested = requestedShutter {
                guard device.isExposureModeSupported(.custom) else {
                    DispatchQueue.main.async {
                        self.mode = .automatic
                        self.customSceneName = nil
                        self.updateSceneMenu()
                        self.statusLabel.isHidden = true
                        self.stackFrames = nil
                        self.longExposure = false
                        self.updateTripodHint()
                        self.showToast(self.label("modeUnavailable"))
                    }
                    return ["error": "customExposureUnsupported"]
                }
                var longest = format.maxExposureDuration.seconds
                if let frameSeconds { longest = min(longest, frameSeconds) }
                // Stay a hair inside the limits: the camera throws if a value rounds outside them.
                let lowest = format.minExposureDuration.seconds * 1.01
                let highest = max(longest * 0.99, lowest)
                guard requested.isFinite, requested > 0, lowest.isFinite, highest.isFinite else {
                    return ["error": "badExposure"]
                }
                let duration = min(max(requested, lowest), highest)
                if let stack = wanted.stack, selectedKind == .photo {
                    if stack.blend == "lighten" {
                        stackFrames = stack.maxFrames
                        stackBlend = "lighten"
                    } else {
                        // The phone cannot hold the shutter that long: add enough short frames instead.
                        let total = min(requested, stack.maxTotalSeconds)
                        stackFrames = min(max(Int((total / duration).rounded(.up)), stack.minFrames), stack.maxFrames)
                    }
                } else if wanted.reference != nil, let iso = requestedISO {
                    // The reference exposure must stay equal: a shutter that had to be clamped moves to the ISO.
                    requestedISO = iso * requested / duration
                }
                // Without an ISO, keep the same brightness automatic exposure had (plus the bias).
                let currentSeconds = device.exposureDuration.seconds
                let ratio = currentSeconds.isFinite && currentSeconds > 0 ? Float(currentSeconds / duration) : 1
                var isoValue = requestedISO.map { Float($0) } ?? (device.iso.isFinite ? device.iso * ratio * pow(2, bias) : format.minISO)
                if !isoValue.isFinite { isoValue = format.minISO }
                let iso = min(max(isoValue, format.minISO * 1.01), max(format.maxISO * 0.99, format.minISO * 1.01))
                let accepted = shielded("exposure") {
                    device.setExposureModeCustom(duration: CMTimeMakeWithSeconds(duration, preferredTimescale: 1_000_000_000),
                                                 iso: iso, completionHandler: nil)
                }
                guard accepted else {
                    let reason = lastRejection ?? ""
                    DispatchQueue.main.async {
                        self.statusLabel.isHidden = true
                        self.stackFrames = nil
                        self.longExposure = false
                        self.updateTripodHint()
                        // The reason is shown so a screenshot says what the camera refused.
                        self.showToast(self.label("modeUnavailable") + (reason.isEmpty ? "" : "\n" + reason))
                    }
                    return ["error": "exposureRejected"]
                }
                applied["shutter"] = duration
                applied["iso"] = Double(iso)
                let shutterText = duration >= 1 ? "\(Int(duration.rounded()))s" : "1/\(Int((1 / duration).rounded()))"
                parts.append("S: " + (stackFrames.map { "\($0) × " } ?? "") + shutterText)
                parts.append("ISO: \(Int(iso.rounded()))")
                if let stackFrames { applied["frames"] = stackFrames }
            } else {
                shielded("exposure bias") { device.setExposureTargetBias(bias, completionHandler: nil) }
                if bias != 0 {
                    applied["bias"] = Double(bias)
                    parts.append(String(format: "EV %+.1f", Double(bias)))
                }
            }
            if let kelvin = wanted.kelvin, device.isLockingWhiteBalanceWithCustomDeviceGainsSupported {
                let clamped = min(max(kelvin, 3000), 8000)
                let values = AVCaptureDevice.WhiteBalanceTemperatureAndTintValues(temperature: Float(clamped), tint: 0)
                if shielded("white balance", {
                    device.setWhiteBalanceModeLocked(with: clampedGains(device.deviceWhiteBalanceGains(for: values), device),
                                                     completionHandler: nil)
                }) {
                    applied["kelvin"] = clamped
                    parts.append("WB: \(Int(clamped))K")
                }
            } else if wanted.lockWhiteBalance && device.isWhiteBalanceModeSupported(.locked) {
                if shielded("white balance lock", {
                    device.setWhiteBalanceModeLocked(with: clampedGains(device.deviceWhiteBalanceGains, device), completionHandler: nil)
                }) {
                    applied["whiteBalance"] = "locked"
                    parts.append("WB: " + label("wbLocked"))
                }
            }
            if wanted.focusInfinity && device.isFocusModeSupported(.locked),
               shielded("focus", { device.setFocusModeLocked(lensPosition: 1.0, completionHandler: nil) }) {
                applied["focus"] = "infinity"
                parts.append("∞")
            }
            let long = ((applied["shutter"] as? Double) ?? 0) >= 1 || stackFrames != nil
            let text = parts.joined(separator: "  ")
            let zoom = wanted.zoom
            let sceneTitle = customSceneName ?? label(mode.rawValue)
            DispatchQueue.main.async {
                self.statusLabel.text = text.isEmpty ? "" : "  ● \(sceneTitle) · \(text)  "
                self.statusLabel.isHidden = text.isEmpty
                self.stackFrames = stackFrames
                self.stackBlendMode = stackBlend
                self.longExposure = long
                self.updateTripodHint()
                if let zoom { self.setZoom(CGFloat(zoom), animated: true) }
            }
            if let zoom { applied["zoom"] = zoom }
        } catch {
            transientFailure()
            return ["error": "busy"]
        }
        return applied
    }

    private func supportsFrameRate(_ format: AVCaptureDevice.Format, _ fps: Int32) -> Bool {
        format.videoSupportedFrameRateRanges.contains { $0.minFrameRate <= Double(fps) && Double(fps) <= $0.maxFrameRate }
    }

    // ── Scene suggestion (offline): the camera notices what you point at ──

    private func setElevation(_ degrees: Double) { locked { elevationValue = degrees } }

    private func startMotion() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 0.25
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let data else { return }
            self?.setElevation(SceneSuggestion.elevationDegrees(gravityZ: data.gravity.z))
        }
    }

    private func stopMotion() { motion.stopDeviceMotionUpdates() }

    /// Preview frames, about five a second: summarise brightness from a sparse grid and let the rules decide.
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard output === frameOutput else { return }
        let now = Date()
        guard now.timeIntervalSince(lastFrameCheck) > 0.2, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lastFrameCheck = now
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return }
        let width = CVPixelBufferGetWidth(buffer), height = CVPixelBufferGetHeight(buffer)
        let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
        var sum = 0.0, maximum = 0.0, bright = 0, count = 0
        for y in stride(from: 0, to: height, by: max(height / 36, 1)) {
            let row = base.advanced(by: y * rowBytes).assumingMemoryBound(to: UInt8.self)
            for x in stride(from: 0, to: width, by: max(width / 48, 1)) {
                let pixel = row + x * 4   // BGRA
                let luma = (0.2126 * Double(pixel[2]) + 0.7152 * Double(pixel[1]) + 0.0722 * Double(pixel[0])) / 255
                sum += luma
                maximum = max(maximum, luma)
                if luma > 0.9 { bright += 1 }
                count += 1
            }
        }
        guard count > 0 else { return }
        let suggestion = SceneSuggestion.suggest(
            FrameLuma(mean: sum / Double(count), brightFraction: Double(bright) / Double(count), maximum: maximum),
            elevationDegrees: locked { elevationValue })
        DispatchQueue.main.async { self.consider(suggestion) }
    }

    /// A suggestion must hold for about 1.6 s, and the same one is offered at most once a minute.
    private func consider(_ scene: String?) {
        guard kind == .photo, !aiMode, mode == .automatic, customSceneName == nil, !isCapturing, !stacking,
              let scene, let candidate = SceneCameraMode(rawValue: scene), SceneCameraMode.available.contains(candidate) else {
            suggestionVotes = 0
            suggestedScene = nil
            return
        }
        suggestionVotes = scene == suggestedScene ? suggestionVotes + 1 : 1
        suggestedScene = scene
        guard suggestionVotes >= 8 else { return }
        guard lastSuggestion.scene != scene || Date().timeIntervalSince(lastSuggestion.at) > 60 else { return }
        lastSuggestion = (scene, Date())
        suggestionVotes = 0
        suggestButton.setTitle("\(label(scene))?  \(label("suggestTap"))", for: .normal)
        suggestButton.isHidden = false
        suggestHide?.cancel()
        let hide = DispatchWorkItem { [weak self] in self?.suggestButton.isHidden = true }
        suggestHide = hide
        DispatchQueue.main.asyncAfter(deadline: .now() + 9, execute: hide)
    }

    @objc private func suggestionTapped() {
        suggestButton.isHidden = true
        guard let scene = SceneCameraMode(rawValue: lastSuggestion.scene) else { return }
        selectScene(scene)
    }

    // ── Coach card and "enhance this clip" offer ──

    private var language: String { labels["lang"] ?? "en" }

    /// What was set (the status line) and why; the card hides itself after a while.
    private func showCoach(title: String, why: String?, canShowSources: Bool) {
        coachTitle.text = title
        let values = statusLabel.isHidden ? "" : (statusLabel.text ?? "").trimmingCharacters(in: .whitespaces)
        coachValues.text = values
        coachValues.isHidden = values.isEmpty
        coachWhy.text = why
        coachWhy.isHidden = (why ?? "").isEmpty
        coachSourcesButton.isHidden = !canShowSources
        enhanceButton.isHidden = true
        coachCard.isHidden = false
        coachHide?.cancel()
        let hide = DispatchWorkItem { [weak self] in self?.coachCard.isHidden = true }
        coachHide = hide
        DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: hide)
    }

    @objc private func hideCoach() {
        coachHide?.cancel()
        coachCard.isHidden = true
    }

    @objc private func coachSourcesTapped() { showSources() }

    private func showEnhanceOffer(path: String) {
        lastShotPath = path
        coachCard.isHidden = true
        enhanceButton.isHidden = false
        enhanceHide?.cancel()
        let hide = DispatchWorkItem { [weak self] in self?.enhanceButton.isHidden = true }
        enhanceHide = hide
        DispatchQueue.main.asyncAfter(deadline: .now() + 12, execute: hide)
    }

    @objc private func enhanceTapped() {
        enhanceButton.isHidden = true
        guard let path = lastShotPath else { return }
        shotHandler?("video", path)
    }

    // ── AI mode: say or type what to shoot, the camera sets itself, then just press the shutter ──

    private func setAIMode(_ on: Bool) {
        aiMode = on
        if !on {
            aiField.resignFirstResponder()
            if listening { speech.stop() }
        }
        updateKindUI()
        updateFlashButton()
        if on { refreshMic() }
    }

    /// Voice is offered only for photo (video holds the microphone) and only when the language
    /// can be recognised on the phone.
    private func refreshMic() {
        guard aiMode else { return }
        if kind == .video {
            micUsable = false
            showToast(label("voiceVideo"))
        } else {
            let support = SpeechListener.support(localeIdentifier: labels["speechLocale"] ?? "en-US")
            let authorization = support["authorization"] as? String ?? ""
            micUsable = (support["available"] as? Bool ?? false) && (support["onDevice"] as? Bool ?? false)
                && authorization != "denied" && authorization != "restricted"
            if !micUsable { showToast(label("voiceUnsupported")) }
        }
        updateMicUI()
    }

    private func updateMicUI() {
        let hasText = !(aiField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        micButton.isHidden = !micUsable || aiBusy || (hasText && !listening)
        sendButton.isHidden = !hasText || aiBusy || listening
        micButton.setImage(UIImage(systemName: listening ? "stop.circle.fill" : "mic.fill"), for: .normal)
        micButton.tintColor = listening ? UIColor(red: 1, green: 0.23, blue: 0.19, alpha: 1) : .white
        aiField.isEnabled = !aiBusy
        aiField.attributedPlaceholder = NSAttributedString(
            string: label(listening ? "listening" : "aiHint"),
            attributes: [.foregroundColor: UIColor(white: 1, alpha: 0.5)])
    }

    @objc private func toggleMic() {
        if listening { return speech.stop() }
        aiField.resignFirstResponder()
        listening = true
        updateMicUI()
        speech.start(localeIdentifier: labels["speechLocale"] ?? "en-US", partial: { [weak self] heard in
            self?.aiField.text = heard
            self?.updateMicUI()
        }, completion: { [weak self] text, error in
            guard let self = self else { return }
            self.listening = false
            self.updateMicUI()
            if let text, !text.isEmpty {
                self.aiField.text = text
                self.updateMicUI()
                return self.submitAI()
            }
            switch error {
            case "SPEECH_PERMISSION_DENIED": self.showToast(self.label("voiceDenied"))
            case "SPEECH_ON_DEVICE_UNSUPPORTED", "SPEECH_UNAVAILABLE": self.showToast(self.label("voiceUnsupported"))
            default: self.showToast(self.label("voiceFailed"))
            }
        })
    }

    @objc private func aiTextChanged() { updateMicUI() }

    @objc private func submitTapped() { submitAI() }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        submitAI()
        return true
    }

    private func setAIBusy(_ busy: Bool) {
        aiBusy = busy
        if busy { aiSpinner.startAnimating() } else { aiSpinner.stopAnimating() }
        updateMicUI()
    }

    /// Sends the request to Flutter with what the camera can do; applies the settings that come back.
    private func submitAI() {
        let text = (aiField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard aiMode, !aiBusy, !text.isEmpty else { return }
        aiField.resignFirstResponder()
        setAIBusy(true)
        capabilities { caps in
            guard let handler = self.adviseHandler else { return self.finishAI(nil) }
            handler(text, caps) { settings in DispatchQueue.main.async { self.finishAI(settings) } }
        }
    }

    private func finishAI(_ settings: [String: Any]?) {
        guard let settings, !settings.isEmpty else {
            setAIBusy(false)
            return showToast(label("aiNoMatch"))
        }
        if let command = settings["command"] as? String {
            setAIBusy(false)
            aiField.text = nil
            updateMicUI()
            return showToast(label(perform(command: command)["error"] == nil ? "commandDone" : "commandNotNow"))
        }
        applyExternalSettings(settings) { applied in
            self.aiField.text = nil
            self.setAIBusy(false)
            self.showToast(self.aiSummary(applied))
        }
    }

    /// "Camera set to Night sky · 10 s · ISO 1600" from the values that were really applied.
    private func aiSummary(_ applied: [String: Any]) -> String {
        var parts = [customSceneName ?? label(mode.rawValue)]
        if let shutter = applied["shutter"] as? Double, shutter > 0 {
            parts.append(shutter >= 1 ? "\(Int(shutter.rounded())) s" : "1/\(Int((1 / shutter).rounded()))")
        }
        if let iso = applied["iso"] as? Double { parts.append("ISO \(Int(iso.rounded()))") }
        if let kelvin = applied["kelvin"] as? Double { parts.append("\(Int(kelvin.rounded()))K") }
        if let zoom = applied["zoom"] as? Double { parts.append(String(format: "%.1f×", zoom)) }
        return label("aiDone") + " " + parts.joined(separator: " · ")
    }

    // ── For Flutter (advisor) ──

    /// What this camera can do right now; the advisor (rules or an AI model) must stay inside it.
    func capabilities(completion: @escaping ([String: Any]) -> Void) {
        let snapshotKind = kind
        let snapshotPosition = position
        let snapshotStops = zoomStops.map { Double($0) }
        let snapshotRange = [Double(zoomRange.lowerBound), Double(zoomRange.upperBound)]
        let snapshotZoom = Double(currentZoom)
        let snapshotScene = customSceneName ?? mode.rawValue
        let snapshotFormats = availableFormats
        sessionQueue.async {
            guard let device = self.videoInput?.device else {
                DispatchQueue.main.async { completion([:]) }
                return
            }
            let format = device.activeFormat
            let map: [String: Any] = [
                "position": snapshotPosition == .front ? "front" : "back",
                "kind": snapshotKind.rawValue,
                "scene": snapshotScene,
                "scenes": SceneCameraMode.available.map { $0.rawValue },
                "zoomStops": snapshotStops,
                "zoomRange": snapshotRange,
                "zoom": snapshotZoom,
                "lensAperture": Double(device.lensAperture),
                "isoRange": [Double(format.minISO), Double(format.maxISO)],
                "photoShutterSeconds": [format.minExposureDuration.seconds, format.maxExposureDuration.seconds],
                "videoShutterSecondsMax": 1.0 / 24.0,
                "exposureBiasRange": [Double(device.minExposureTargetBias), Double(device.maxExposureTargetBias)],
                "whiteBalanceKelvinRange": [3000.0, 8000.0],
                "focus": ["auto", "infinity"],
                "videoFps": [24, 30],
                "photoFormats": snapshotFormats,
                "notes": "A photo shutter longer than the device maximum is shortened; a video shutter cannot be longer than one frame.",
            ]
            DispatchQueue.main.async { completion(map) }
        }
    }

    /// The same actions as the buttons; `error: notNow` when the camera is not in a state to do it.
    private func perform(command: String) -> [String: Any] {
        let idle = !isRecording && !isCapturing && !recordingPending
        let notNow: [String: Any] = ["error": "notNow"]
        switch command {
        case "shutter":
            guard kind == .photo, shutterButton.isEnabled else { return notNow }
            capturePhoto()
        case "record":
            guard kind == .video, shutterButton.isEnabled, !isRecording else { return notNow }
            startRecording()
        case "stop":
            guard isRecording else { return notNow }
            stopRecordingIfNeeded()
        case "flip":
            guard idle else { return notNow }
            flipCamera()
        case "flash":
            guard !flashButton.isHidden else { return notNow }
            cycleFlash()
        default:
            return ["error": "unknown"]
        }
        return ["command": command]
    }

    /// `scene` picks a built-in scene; otherwise the numbers are used directly (clamped to the device).
    func applyExternalSettings(_ map: [String: Any], completion: @escaping ([String: Any]) -> Void) {
        guard !isRecording, !isCapturing, !recordingPending else { return completion(["error": "busy"]) }
        func number(_ key: String) -> Double? { (map[key] as? NSNumber)?.doubleValue }
        if let command = map["command"] as? String { return completion(perform(command: command)) }
        if (map["keepScene"] as? Bool) == true {
            if let zoom = number("zoom") { setZoom(CGFloat(zoom), animated: true) }
            return completion(number("zoom").map { ["zoom": $0] } ?? [:])
        }
        if let name = map["scene"] as? String, let scene = SceneCameraMode(rawValue: name) {
            choose(scene: scene) { applied in
                if let zoom = number("zoom") { self.setZoom(CGFloat(zoom), animated: true) }
                var result = applied
                result["scene"] = name
                completion(result)
            }
            return
        }
        var settings = SceneSettings()
        settings.shutter = number("shutter")
        settings.iso = number("iso").map { Float($0) }
        settings.bias = Float(number("bias") ?? 0)
        settings.kelvin = number("kelvin")
        settings.lockWhiteBalance = (map["lockWhiteBalance"] as? Bool) ?? false
        settings.focusInfinity = (map["focus"] as? String) == "infinity"
        settings.zoom = number("zoom")
        settings.fps = number("fps").map { Int32($0) }
        customSceneName = (map["name"] as? String) ?? label("custom")
        customSettings = settings
        mode = .automatic
        updateSceneMenu()
        let selectedKind = kind
        let explanation = (map["explanation"] as? String).map { String($0.prefix(240)) }
        sessionQueue.async {
            let applied = self.applyScene(settings, kind: selectedKind)
            DispatchQueue.main.async {
                self.showCoach(title: self.customSceneName ?? self.label("custom"), why: explanation, canShowSources: false)
                completion(applied)
            }
        }
    }

    @objc private func tapToFocus(_ gesture: UITapGestureRecognizer) {
        view.endEditing(true)
        let point = previewLayer.captureDevicePointConverted(fromLayerPoint: gesture.location(in: view))
        sessionQueue.async {
            guard let device = self.videoInput?.device else { return }
            do {
                try device.lockForConfiguration()
                defer { device.unlockForConfiguration() }
                if device.isFocusPointOfInterestSupported && device.isFocusModeSupported(.autoFocus) {
                    device.focusPointOfInterest = point
                    device.focusMode = .autoFocus
                }
            } catch { self.transientFailure() }
        }
    }

    // ── Photo ──

    @objc private func shutterTapped() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if stacking {
            stackCancelled = true
        } else if kind == .photo {
            capturePhoto()
        } else if isRecording {
            stopRecordingIfNeeded()
        } else {
            startRecording()
        }
    }

    private func capturePhoto() {
        guard !isCapturing else { return }
        isCapturing = true
        if let frames = stackFrames, kind == .photo {
            return runStack(frames: frames)
        }
        refreshShutter()
        let selectedFormat = photoFormat
        let automaticScene = mode == .automatic && customSceneName == nil
        let flash = flashMode
        let orientation = currentVideoOrientation()
        sessionQueue.async { [self] in
            if let connection = self.photoOutput.connection(with: .video), connection.isVideoOrientationSupported {
                connection.videoOrientation = orientation
            }
            guard self.session.isRunning else {
                DispatchQueue.main.async { self.finishCapture("cameraFailed") }
                return
            }
            let settings: AVCapturePhotoSettings
            if selectedFormat == .standard || selectedFormat == .highRes {
                settings = AVCapturePhotoSettings()
                if selectedFormat == .highRes, #available(iOS 16.0, *), let dimensions = self.largestPhotoDimensions {
                    settings.maxPhotoDimensions = dimensions
                }
            } else {
                let formats = self.photoOutput.availableRawPhotoPixelFormatTypes
                let rawFormat = formats.first {
                    selectedFormat == .raw
                        ? AVCapturePhotoOutput.isBayerRAWPixelFormat($0)
                        : AVCapturePhotoOutput.isAppleProRAWPixelFormat($0)
                }
                guard let rawFormat, self.photoOutput.availablePhotoCodecTypes.contains(.jpeg) else {
                    DispatchQueue.main.async { self.finishCapture("modeUnavailable") }
                    return
                }
                settings = AVCapturePhotoSettings(
                    rawPixelFormatType: rawFormat,
                    processedFormat: [AVVideoCodecKey: AVVideoCodecType.jpeg]
                )
            }
            let isCustomExposure = self.videoInput?.device.exposureMode == .custom
            // Custom exposure and RAW need .speed so the ISP does not override locked shutter/ISO with multi-frame fusion.
            if isCustomExposure {
                settings.photoQualityPrioritization = .speed
            } else {
                switch selectedFormat {
                case .standard: settings.photoQualityPrioritization = automaticScene ? .quality : .balanced
                case .highRes: settings.photoQualityPrioritization = .balanced
                case .raw, .proRaw: settings.photoQualityPrioritization = .speed
                }
            }
            if let device = self.videoInput?.device, device.hasFlash {
                let requestedFlash: AVCaptureDevice.FlashMode = isCustomExposure ? .off : (flash == .on ? .on : (flash == .auto ? .auto : .off))
                if self.photoOutput.supportedFlashModes.contains(requestedFlash) { settings.flashMode = requestedFlash }
            }
            let delegate = ScenePhotoCapture(expectRaw: selectedFormat == .raw || selectedFormat == .proRaw) { [weak self] message in
                DispatchQueue.main.async {
                    self?.finishCapture(message)
                    self?.captureDelegate = nil
                }
            }
            self.captureDelegate = delegate
            self.photoOutput.capturePhoto(with: settings, delegate: delegate)
        }
    }

    private func finishCapture(_ message: String) {
        isCapturing = false
        refreshShutter()
        if !active {
            sessionQueue.async {
                if self.session.isRunning { self.session.stopRunning() }
            }
        }
        if message == "saved" || message == "stackCancelled" {
            showToast(label(message))
        } else if active {
            showMessage(message)
        }
    }

    // ── Star stack: several short frames added together to reach one long exposure ──

    /// Frames are added in linear light, so N frames of t seconds look like one N × t exposure.
    /// Stars drift little within the plan's total time; the phone must stand on something steady.
    private func runStack(frames: Int) {
        let blend = stackBlendMode
        stacking = true
        stackCancelled = false
        refreshShutter()
        let orientation = currentVideoOrientation()
        let previousStatus = (statusLabel.text, statusLabel.isHidden)
        let context = CIContext(options: [.workingFormat: CIFormat.RGBAh])
        var accumulator: CIImageAccumulator?
        var delivered = 0
        var failed = false

        func finish(_ message: String?) {
            stacking = false
            stackCancelled = false
            captureDelegate = nil
            statusLabel.text = previousStatus.0
            statusLabel.isHidden = previousStatus.1
            finishCapture(message ?? "stackCancelled")
        }

        func capture() {
            if stackCancelled || closed || failed {
                // Frames already added are dropped: a partly exposed star photo is not worth saving.
                return stackQueue.async { DispatchQueue.main.async { finish(failed ? "cameraFailed" : nil) } }
            }
            showStackProgress(delivered + 1, of: frames)
            sessionQueue.async {
                guard self.session.isRunning else {
                    failed = true
                    return DispatchQueue.main.async { capture() }
                }
                if let connection = self.photoOutput.connection(with: .video), connection.isVideoOrientationSupported {
                    connection.videoOrientation = orientation
                }
                let settings = AVCapturePhotoSettings()
                settings.photoQualityPrioritization = .speed
                let delegate = StackFrameCapture { data in
                    DispatchQueue.main.async {
                        guard let data, let frame = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
                            failed = true
                            return capture()
                        }
                        delivered += 1
                        let last = delivered >= frames
                        self.stackQueue.async {
                            if let sum = accumulator {
                                // "sum" adds light like one long exposure; "lighten" keeps each pixel's brightest value.
                                let filter = blend == "lighten" ? "CILightenBlendMode" : "CIAdditionCompositing"
                                sum.setImage(frame.applyingFilter(filter, parameters: [kCIInputBackgroundImageKey: sum.image()])
                                                .settingAlphaOne(in: frame.extent))
                            } else {
                                let sum = CIImageAccumulator(extent: frame.extent, format: .RGBAh)
                                sum?.setImage(frame)
                                accumulator = sum
                            }
                            guard last, !self.stackCancelled, let result = accumulator?.image(),
                                  let jpeg = context.jpegRepresentation(
                                    of: result, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                                    options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.95]) else {
                                if last { DispatchQueue.main.async { finish(nil) } }
                                return
                            }
                            self.saveStackedPhoto(jpeg) { message in DispatchQueue.main.async { finish(message) } }
                        }
                        if !last { capture() }
                    }
                }
                self.captureDelegate = delegate
                self.photoOutput.capturePhoto(with: settings, delegate: delegate)
            }
        }
        capture()
    }

    private func showStackProgress(_ index: Int, of total: Int) {
        statusLabel.text = "  \(index) / \(total)  "
        statusLabel.isHidden = false
    }

    private func saveStackedPhoto(_ jpeg: Data, completion: @escaping (String) -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else { return completion("permissionDenied") }
            PHPhotoLibrary.shared().performChanges({
                PHAssetCreationRequest.forAsset().addResource(with: .photo, data: jpeg, options: nil)
            }) { success, _ in completion(success ? "saved" : "saveFailed") }
        }
    }

    // ── Video ──

    private func startRecording() {
        guard !isRecording, !recordingPending else { return }
        recordingPending = true
        refreshShutter()
        let orientation = currentVideoOrientation()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("cliplift-video-\(UUID().uuidString).mov")
        sessionQueue.async {
            guard self.session.isRunning, !self.movieOutput.isRecording,
                  let connection = self.movieOutput.connection(with: .video) else {
                DispatchQueue.main.async {
                    self.recordingPending = false
                    self.showMessage("cameraFailed")
                    self.refreshShutter()
                }
                return
            }
            if connection.isVideoOrientationSupported { connection.videoOrientation = orientation }
            if connection.isVideoStabilizationSupported { connection.preferredVideoStabilizationMode = .auto }
            self.movieOutput.startRecording(to: url, recordingDelegate: self)
        }
    }

    private func stopRecordingIfNeeded() {
        if movieOutput.isRecording { movieOutput.stopRecording() }
    }

    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {
        DispatchQueue.main.async {
            self.recordingPending = false
            self.isRecording = true
            self.recordingStart = Date()
            self.recordingLabel.text = "00:00"
            self.recordingLabel.isHidden = false
            self.recordTimer?.invalidate()
            self.recordTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                let seconds = Int(Date().timeIntervalSince(self.recordingStart))
                self.recordingLabel.text = String(format: "%02d:%02d", seconds / 60, seconds % 60)
            }
            self.updateKindUI()
            self.refreshShutter()
        }
    }

    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection], error: Error?) {
        // Some errors (disk full, interruption) still leave a playable file.
        let usable = (error as NSError?)?.userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? Bool ?? (error == nil)
        DispatchQueue.main.async {
            self.recordTimer?.invalidate()
            self.recordingLabel.isHidden = true
            self.recordingPending = false
            self.isRecording = false
            self.updateKindUI()
            self.refreshShutter()
            if !self.active {
                self.sessionQueue.async {
                    if self.session.isRunning { self.session.stopRunning() }
                }
            }
            if usable {
                self.saveVideo(outputFileURL)
            } else {
                try? FileManager.default.removeItem(at: outputFileURL)
                if self.active { self.showMessage("saveFailed") }
            }
        }
    }

    private func saveVideo(_ url: URL) {
        // One slot is kept so the editor can open the clip if the user taps "enhance".
        let keep = FileManager.default.temporaryDirectory.appendingPathComponent("cliplift-last-shot.mov")
        try? FileManager.default.removeItem(at: keep)
        let kept = (try? FileManager.default.copyItem(at: url, to: keep)) != nil
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                try? FileManager.default.removeItem(at: url)
                DispatchQueue.main.async { if self.active { self.showMessage("permissionDenied") } }
                return
            }
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
            }) { success, _ in
                try? FileManager.default.removeItem(at: url)
                DispatchQueue.main.async {
                    if success {
                        self.showToast(self.label("saved"))
                        if kept { self.showEnhanceOffer(path: keep.path) }
                    } else if self.active {
                        self.showMessage("saveFailed")
                    }
                }
            }
        }
    }

    // ── Messages ──

    private func showToast(_ message: String) {
        toastTask?.cancel()
        toastLabel.text = "  \(message)  "
        toastLabel.alpha = 1
        let task = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            UIView.animate(withDuration: 0.25) { self.toastLabel.alpha = 0 }
        }
        toastTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: task)
    }

    private func showMessage(_ key: String) {
        guard !closed, presentedViewController == nil else { return }
        let alert = UIAlertController(title: nil, message: label(key), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: label("ok"), style: .default))
        present(alert, animated: true)
    }

    /// The camera cannot be used: keep the page and say why instead of closing it.
    private func showBlocked(_ key: String, offerSettings: Bool, code: String? = nil) {
        guard !closed else { return }
        NSLog("[SceneCamera] blocked: %@ %@ running=%d", key, code ?? "-", session.isRunning ? 1 : 0)
        blocked = true
        shutterButton.isEnabled = false
        blockedLabel.text = code == nil ? label(key) : "\(label(key)) (\(code!))"
        blockedLabel.isHidden = false
        settingsButton.isHidden = !offerSettings
    }

    private func hideBlocked() {
        blocked = false
        blockedLabel.isHidden = true
        settingsButton.isHidden = true
    }

    @objc private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

/// Delivers one stack frame as image data (nil if the capture failed).
private final class StackFrameCapture: NSObject, AVCapturePhotoCaptureDelegate {
    private let completion: (Data?) -> Void
    private var data: Data?

    init(completion: @escaping (Data?) -> Void) {
        self.completion = completion
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if error == nil { data = photo.fileDataRepresentation() }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings,
                     error: Error?) {
        completion(error == nil ? data : nil)
    }
}

private final class ScenePhotoCapture: NSObject, AVCapturePhotoCaptureDelegate {
    private let expectRaw: Bool
    private let completion: (String) -> Void
    private var rawURL: URL?
    private var processedData: Data?
    private var failed = false

    init(expectRaw: Bool, completion: @escaping (String) -> Void) {
        self.expectRaw = expectRaw
        self.completion = completion
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard error == nil, let data = photo.fileDataRepresentation() else {
            failed = true
            return
        }
        if photo.isRawPhoto {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("cliplift-scene-\(UUID().uuidString).dng")
            do {
                try data.write(to: url, options: .atomic)
                rawURL = url
            } catch {
                failed = true
            }
        } else {
            processedData = data
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings,
                     error: Error?) {
        guard error == nil, !failed, let processedData, !expectRaw || rawURL != nil else {
            if let rawURL { try? FileManager.default.removeItem(at: rawURL) }
            completion("saveFailed")
            return
        }
        let rawURL = self.rawURL
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                if let rawURL { try? FileManager.default.removeItem(at: rawURL) }
                self.completion("permissionDenied")
                return
            }
            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetCreationRequest.forAsset()
                if let rawURL {
                    request.addResource(with: .photo, fileURL: rawURL, options: nil)
                    request.addResource(with: .alternatePhoto, data: processedData, options: nil)
                } else {
                    request.addResource(with: .photo, data: processedData, options: nil)
                }
            }) { success, _ in
                if let rawURL { try? FileManager.default.removeItem(at: rawURL) }
                self.completion(success ? "saved" : "saveFailed")
            }
        }
    }
}

private extension UIColor {
    /// Same accent as the Flutter theme (AppColors.primary / onPrimary).
    static let cameraAccent = UIColor(red: 0xEA / 255.0, green: 0xFF / 255.0, blue: 0x44 / 255.0, alpha: 1)
    static let cameraAccentInk = UIColor(red: 0x18 / 255.0, green: 0x18 / 255.0, blue: 0x18 / 255.0, alpha: 1)
}
