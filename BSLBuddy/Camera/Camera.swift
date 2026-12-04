//
//  Camera.swift
//  BSLBuddy
//

import AVFoundation
import CoreImage
import os

/// Captures video, and hands out preview images and hand pose predictions.
///
/// `@unchecked Sendable` because the mutable state is only used on `sessionQueue`.
/// The video output calls back on its own queue, which only uses immutable properties.
final class Camera: NSObject, @unchecked Sendable {
    let predictor = HandPosePredictor()

    /// The latest camera image. Images nobody took in time are dropped.
    let previews: AsyncStream<CGImage>
    /// The latest prediction. Predictions nobody took in time are dropped.
    let predictions: AsyncStream<HandPosePrediction>

    private let previewContinuation: AsyncStream<CGImage>.Continuation
    private let predictionContinuation: AsyncStream<HandPosePrediction>.Continuation

    /// Shared by every frame, because creating a context is expensive.
    private let ciContext = CIContext()

    private let sessionQueue = DispatchQueue(label: "session queue")
    private let videoQueue = DispatchQueue(label: "VideoDataOutputQueue")
    private let captureSession = AVCaptureSession()
    private var output: AVCaptureVideoDataOutput?
    private var isConfigured = false
    #if os(iOS)
    private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?
    private var rotationObservation: NSKeyValueObservation?
    #endif

    override init() {
        (previews, previewContinuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
        (predictions, predictionContinuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
        super.init()
    }

    deinit {
        previewContinuation.finish()
        predictionContinuation.finish()
    }

    func start() async {
        guard await isAuthorized() else {
            logger.error("Camera access was not authorized.")
            return
        }
        sessionQueue.async { [self] in
            configureIfNeeded()
            if isConfigured, !captureSession.isRunning {
                captureSession.startRunning()
            }
        }
    }

    private func isAuthorized() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: true
        case .notDetermined: await AVCaptureDevice.requestAccess(for: .video)
        default: false
        }
    }

    // MARK: - On the session queue

    private func configureIfNeeded() {
        guard !isConfigured else { return }

        captureSession.beginConfiguration()
        defer { captureSession.commitConfiguration() }

        guard let device = Self.preferredDevice(), let input = try? AVCaptureDeviceInput(device: device) else {
            logger.error("Failed to obtain video input.")
            return
        }
        let output = AVCaptureVideoDataOutput()
        output.setSampleBufferDelegate(self, queue: videoQueue)

        #if !os(visionOS)
        captureSession.sessionPreset = .photo
        #endif
        guard captureSession.canAddInput(input), captureSession.canAddOutput(output) else {
            logger.error("Unable to add the camera or its output to the capture session.")
            return
        }
        captureSession.addInput(input)
        captureSession.addOutput(output)

        if let connection = output.connection(with: .video) {
            if connection.isVideoMirroringSupported {
                #if !os(visionOS)
                connection.automaticallyAdjustsVideoMirroring = false
                #endif
                connection.isVideoMirrored = device.position == .front
            }
        }
        self.output = output
        keepLevel(device)
        isConfigured = true
    }

    /// Keeps the video level as the device rotates.
    private func keepLevel(_ device: AVCaptureDevice) {
        #if os(iOS)
        let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil)
        rotationCoordinator = coordinator
        rotationObservation = coordinator.observe(
            \.videoRotationAngleForHorizonLevelCapture, options: [.initial, .new]
        ) { [weak self] _, change in
            guard let self, let angle = change.newValue else { return }
            sessionQueue.async {
                guard let connection = self.output?.connection(with: .video),
                      connection.isVideoRotationAngleSupported(angle)
                else { return }
                connection.videoRotationAngle = angle
            }
        }
        #endif
    }

    /// The front camera if there is one.
    private static func preferredDevice() -> AVCaptureDevice? {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
            ?? AVCaptureDevice.default(for: .video)
    }
}

extension Camera: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection
    ) {
        guard let pixelBuffer = sampleBuffer.imageBuffer else { return }

        let image = CIImage(cvPixelBuffer: pixelBuffer)
        if let preview = ciContext.createCGImage(image, from: image.extent) {
            previewContinuation.yield(preview)
        }
        // Predicting here rather than in a task means frames that arrive in the meantime are dropped.
        if let prediction = predictor.predict(pixelBuffer) {
            predictionContinuation.yield(prediction)
        }
    }
}

private let logger = Logger(subsystem: "com.sheffhack.BSLBuddy", category: "Camera")
