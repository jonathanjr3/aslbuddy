//
//  HandPosePredictor.swift
//  BSLBuddy
//

import CoreML
import Synchronization
import Vision

struct HandPosePrediction: Sendable {
    /// Where the hand's joints are, from 0 to 1, or `nil` if there's no hand.
    var joints: [CGPoint]?
    /// The most likely sign.
    var label = ""
    /// How likely each sign is, from 0 to 1.
    var probabilities: [String: Double] = [:]

    var confidence: Double { probabilities[label] ?? 0 }

    static let noHand = HandPosePrediction()
}

/// Recognizes the sign a hand is making.
///
/// `@unchecked Sendable` because `predict(_:)` is only called on the camera's video queue, and the rest is locked.
final class HandPosePredictor: @unchecked Sendable {
    private struct Settings {
        var model: HandPoseMLModel?
        var isEnabled = false
    }

    private static let interval = Duration.milliseconds(50)

    private let settings = Mutex(Settings())

    // Only used by `predict(_:)`.
    private let request: VNDetectHumanHandPoseRequest
    private var nextPrediction = ContinuousClock.now

    init() {
        request = VNDetectHumanHandPoseRequest()
        request.maximumHandCount = 1
    }

    func setModel(_ model: HandPoseMLModel?) {
        settings.withLock { $0.model = model }
    }

    func setEnabled(_ isEnabled: Bool) {
        settings.withLock { $0.isEnabled = isEnabled }
    }

    /// Returns `nil` if it's too soon for another prediction, or if one couldn't be made.
    func predict(_ pixelBuffer: CVPixelBuffer) -> HandPosePrediction? {
        let (model, isEnabled) = settings.withLock { ($0.model, $0.isEnabled) }
        guard isEnabled, let model, ContinuousClock.now >= nextPrediction else { return nil }
        nextPrediction = .now + Self.interval

        do {
            try VNImageRequestHandler(cvPixelBuffer: pixelBuffer).perform([request])
            guard let observation = request.results?.first else { return .noHand }

            let input = try MLDictionaryFeatureProvider(
                dictionary: ["poses": MLFeatureValue(multiArray: observation.keypointsMultiArray())]
            )
            let output = try model.mlModel.prediction(from: input)
            return HandPosePrediction(
                joints: try observation.recognizedPoints(.all).values
                    .filter { $0.confidence > 0.5 }
                    .map(\.location),
                label: output.featureValue(for: "label")?.stringValue ?? "",
                probabilities: output.featureValue(for: "labelProbabilities")?.dictionaryValue as? [String: Double] ?? [:]
            )
        } catch {
            print("Error predicting a hand pose: \(error)")
            return nil
        }
    }
}
