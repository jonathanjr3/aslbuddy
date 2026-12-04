//
//  AppModel.swift
//  BSLBuddy
//

import SwiftUI

@MainActor
@Observable
final class AppModel {
    nonisolated static let defaultMLModelName = "ASLClassifier.mlmodelc"

    let camera = Camera()

    var currentMLModel: HandPoseMLModel? {
        didSet { camera.predictor.setModel(currentMLModel) }
    }
    private(set) var defaultMLModel: HandPoseMLModel?
    private(set) var availableMLModels = Set<HandPoseMLModel>()

    private(set) var viewfinderImage: CGImage?
    private(set) var prediction = HandPosePrediction.noHand
    /// `nil` in practice mode.
    private(set) var quiz: Quiz?

    var isHandInFrame: Bool { prediction.joints != nil }

    /// How many camera views are on screen. Predictions are only made while there are any.
    private var cameraViewCount = 0 {
        didSet { camera.predictor.setEnabled(cameraViewCount > 0) }
    }

    /// Follows the camera until the task is cancelled.
    func run() async {
        async let models: Void = loadModels()
        async let previews: Void = showPreviews()
        async let predictions: Void = showPredictions()
        _ = await (models, previews, predictions)
    }

    private func loadModels() async {
        guard currentMLModel == nil else { return }
        if let model = await HandPoseMLModel.loadDefault() {
            defaultMLModel = model
            currentMLModel = model
            availableMLModels.insert(model)
        }
        await findTrainedModels()
    }

    private func showPreviews() async {
        for await image in camera.previews {
            viewfinderImage = image
        }
    }

    private func showPredictions() async {
        for await prediction in camera.predictions {
            self.prediction = prediction
            checkAnswer()
        }
    }

    /// Looks for newly trained models. The first time, the newest one is used.
    func findTrainedModels() async {
        let models = await HandPoseMLModel.loadTrained(excluding: availableMLModels)
        if currentMLModel == defaultMLModel, let newest = models.first {
            currentMLModel = newest
        }
        availableMLModels.formUnion(models)
    }

    func cameraViewAppeared() {
        cameraViewCount += 1
    }

    func cameraViewDisappeared() {
        cameraViewCount -= 1
    }

    // MARK: - Quiz

    func toggleQuiz() {
        quiz = quiz == nil ? Quiz() : nil
    }

    private func checkAnswer() {
        guard quiz?.submit(label: prediction.label, confidence: prediction.confidence) == true else { return }
        Task {
            try? await Task.sleep(for: .seconds(1))
            // The quiz may have been left, or even started again, in the meantime.
            if quiz?.answer == nil { quiz?.askNext() }
        }
    }
}
