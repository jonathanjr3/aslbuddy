import SwiftUI

struct PredictionLabelOverlay: View {
    let prediction: HandPosePrediction

    @ScaledMetric private var size: CGFloat = 80

    var body: some View {
        if !prediction.label.isEmpty {
            RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                .fill(Color.translucentBlack)
                .frame(width: size, height: size)
                .padding()
                .overlay {
                    VStack {
                        Text(prediction.label.capitalized)
                        Text(prediction.confidence, format: .percent.precision(.fractionLength(0)))
                    }
                    .foregroundStyle(.white)
                }
        }
    }
}
