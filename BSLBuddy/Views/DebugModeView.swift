//
//  DebugModeView.swift
//  BSLBuddy
//
//  Created by Guest 2 on 17/11/2024.
//


import Charts
import SwiftUI

struct DebugModeView: View {
    @Environment(AppModel.self) private var appModel
    @State private var isLandscape = false

    var body: some View {
        NavigationStack {
            let layout = isLandscape ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            layout {
                CameraView(showNodes: true)
                    .overlay(alignment: .bottomTrailing) {
                        PredictionLabelOverlay(prediction: appModel.prediction)
                    }
                PredictionChart(probabilities: appModel.prediction.probabilities, isVertical: !isLandscape)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onGeometryChange(for: Bool.self) { $0.size.width > $0.size.height } action: { isLandscape = $0 }
            .task {
                await appModel.findTrainedModels()
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    NavigationLink("ML Models") {
                        MLModelListView()
                    }
                }
            }
        }
    }
}

private struct PredictionChart: View {
    let probabilities: [String: Double]
    let isVertical: Bool

    private var data: [(label: String, probability: Double)] {
        probabilities.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    var body: some View {
        ScrollView(isVertical ? .horizontal : .vertical) {
            Chart(data, id: \.label) { item in
                if isVertical {
                    BarMark(x: .value("Category", item.label), y: .value("Probability", item.probability))
                } else {
                    BarMark(x: .value("Probability", item.probability), y: .value("Category", item.label))
                }
            }
            .confidenceScale(isVertical: isVertical)
            .animation(.easeIn, value: probabilities)
            .foregroundStyle(Color.accentColor)
            .modifier(ChartViewStyle())
        }
    }
}

private extension View {
    @ViewBuilder
    func confidenceScale(isVertical: Bool) -> some View {
        if isVertical {
            chartYScale(domain: 0...1).chartYAxisLabel("Confidence")
        } else {
            chartXScale(domain: 0...1).chartXAxisLabel("Confidence")
        }
    }
}

#Preview {
    DebugModeView()
        .environment(AppModel())
}
