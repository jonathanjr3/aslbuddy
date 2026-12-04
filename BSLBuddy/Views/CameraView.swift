//
//  CameraView.swift
//  BSLBuddy
//
//  Created by Guest 2 on 17/11/2024.
//


import SwiftUI

struct CameraView: View {
    @Environment(AppModel.self) private var appModel
    var showNodes: Bool = false

    private var showWarning: Bool {
        appModel.viewfinderImage != nil && appModel.currentMLModel != nil && !appModel.isHandInFrame
    }

    private var imageSize: CGSize {
        appModel.viewfinderImage.map { CGSize(width: $0.width, height: $0.height) } ?? .zero
    }

    var body: some View {
        ViewfinderView(image: appModel.viewfinderImage)
            .overlay {
                if showNodes {
                    HandPoseNodeOverlay(size: imageSize, points: appModel.prediction.joints ?? [])
                }
            }
            .overlay {
                if showWarning {
                    CameraFrameOverlay()
                        .animation(.default, value: appModel.isHandInFrame)
                }
            }
            .task {
                await appModel.camera.start()
            }
            .onAppear {
                appModel.cameraViewAppeared()
            }
            .onDisappear {
                appModel.cameraViewDisappeared()
            }
    }
}

#Preview {
    CameraView(showNodes: true)
        .environment(AppModel())
}
