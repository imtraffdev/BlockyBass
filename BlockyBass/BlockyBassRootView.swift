import SwiftUI

struct BlockyBassRootView: View {
    @State private var BlockyBassLaunchStage = 0
    @State private var BlockyBassLaunchProgress = 0.0
    @State private var BlockyBassLaunchDestinationState: BlockyBassLaunchDestination?
    @State private var BlockyBassDidStartLaunch = false
    @State private var BlockyBassToast: String?

    var body: some View {
        ZStack {
            BlockyBassFrozenLakeBackground()

            if let destination = BlockyBassLaunchDestinationState {
                switch destination {
                case .native:
                    BlockyBassAppShell(BlockyBassShowToast: BlockyBassShowToast)
                        .transition(.opacity)
                case .web(let url):
                    BlockyBassGateWebContainer(url: url) {
                        var transaction = Transaction()
                        transaction.disablesAnimations = true
                        withTransaction(transaction) {
                            BlockyBassLaunchDestinationState = .native
                        }
                    }
                    .transition(.opacity)
                case .offline:
                    BlockyBassSplashView(stage: BlockyBassLaunchStage, progress: BlockyBassLaunchProgress, isOffline: true)
                }
            } else {
                BlockyBassSplashView(stage: BlockyBassLaunchStage, progress: BlockyBassLaunchProgress)
            }
        }
        .animation(.easeInOut(duration: 0.22), value: BlockyBassLaunchDestinationState)
        .overlay(alignment: .bottom) {
            if let BlockyBassToast {
                BlockyBassToastView(text: BlockyBassToast)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .foregroundStyle(BlockyBassTheme.frost)
        .tint(BlockyBassTheme.cyan)
        .preferredColorScheme(.dark)
        .task { await BlockyBassRunLaunchGate() }
    }

    private func BlockyBassRunLaunchGate() async {
        guard !BlockyBassDidStartLaunch else { return }
        BlockyBassDidStartLaunch = true
        async let splash: Void = BlockyBassRunSplashSequence()
        async let gate = BlockyBassRemoteGate.BlockyBassResolveDestination()
        let destination = await gate
        _ = await splash
        withAnimation { BlockyBassLaunchDestinationState = destination }
    }

    private func BlockyBassRunSplashSequence() async {
        for step in 0...28 {
            await MainActor.run {
                BlockyBassLaunchProgress = Double(step) / 28.0
                BlockyBassLaunchStage = min(3, step / 7)
            }
            try? await Task.sleep(nanoseconds: 54_000_000)
        }
        try? await Task.sleep(nanoseconds: 240_000_000)
    }

    private func BlockyBassShowToast(_ text: String) {
        withAnimation { BlockyBassToast = text }
        Task {
            try? await Task.sleep(nanoseconds: 1_700_000_000)
            await MainActor.run {
                withAnimation {
                    if BlockyBassToast == text { BlockyBassToast = nil }
                }
            }
        }
    }
}
