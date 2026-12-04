//
//  HandPoseMLModel.swift
//  BSLBuddy
//

import CoreML

/// `@unchecked Sendable` because `MLModel` isn't `Sendable`. Predictions are only made on the camera's video queue.
struct HandPoseMLModel: Identifiable, Hashable, @unchecked Sendable {
    let name: String
    let url: URL
    let mlModel: MLModel

    var id: URL { url }

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.url == rhs.url }
    func hash(into hasher: inout Hasher) { hasher.combine(url) }

    init(contentsOf url: URL) async throws {
        // Trained models are saved uncompiled, and can't be loaded that way.
        let compiledURL = url.pathExtension == "mlmodelc" ? url : try await MLModel.compileModel(at: url)
        self.mlModel = try await MLModel.load(contentsOf: compiledURL)
        self.url = url
        self.name = url.lastPathComponent
    }

    /// The model built into the app.
    static func loadDefault() async -> HandPoseMLModel? {
        guard let url = URL.defaultMLModel else { return nil }
        do {
            return try await HandPoseMLModel(contentsOf: url)
        } catch {
            print("Could not load default ML model: \(error.localizedDescription)")
            return nil
        }
    }

    /// The models trained in the app, newest first.
    static func loadTrained(excluding existing: Set<HandPoseMLModel> = []) async -> [HandPoseMLModel] {
        guard let directory = URL.modelDirectory else { return [] }
        var models: [HandPoseMLModel] = []
        for url in directory.directoryContentsOrderedByDate where !existing.contains(where: { $0.url == url }) {
            do {
                models.append(try await HandPoseMLModel(contentsOf: url))
            } catch {
                print("Could not load ML model \(url.lastPathComponent): \(error.localizedDescription)")
            }
        }
        return models
    }
}
