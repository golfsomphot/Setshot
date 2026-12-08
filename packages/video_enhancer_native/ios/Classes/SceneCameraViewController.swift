import AVFoundation
import Photos
import UIKit

private enum SceneCameraMode: String, CaseIterable {
    case automatic, concert, nightSky
}

private enum SceneCameraLens: String, CaseIterable {
    case wide, ultraWide, telephoto

    var deviceType: AVCaptureDevice.DeviceType {
        switch self {
        case .wide: return .builtInWideAngleCamera
        case .ultraWide: return .builtInUltraWideCamera
        case .telephoto: return .builtInTelephotoCamera
        }
    }
}

private enum ScenePhotoFormat: String {
    case standard, raw, proRaw
}

final class SceneCameraViewController: UIViewController, UIGestureRecognizerDelegate {
    private let labels: [String: String]
    private let onClose: () -> Void
    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "cliplift.scene-camera")
    private let photoOutput = AVCapturePhotoOutput()
    private let previewLayer = AVCaptureVideoPreviewLayer()
    private var input: AVCaptureDeviceInput?
    private var mode = SceneCameraMode.automatic
    private var lens = SceneCameraLens.wide
    private var configured = false
    private var closed = false
    private var isCapturing = false
    private var photoFormat = ScenePhotoFormat.standard
    private var captureDelegate: ScenePhotoCapture?
    private var observers: [NSObjectProtocol] = []
    private var toastTask: DispatchWorkItem?

    private let topBar = UIView()
    private let bottomPanel = UIView()
    private let statusLabel = UILabel()
    private let tripodLabel = UILabel()
    private let toastLabel = UILabel()
    private let shutterButton = UIButton(type: .system)
    private let formatButton = UIButton(type: .system)
    private let modeRow = UIStackView()
    private let lensRow = UIStackView()

    init(labels: [String: String], onClose: @escaping () -> Void) {
        self.labels = labels
        self.onClose = onClose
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
        previewLayer.frame = view.bounds
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        sessionQueue.async {
            if self.configured && !self.session.isRunning { self.session.startRunning() }
            DispatchQueue.main.async { self.shutterButton.isEnabled = self.session.isRunning }
        }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        sessionQueue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    private func label(_ key: String) -> String { labels[key] ?? key }

    private func buildInterface() {
        view.backgroundColor = .black
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.session = session
        view.layer.insertSublayer(previewLayer, at: 0)

        let focusTap = UITapGestureRecognizer(target: self, action: #selector(tapToFocus(_:)))
        focusTap.cancelsTouchesInView = false
        focusTap.delegate = self
        view.addGestureRecognizer(focusTap)

        topBar.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        topBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(topBar)

        let closeButton = UIButton(type: .system)
        closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeButton.tintColor = .white
        closeButton.backgroundColor = UIColor.white.withAlphaComponent(0.13)
        closeButton.layer.cornerRadius = 24
        closeButton.accessibilityLabel = label("close")
        closeButton.addTarget(self, action: #selector(closeCamera), for: .touchUpInside)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(closeButton)

        let titleLabel = UILabel()
        titleLabel.text = label("title")
        titleLabel.textColor = .white
        titleLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.8
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(titleLabel)

        formatButton.setTitle(label("standard"), for: .normal)
        formatButton.setTitleColor(.white, for: .normal)
        formatButton.backgroundColor = UIColor.white.withAlphaComponent(0.13)
        formatButton.layer.cornerRadius = 12
        formatButton.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        formatButton.titleLabel?.adjustsFontSizeToFitWidth = true
        formatButton.titleLabel?.minimumScaleFactor = 0.75
        formatButton.accessibilityLabel = label("format")
        formatButton.showsMenuAsPrimaryAction = true
        formatButton.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(formatButton)

        statusLabel.text = nil
        statusLabel.textColor = .white
        statusLabel.font = .monospacedSystemFont(ofSize: 12, weight: .semibold)
        statusLabel.numberOfLines = 2
        statusLabel.textAlignment = .center
        statusLabel.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        statusLabel.layer.cornerRadius = 10
        statusLabel.layer.masksToBounds = true
        statusLabel.isHidden = true
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)

        tripodLabel.text = label("tripod")
        tripodLabel.textColor = .white
        tripodLabel.textAlignment = .center
        tripodLabel.font = .systemFont(ofSize: 13, weight: .medium)
        tripodLabel.numberOfLines = 2
        tripodLabel.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        tripodLabel.layer.cornerRadius = 10
        tripodLabel.layer.masksToBounds = true
        tripodLabel.isHidden = true
        tripodLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tripodLabel)

        bottomPanel.backgroundColor = UIColor.black.withAlphaComponent(0.88)
        bottomPanel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bottomPanel)

        lensRow.axis = .horizontal
        lensRow.alignment = .center
        lensRow.spacing = 8
        lensRow.translatesAutoresizingMaskIntoConstraints = false
        bottomPanel.addSubview(lensRow)
        for value in SceneCameraLens.allCases {
            let button = pill(label(value.rawValue), selected: value == lens)
            button.tag = SceneCameraLens.allCases.firstIndex(of: value)!
            button.addTarget(self, action: #selector(selectLens(_:)), for: .touchUpInside)
            button.isHidden = AVCaptureDevice.default(value.deviceType, for: .video, position: .back) == nil
            lensRow.addArrangedSubview(button)
        }

        shutterButton.backgroundColor = .white
        shutterButton.layer.cornerRadius = 38
        shutterButton.layer.borderWidth = 5
        shutterButton.layer.borderColor = UIColor.cameraAccent.cgColor
        shutterButton.accessibilityLabel = label("shutter")
        shutterButton.addTarget(self, action: #selector(capturePhoto), for: .touchUpInside)
        shutterButton.isEnabled = false
        shutterButton.translatesAutoresizingMaskIntoConstraints = false
        bottomPanel.addSubview(shutterButton)

        modeRow.axis = .horizontal
        modeRow.alignment = .center
        modeRow.spacing = 8
        for value in SceneCameraMode.allCases {
            let button = modeButton(label(value.rawValue), selected: value == mode)
            button.tag = SceneCameraMode.allCases.firstIndex(of: value)!
            button.addTarget(self, action: #selector(selectMode(_:)), for: .touchUpInside)
            modeRow.addArrangedSubview(button)
        }
        let modeScroll = UIScrollView()
        modeScroll.showsHorizontalScrollIndicator = false
        modeScroll.translatesAutoresizingMaskIntoConstraints = false
        modeRow.translatesAutoresizingMaskIntoConstraints = false
        modeScroll.addSubview(modeRow)
        bottomPanel.addSubview(modeScroll)

        toastLabel.textColor = .white
        toastLabel.textAlignment = .center
        toastLabel.font = .systemFont(ofSize: 14, weight: .medium)
        toastLabel.backgroundColor = UIColor.black.withAlphaComponent(0.82)
        toastLabel.layer.cornerRadius = 12
        toastLabel.layer.masksToBounds = true
        toastLabel.numberOfLines = 2
        toastLabel.alpha = 0
        toastLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toastLabel)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.bottomAnchor.constraint(equalTo: closeButton.bottomAnchor, constant: 12),
            closeButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            closeButton.widthAnchor.constraint(equalToConstant: 48),
            closeButton.heightAnchor.constraint(equalToConstant: 48),
            titleLabel.centerYAnchor.constraint(equalTo: closeButton.centerYAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: closeButton.trailingAnchor, constant: 8),
            titleLabel.trailingAnchor.constraint(equalTo: formatButton.leadingAnchor, constant: -8),
            formatButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            formatButton.topAnchor.constraint(equalTo: closeButton.topAnchor),
            formatButton.widthAnchor.constraint(equalToConstant: 130),
            formatButton.heightAnchor.constraint(equalToConstant: 48),
            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 12),
            statusLabel.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -32),
            statusLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            tripodLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            tripodLabel.bottomAnchor.constraint(equalTo: bottomPanel.topAnchor, constant: -12),
            tripodLabel.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -32),
            bottomPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottomPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomPanel.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bottomPanel.topAnchor.constraint(equalTo: lensRow.topAnchor, constant: -16),
            lensRow.centerXAnchor.constraint(equalTo: bottomPanel.centerXAnchor),
            lensRow.bottomAnchor.constraint(equalTo: shutterButton.topAnchor, constant: -12),
            shutterButton.centerXAnchor.constraint(equalTo: bottomPanel.centerXAnchor),
            shutterButton.bottomAnchor.constraint(equalTo: modeScroll.topAnchor, constant: -12),
            shutterButton.widthAnchor.constraint(equalToConstant: 76),
            shutterButton.heightAnchor.constraint(equalToConstant: 76),
            modeScroll.leadingAnchor.constraint(equalTo: bottomPanel.leadingAnchor),
            modeScroll.trailingAnchor.constraint(equalTo: bottomPanel.trailingAnchor),
            modeScroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            modeScroll.heightAnchor.constraint(equalToConstant: 48),
            modeRow.leadingAnchor.constraint(equalTo: modeScroll.contentLayoutGuide.leadingAnchor, constant: 16),
            modeRow.trailingAnchor.constraint(equalTo: modeScroll.contentLayoutGuide.trailingAnchor, constant: -16),
            modeRow.topAnchor.constraint(equalTo: modeScroll.contentLayoutGuide.topAnchor),
            modeRow.bottomAnchor.constraint(equalTo: modeScroll.contentLayoutGuide.bottomAnchor),
            modeRow.heightAnchor.constraint(equalTo: modeScroll.frameLayoutGuide.heightAnchor),
            toastLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            toastLabel.bottomAnchor.constraint(equalTo: bottomPanel.topAnchor, constant: -12),
            toastLabel.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -40),
            toastLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
        ])
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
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
            self?.shutterButton.isEnabled = false
            self?.sessionQueue.async {
                guard let self = self else { return }
                if self.session.isRunning { self.session.stopRunning() }
            }
        })
        observers.append(NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main
        ) { [weak self] _ in
            guard let self = self, !self.closed else { return }
            self.sessionQueue.async {
                if self.configured && !self.session.isRunning { self.session.startRunning() }
                DispatchQueue.main.async { self.shutterButton.isEnabled = self.session.isRunning }
            }
        })
    }

    private func pill(_ text: String, selected: Bool) -> UIButton {
        let button = UIButton(type: .system)
        var configuration = UIButton.Configuration.plain()
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14)
        configuration.baseForegroundColor = selected ? UIColor.cameraAccentInk : .white
        button.configuration = configuration
        button.setTitle(text, for: .normal)
        button.backgroundColor = selected ? UIColor.cameraAccent : UIColor.black.withAlphaComponent(0.65)
        button.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        button.layer.cornerRadius = 20
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true
        return button
    }

    private func modeButton(_ text: String, selected: Bool) -> UIButton {
        let button = UIButton(type: .system)
        var configuration = UIButton.Configuration.plain()
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14)
        configuration.baseForegroundColor = selected ? UIColor.cameraAccent : UIColor.white.withAlphaComponent(0.6)
        button.configuration = configuration
        button.setTitle(text, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 15, weight: selected ? .semibold : .medium)
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true
        return button
    }

    private func requestCameraAccess() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: configureCamera()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    guard !self.closed else { return }
                    if granted { self.configureCamera() }
                    else { self.showMessage("permissionDenied", closeAfter: true) }
                }
            }
        default: showMessage("permissionDenied", closeAfter: true)
        }
    }

    private func configureCamera() {
        sessionQueue.async {
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let cameraInput = try? AVCaptureDeviceInput(device: device) else {
                return self.failCamera()
            }
            self.session.beginConfiguration()
            self.session.sessionPreset = .photo
            guard self.session.canAddInput(cameraInput), self.session.canAddOutput(self.photoOutput) else {
                self.session.commitConfiguration()
                return self.failCamera()
            }
            self.session.addInput(cameraInput)
            self.session.addOutput(self.photoOutput)
            self.photoOutput.isAppleProRAWEnabled = self.photoOutput.isAppleProRAWSupported
            self.session.commitConfiguration()
            self.input = cameraInput
            self.configured = true
            self.refreshAvailableFormats()
            self.applyMode(.automatic)
            self.session.startRunning()
            if self.session.isRunning {
                DispatchQueue.main.async { self.shutterButton.isEnabled = true }
            } else {
                self.failCamera()
            }
        }
    }

    private func failCamera() {
        DispatchQueue.main.async { self.showMessage("cameraFailed", closeAfter: true) }
    }

    @objc private func selectMode(_ sender: UIButton) {
        guard !isCapturing else { return }
        mode = SceneCameraMode.allCases[sender.tag]
        updatePills(modeRow, selected: sender.tag)
        tripodLabel.isHidden = mode != .nightSky
        let selected = mode
        sessionQueue.async { self.applyMode(selected) }
    }

    @objc private func selectLens(_ sender: UIButton) {
        guard !isCapturing else { return }
        let selected = SceneCameraLens.allCases[sender.tag]
        let selectedMode = mode
        shutterButton.isEnabled = false
        sessionQueue.async {
            guard let device = AVCaptureDevice.default(selected.deviceType, for: .video, position: .back),
                  let nextInput = try? AVCaptureDeviceInput(device: device), let previous = self.input else {
                return self.failCamera()
            }
            self.session.beginConfiguration()
            self.session.removeInput(previous)
            if self.session.canAddInput(nextInput) {
                self.session.addInput(nextInput)
                self.input = nextInput
                self.photoOutput.isAppleProRAWEnabled = self.photoOutput.isAppleProRAWSupported
                self.session.commitConfiguration()
                self.refreshAvailableFormats()
                self.applyMode(selectedMode)
                DispatchQueue.main.async {
                    self.lens = selected
                    self.updatePills(self.lensRow, selected: sender.tag)
                    self.shutterButton.isEnabled = true
                }
            } else {
                self.session.addInput(previous)
                self.session.commitConfiguration()
                DispatchQueue.main.async { self.shutterButton.isEnabled = true }
            }
        }
    }

    private func updatePills(_ row: UIStackView, selected: Int) {
        for (index, view) in row.arrangedSubviews.enumerated() {
            guard let button = view as? UIButton else { continue }
            let active = index == selected
            var configuration = button.configuration
            if row === modeRow {
                configuration?.baseForegroundColor = active ? UIColor.cameraAccent : UIColor.white.withAlphaComponent(0.6)
                button.titleLabel?.font = .systemFont(ofSize: 15, weight: active ? .semibold : .medium)
            } else {
                button.backgroundColor = active ? UIColor.cameraAccent : UIColor.black.withAlphaComponent(0.65)
                configuration?.baseForegroundColor = active ? UIColor.cameraAccentInk : .white
            }
            button.configuration = configuration
        }
    }

    private func refreshAvailableFormats() {
        let formats = photoOutput.availableRawPhotoPixelFormatTypes
        let rawAvailable = formats.contains(where: AVCapturePhotoOutput.isBayerRAWPixelFormat)
        let proRawAvailable = formats.contains(where: AVCapturePhotoOutput.isAppleProRAWPixelFormat)
        DispatchQueue.main.async {
            self.updateFormats(rawAvailable: rawAvailable, proRawAvailable: proRawAvailable)
        }
    }

    private func updateFormats(rawAvailable: Bool, proRawAvailable: Bool) {
        if photoFormat == .raw && !rawAvailable || photoFormat == .proRaw && !proRawAvailable {
            photoFormat = .standard
        }
        let choices: [ScenePhotoFormat] = [.standard]
            + (rawAvailable ? [.raw] : [])
            + (proRawAvailable ? [.proRaw] : [])
        formatButton.setTitle(label(photoFormat.rawValue), for: .normal)
        formatButton.menu = UIMenu(children: choices.map { choice in
            UIAction(title: label(choice.rawValue), state: choice == photoFormat ? .on : .off) { [weak self] _ in
                guard let self = self, !self.isCapturing else { return }
                self.photoFormat = choice
                self.updateFormats(rawAvailable: rawAvailable, proRawAvailable: proRawAvailable)
            }
        })
    }

    private func applyMode(_ selected: SceneCameraMode) {
        guard let device = input?.device else { return }
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            if device.isFocusModeSupported(.continuousAutoFocus) { device.focusMode = .continuousAutoFocus }
            if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                device.whiteBalanceMode = .continuousAutoWhiteBalance
            }
            if device.isExposureModeSupported(.continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            device.setExposureTargetBias(0, completionHandler: nil)

            if selected == .concert || selected == .nightSky {
                guard device.isExposureModeSupported(.custom) else {
                    DispatchQueue.main.async {
                        self.mode = .automatic
                        self.updatePills(self.modeRow, selected: 0)
                        self.tripodLabel.isHidden = true
                        self.statusLabel.isHidden = true
                        self.showMessage("modeUnavailable")
                    }
                    return
                }
                let format = device.activeFormat
                let requested = selected == .concert ? 1.0 / 160.0 : 10.0
                let duration = min(max(requested, format.minExposureDuration.seconds), format.maxExposureDuration.seconds)
                let requestedISO = selected == .concert ? device.iso * 0.62 : min(format.maxISO, 1600)
                let iso = min(max(requestedISO, format.minISO), format.maxISO)
                device.setExposureModeCustom(duration: CMTime(seconds: duration, preferredTimescale: 1_000_000),
                                             iso: iso, completionHandler: nil)
                var wb = label("wbAuto")
                if selected == .concert && device.isWhiteBalanceModeSupported(.locked) {
                    let gains = device.deviceWhiteBalanceGains
                    let maximum = device.maxWhiteBalanceGain
                    let safe = AVCaptureDevice.WhiteBalanceGains(redGain: min(max(gains.redGain, 1), maximum),
                                                                 greenGain: min(max(gains.greenGain, 1), maximum),
                                                                 blueGain: min(max(gains.blueGain, 1), maximum))
                    device.setWhiteBalanceModeLocked(with: safe, completionHandler: nil)
                    wb = label("wbLocked")
                }
                if selected == .nightSky && device.isFocusModeSupported(.locked) {
                    device.setFocusModeLocked(lensPosition: 1.0, completionHandler: nil)
                }
                let shutter = duration >= 1 ? "\(Int(duration.rounded()))s" : "1/\(Int((1 / duration).rounded()))"
                let text = "S: \(shutter)  ISO: \(Int(iso.rounded()))  WB: \(wb)"
                DispatchQueue.main.async {
                    self.statusLabel.text = text
                    self.statusLabel.isHidden = false
                }
            } else {
                DispatchQueue.main.async { self.statusLabel.isHidden = true }
            }
        } catch {
            failCamera()
        }
    }

    @objc private func tapToFocus(_ gesture: UITapGestureRecognizer) {
        let point = previewLayer.captureDevicePointConverted(fromLayerPoint: gesture.location(in: view))
        sessionQueue.async {
            guard let device = self.input?.device else { return }
            do {
                try device.lockForConfiguration()
                defer { device.unlockForConfiguration() }
                if device.isFocusPointOfInterestSupported && device.isFocusModeSupported(.autoFocus) {
                    device.focusPointOfInterest = point
                    device.focusMode = .autoFocus
                }
            } catch { self.failCamera() }
        }
    }

    @objc private func capturePhoto() {
        guard !isCapturing else { return }
        isCapturing = true
        shutterButton.isEnabled = false
        let selectedFormat = photoFormat
        sessionQueue.async { [self] in
            guard self.session.isRunning else {
                DispatchQueue.main.async { self.finishCapture("cameraFailed") }
                return
            }
            let settings: AVCapturePhotoSettings
            if selectedFormat == .standard {
                settings = AVCapturePhotoSettings()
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
            settings.photoQualityPrioritization = .speed
            let delegate = ScenePhotoCapture(expectRaw: selectedFormat != .standard) { [weak self] message in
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
        shutterButton.isEnabled = session.isRunning
        if message == "saved" {
            showToast(label(message))
        } else {
            showMessage(message)
        }
    }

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

    private func showMessage(_ key: String, closeAfter: Bool = false) {
        guard !closed, presentedViewController == nil else { return }
        let alert = UIAlertController(title: nil, message: label(key), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: label("ok"), style: .default) { _ in
            if closeAfter { self.closeCamera() }
        })
        present(alert, animated: true)
    }

    @objc private func closeCamera() {
        guard !closed else { return }
        closed = true
        dismiss(animated: true) { self.onClose() }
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
