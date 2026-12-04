//
//  TrainerDataModel.swift
//  BSLBuddy
//
//  Created by Guest 2 on 16/11/2024.
//


import SwiftUI

@MainActor
@Observable
final class TrainerDataModel {
    enum State: String {
        case inactive
        case active
        case finished
        case error
    }

    var modelName: String?
    #if os(macOS)
    var currentTrainer: HandPoseTrainer?
    #endif
    var currentTrainingDataset: Dataset?
    var currentValidationDataset: Dataset?
    var completed: Double = 0.0
    var currentPhase: String = ""
    var currentState: State = .inactive

    var disableTrainingButton: Bool {
        guard let modelName = modelName, !modelName.isEmpty, let trainingDataset = currentTrainingDataset else { return true }
        return !trainingDataset.hasEnoughImages
    }
    
    var localTrainingDatasets: [Dataset] {
        guard let trainingDirectory = URL.trainingDirectoryInResources else { return [] }
        var datasets: [Dataset] = []
        for localURL in trainingDirectory.directoryContents {
            let folderName = localURL.lastPathComponent
            let dataset = Dataset(name: folderName,
                    type: .training,
                    moves: moves,
                    resourceDirectory: localURL)
            datasets.append(dataset)
        }
        return datasets
    }
    
    var localValidationDatasets: [Dataset] {
        guard let trainingDirectory = URL.validationDirectoryInResources else { return [] }
        var datasets: [Dataset] = []
        for localURL in trainingDirectory.directoryContents {
            let folderName = localURL.lastPathComponent
            let dataset = Dataset(name: folderName,
                    type: .validation,
                    moves: moves,
                    resourceDirectory: localURL)
            datasets.append(dataset)
        }
        return datasets
    }

    var localValidationDatasetNames: [String] {
        // Not through `localValidationDatasets`, which copies the images.
        URL.validationDirectoryInResources?.directoryContents.map(\.lastPathComponent) ?? []
    }

    var moves: [String] {
        BSLAlphabetsNumbers.allCases.map(\.rawValue)
    }

    func reset() {
#if os(macOS)
        currentTrainer?.cancel()
        currentTrainer = nil
#endif
        currentTrainingDataset = nil
        currentValidationDataset = nil
        completed = 0.0
        currentPhase = ""
        currentState = .inactive
    }
}
