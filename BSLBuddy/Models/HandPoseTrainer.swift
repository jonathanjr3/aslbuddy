//
//  HandPoseTrainer.swift
//  BSLBuddy
//

#if os(macOS)
import Combine
import CreateML
import Foundation

@MainActor
final class HandPoseTrainer {
    private var job: MLJob<MLHandPoseClassifier>?
    /// Kept for as long as the job runs: nothing is reported without them.
    private var subscriptions = Set<AnyCancellable>()

    func train(with dataModel: TrainerDataModel) throws {
        guard let trainingDataset = dataModel.currentTrainingDataset?.directory else { return }
        var parameters = MLHandPoseClassifier.ModelParameters()
        parameters.augmentationOptions = [.rotate, .translate, .horizontallyFlip]
        if let validationDataset = dataModel.currentValidationDataset?.directory {
            parameters.validation = .dataSource(.labeledDirectories(at: validationDataset))
        } else {
            parameters.validation = .none
        }

        let job = try MLHandPoseClassifier.train(
            trainingData: .labeledDirectories(at: trainingDataset), parameters: parameters
        )
        self.job = job
        dataModel.currentState = .active

        job.progress.publisher(for: \.fractionCompleted)
            .receive(on: DispatchQueue.main)
            .sink { completed in
                MainActor.assumeIsolated {
                    dataModel.completed = (completed * 100).rounded()
                    if let phase = MLProgress(progress: job.progress)?.phase.rawValue, phase != dataModel.currentPhase {
                        dataModel.currentPhase = phase
                    }
                }
            }
            .store(in: &subscriptions)

        job.result
            .receive(on: DispatchQueue.main)
            .sink { completion in
                MainActor.assumeIsolated {
                    if case .failure(let error) = completion {
                        print("Error training model: \(error.localizedDescription)")
                        dataModel.currentState = .error
                    }
                }
            } receiveValue: { classifier in
                MainActor.assumeIsolated {
                    do {
                        try Self.save(classifier, as: dataModel.modelName ?? "customMLModel")
                        dataModel.completed = 100
                        dataModel.currentState = .finished
                    } catch {
                        print("Error saving model: \(error.localizedDescription)")
                        dataModel.currentState = .error
                    }
                }
            }
            .store(in: &subscriptions)
    }

    func cancel() {
        subscriptions.removeAll()
        job?.cancel()
        job = nil
    }

    private static func save(_ classifier: MLHandPoseClassifier, as name: String) throws {
        guard let directory = URL.modelDirectory else { throw CocoaError(.fileNoSuchFile) }
        try FileManager.default.createDirectory(at: directory)
        try classifier.write(to: directory.appending(path: "\(name).mlmodel"))
    }
}
#endif
