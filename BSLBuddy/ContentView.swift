//
//  ContentView.swift
//  BSLBuddy
//
//  Created by Guest 2 on 16/11/2024.
//

import SwiftUI

struct ContentView: View {
    @State private var appModel = AppModel()
    @State private var isPresentingTrainingView: Bool = false
    @State private var isPresentingDebugView: Bool = false

    var body: some View {
        NavigationStack {
            VStack {
                CameraView()
                    .overlay(alignment: .bottomTrailing) {
                        if appModel.quiz == nil {
                            PredictionLabelOverlay(prediction: appModel.prediction)
                        }
                    }
                    .overlay(alignment: .top) {
                        if let quiz = appModel.quiz {
                            RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                                .fill(Color.translucentBlack)
                                .frame(maxWidth: .infinity, maxHeight: 40)
                                .padding()
                                .overlay {
                                    Text(quiz.prompt)
                                        .font(.system(.callout, design: .rounded, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                        }
                    }
                HStack {
                    Button(appModel.quiz == nil ? "Go to quiz mode" : "Go to practice mode") {
                        appModel.toggleQuiz()
                    }
#if os(macOS)
                    Button("Train Model", systemImage: "chevron.forward") {
                        isPresentingTrainingView.toggle()
                    }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
#endif
                    Button("Debug View", systemImage: "chevron.forward") {
                        isPresentingDebugView.toggle()
                    }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationDestination(isPresented: $isPresentingTrainingView) {
                DatasetView()
            }
            .navigationDestination(isPresented: $isPresentingDebugView) {
                DebugModeView()
            }
        }
        .environment(appModel)
        .task {
            await appModel.run()
        }
    }
}

#Preview {
    ContentView()
}
