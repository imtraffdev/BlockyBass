import SwiftUI
import WebKit

struct BlockyBassAppShell: View {
    @EnvironmentObject private var BlockyBassStore: BlockyBassLocalStore
    var BlockyBassShowToast: (String) -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            BlockyBassFrozenLakeBackground()
            Group {
                switch BlockyBassStore.BlockyBassState.selectedTab {
                case .dock:
                    BlockyBassDockScreen(BlockyBassShowToast: BlockyBassShowToast)
                case .cast:
                    BlockyBassCastScreen(BlockyBassShowToast: BlockyBassShowToast)
                case .build:
                    BlockyBassBuildScreen(BlockyBassShowToast: BlockyBassShowToast)
                case .fishBook:
                    BlockyBassFishBookScreen(BlockyBassShowToast: BlockyBassShowToast)
                case .profile:
                    BlockyBassProfileScreen(BlockyBassShowToast: BlockyBassShowToast)
                }
            }
            .safeAreaInset(edge: .bottom) {
                BlockyBassTabBar()
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                    .padding(.bottom, 8)
                    .background(.ultraThinMaterial)
            }
        }
    }
}

struct BlockyBassTabBar: View {
    @EnvironmentObject private var BlockyBassStore: BlockyBassLocalStore

    var body: some View {
        HStack(spacing: 8) {
            ForEach(BlockyBassTab.allCases) { tab in
                Button {
                    BlockyBassStore.BlockyBassSelectTab(tab)
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 18, weight: .black))
                        Text(tab.rawValue)
                            .font(.system(size: 10, weight: .black))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(BlockyBassStore.BlockyBassState.selectedTab == tab ? BlockyBassTheme.abyss : BlockyBassTheme.frost.opacity(0.76))
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .background(BlockyBassStore.BlockyBassState.selectedTab == tab ? BlockyBassTheme.yellow : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.12), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct BlockyBassDockScreen: View {
    @EnvironmentObject private var BlockyBassStore: BlockyBassLocalStore
    var BlockyBassShowToast: (String) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                BlockyBassHeader(title: "Blocky Bass", subtitle: "BUILD. CAST. COLLECT.", balance: BlockyBassStore.BlockyBassBrickText)

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 16) {
                        Image("BlockyBassLogo")
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 195)
                        Text("Your brick dock is open. Tune the cast, collect block fish, and use bricks to build better fishing spots.")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(BlockyBassTheme.muted)
                        Button {
                            BlockyBassStore.BlockyBassSelectTab(.cast)
                        } label: {
                            Label("Start Casting", systemImage: "scope")
                        }
                        .buttonStyle(BlockyBassPrimaryButtonStyle())
                    }
                    Image("BlockyBassBuilder")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 112)
                }
                    .padding(16)
                    .padding(.bottom, 10)
                    .BlockyBassPanel(cornerRadius: 24)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    BlockyBassStatTile(title: "Level", value: "\(BlockyBassStore.BlockyBassState.level)", icon: "star.fill", color: BlockyBassTheme.yellow)
                    BlockyBassStatTile(title: "Collection", value: "\(BlockyBassStore.BlockyBassCollectionPercent)%", icon: "book.fill", color: BlockyBassTheme.cyan)
                    BlockyBassStatTile(title: "Catches", value: "\(BlockyBassStore.BlockyBassState.stats.catches)", icon: "fish.fill", color: BlockyBassTheme.green)
                    BlockyBassStatTile(title: "Perfect Casts", value: "\(BlockyBassStore.BlockyBassState.stats.perfectCasts)", icon: "scope", color: BlockyBassTheme.red)
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Today's Brick Crate")
                            .font(.system(size: 19, weight: .black))
                        Spacer()
                        BlockyBassSmallPill(text: BlockyBassStore.BlockyBassCanClaimDaily ? "READY" : "CLAIMED", color: BlockyBassStore.BlockyBassCanClaimDaily ? BlockyBassTheme.good : BlockyBassTheme.muted)
                    }
                    Text("Open one daily crate for extra building bricks. No purchases, no payments, just local game progress.")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(BlockyBassTheme.muted)
                    Button {
                        BlockyBassShowToast(BlockyBassStore.BlockyBassClaimDailyReward())
                    } label: {
                        Label("Open Daily Crate", systemImage: "shippingbox.fill")
                    }
                    .buttonStyle(BlockyBassSecondaryButtonStyle())
                }
                .padding(16)
                .BlockyBassPanel()

                BlockyBassRecentCatches()
            }
            .padding(16)
            .padding(.bottom, 118)
        }
        .scrollIndicators(.hidden)
    }
}

private enum BlockyBassCastPhase: String {
    case ready = "Ready"
    case power = "Lock Power"
    case aim = "Lock Aim"
    case tension = "Set Hook"
    case resolving = "Reeling"

    var buttonTitle: String {
        switch self {
        case .ready: return "Start Cast"
        case .power: return "Lock Power"
        case .aim: return "Lock Aim"
        case .tension: return "Set Hook"
        case .resolving: return "Reeling..."
        }
    }

    var guideText: String {
        switch self {
        case .ready: return "Tap Start Cast, then stop each moving meter inside the highlighted brick zone."
        case .power: return "Stop near the red zone for a long throw."
        case .aim: return "Stop near the yellow zone to land on the selected habitat."
        case .tension: return "Set the hook while the line tension sits in the green zone."
        case .resolving: return "The dock is checking the catch."
        }
    }
}

struct BlockyBassCastScreen: View {
    @EnvironmentObject private var BlockyBassStore: BlockyBassLocalStore
    @State private var BlockyBassPower = 0.58
    @State private var BlockyBassAim = 0.50
    @State private var BlockyBassTension = 0.44
    @State private var BlockyBassPhase = BlockyBassCastPhase.ready
    @State private var BlockyBassIsCasting = false
    @State private var BlockyBassResult: BlockyBassCastResult?
    @State private var BlockyBassMeterDirection = 1.0
    var BlockyBassShowToast: (String) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                BlockyBassHeader(title: "Cast Lab", subtitle: "TUNE YOUR THROW", balance: BlockyBassStore.BlockyBassBrickText)

                VStack(spacing: 14) {
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 28)
                            .fill(LinearGradient(colors: [BlockyBassTheme.water.opacity(0.70), BlockyBassTheme.navy], startPoint: .top, endPoint: .bottom))
                            .frame(height: 260)
                            .overlay(BlockyBassStudPattern().opacity(0.23))
                            .overlay(RoundedRectangle(cornerRadius: 28).stroke(BlockyBassTheme.line, lineWidth: 1))

                        HStack(alignment: .bottom) {
                            Image("BlockyBassBuilder")
                                .resizable()
                                .scaledToFit()
                                .frame(height: 190)
                            Spacer()
                            VStack(spacing: 16) {
                                Image("BlockyBassRod")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 132, height: 110)
                                    .rotationEffect(.degrees(BlockyBassIsCasting ? -34 : -12))
                                    .animation(.spring(response: 0.32, dampingFraction: 0.58), value: BlockyBassIsCasting)
                                if let BlockyBassResult, let fish = BlockyBassResult.fish {
                                    Image(fish.imageName)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 120, height: 92)
                                        .transition(.scale.combined(with: .opacity))
                                } else if BlockyBassResult?.didCatch == false {
                                    Image(systemName: "water.waves")
                                        .font(.system(size: 58, weight: .black))
                                        .foregroundStyle(BlockyBassTheme.cyan.opacity(0.75))
                                        .frame(width: 120, height: 92)
                                        .transition(.scale.combined(with: .opacity))
                                }
                            }
                        }
                        .padding(18)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(BlockyBassPhase.rawValue)
                                .font(.system(size: 18, weight: .black))
                            Spacer()
                            BlockyBassSmallPill(text: "\(BlockyBassEstimatedAccuracy)%", color: BlockyBassPhase == .ready ? BlockyBassTheme.muted : BlockyBassTheme.good)
                        }
                        Text(BlockyBassPhase.guideText)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(BlockyBassTheme.muted)
                        BlockyBassCastMeter(title: "Power", value: BlockyBassPower, target: 0.72, targetWidth: 0.18, color: BlockyBassTheme.red, isActive: BlockyBassPhase == .power)
                        BlockyBassCastMeter(title: "Aim", value: BlockyBassAim, target: 0.48, targetWidth: 0.16, color: BlockyBassTheme.yellow, isActive: BlockyBassPhase == .aim)
                        BlockyBassCastMeter(title: "Line Tension", value: BlockyBassTension, target: 0.62, targetWidth: 0.20, color: BlockyBassTheme.green, isActive: BlockyBassPhase == .tension)
                    }

                    Picker("Habitat", selection: Binding(get: {
                        BlockyBassStore.BlockyBassState.selectedHabitat
                    }, set: {
                        BlockyBassStore.BlockyBassSelectHabitat($0)
                    })) {
                        ForEach(BlockyBassHabitats, id: \.self) { habitat in
                            Text(habitat).tag(habitat)
                        }
                    }
                    .pickerStyle(.segmented)

                    Button {
                        BlockyBassAdvanceCastPhase()
                    } label: {
                        Label(BlockyBassPhase.buttonTitle, systemImage: BlockyBassPhase == .resolving ? "hourglass" : "scope")
                    }
                    .buttonStyle(BlockyBassPrimaryButtonStyle())
                    .disabled(BlockyBassPhase == .resolving)
                }
                .padding(16)
                .BlockyBassPanel(cornerRadius: 24)

                if let BlockyBassResult {
                    BlockyBassCatchResultCard(result: BlockyBassResult)
                }
            }
            .padding(16)
            .padding(.bottom, 92)
        }
        .scrollIndicators(.hidden)
    }

    private var BlockyBassEstimatedAccuracy: Int {
        let powerScore = max(0, 1 - abs(BlockyBassPower - 0.72) / 0.72)
        let aimScore = max(0, 1 - abs(BlockyBassAim - 0.48) / 0.52)
        let tensionScore = max(0, 1 - abs(BlockyBassTension - 0.62) / 0.62)
        return min(100, max(18, Int((powerScore * 42 + aimScore * 33 + tensionScore * 22).rounded())))
    }

    private func BlockyBassAdvanceCastPhase() {
        guard !BlockyBassIsCasting else { return }
        switch BlockyBassPhase {
        case .ready:
            BlockyBassResult = nil
            BlockyBassPower = 0.12
            BlockyBassAim = 0.88
            BlockyBassTension = 0.18
            BlockyBassMeterDirection = 1
            BlockyBassPhase = .power
            BlockyBassRunMeter(for: .power, speed: 0.035)
        case .power:
            BlockyBassPhase = .aim
            BlockyBassMeterDirection = -1
            BlockyBassRunMeter(for: .aim, speed: 0.029)
        case .aim:
            BlockyBassPhase = .tension
            BlockyBassMeterDirection = 1
            BlockyBassRunMeter(for: .tension, speed: 0.041)
        case .tension:
            BlockyBassResolveCast()
        case .resolving:
            break
        }
        BlockyBassHaptics.BlockyBassTap(enabled: BlockyBassStore.BlockyBassState.haptics)
    }

    private func BlockyBassRunMeter(for phase: BlockyBassCastPhase, speed: Double) {
        Task {
            while await MainActor.run(body: { BlockyBassPhase == phase }) {
                await MainActor.run {
                    switch phase {
                    case .power:
                        BlockyBassPower = BlockyBassNextMeterValue(BlockyBassPower, speed: speed)
                    case .aim:
                        BlockyBassAim = BlockyBassNextMeterValue(BlockyBassAim, speed: speed)
                    case .tension:
                        BlockyBassTension = BlockyBassNextMeterValue(BlockyBassTension, speed: speed)
                    default:
                        break
                    }
                }
                try? await Task.sleep(nanoseconds: BlockyBassStore.BlockyBassState.reducedMotion ? 16_000_000 : 24_000_000)
            }
        }
    }

    private func BlockyBassNextMeterValue(_ value: Double, speed: Double) -> Double {
        var next = value + speed * BlockyBassMeterDirection
        if next >= 1 {
            next = 1
            BlockyBassMeterDirection = -1
        } else if next <= 0 {
            next = 0
            BlockyBassMeterDirection = 1
        }
        return next
    }

    private func BlockyBassResolveCast() {
        guard !BlockyBassIsCasting else { return }
        BlockyBassIsCasting = true
        BlockyBassPhase = .resolving
        BlockyBassHaptics.BlockyBassTap(enabled: BlockyBassStore.BlockyBassState.haptics)
        Task {
            try? await Task.sleep(nanoseconds: BlockyBassStore.BlockyBassState.reducedMotion ? 220_000_000 : 720_000_000)
            let result = await MainActor.run {
                BlockyBassStore.BlockyBassMakeCast(power: BlockyBassPower, aim: BlockyBassAim, tension: BlockyBassTension)
            }
            await MainActor.run {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    BlockyBassResult = result
                    BlockyBassIsCasting = false
                    BlockyBassPhase = .ready
                }
                BlockyBassShowToast(result.message)
                BlockyBassHaptics.BlockyBassSuccess(enabled: BlockyBassStore.BlockyBassState.haptics)
            }
        }
    }
}

struct BlockyBassBuildScreen: View {
    @EnvironmentObject private var BlockyBassStore: BlockyBassLocalStore
    @State private var BlockyBassConfirmItem: BlockyBassBuildItem?
    var BlockyBassShowToast: (String) -> Void

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 16) {
                    BlockyBassHeader(title: "Build Plan", subtitle: "UPGRADE THE DOCK", balance: BlockyBassStore.BlockyBassBrickText)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Dock Blueprint")
                            .font(.system(size: 20, weight: .black))
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(BlockyBassBuildItem.allCases) { item in
                                BlockyBassBuildCard(item: item) {
                                    BlockyBassConfirmItem = item
                                }
                            }
                        }
                    }
                    .padding(16)
                    .BlockyBassPanel()
                }
                .padding(16)
                .padding(.bottom, 92)
            }
            .scrollIndicators(.hidden)

            if let item = BlockyBassConfirmItem {
                BlockyBassConfirmBuildOverlay(item: item, isPresented: $BlockyBassConfirmItem) {
                    BlockyBassShowToast(BlockyBassStore.BlockyBassUpgrade(item))
                }
            }
        }
    }
}

struct BlockyBassFishBookScreen: View {
    @EnvironmentObject private var BlockyBassStore: BlockyBassLocalStore
    var BlockyBassShowToast: (String) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                BlockyBassHeader(title: "Fish Book", subtitle: "COLLECT BLOCK SPECIES", balance: BlockyBassStore.BlockyBassBrickText)
                ForEach(BlockyBassFishCatalog) { fish in
                    let count = BlockyBassStore.BlockyBassState.ownedFishCounts[fish.id] ?? 0
                    HStack(spacing: 13) {
                        Image(fish.imageName)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 82, height: 70)
                            .opacity(count > 0 ? 1 : 0.34)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(fish.name)
                                    .font(.system(size: 17, weight: .black))
                                Spacer()
                                BlockyBassSmallPill(text: fish.rarity.rawValue, color: BlockyBassRarityColor(fish.rarity))
                            }
                            Text(fish.description)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(BlockyBassTheme.muted)
                            HStack {
                                Text("Habitat: \(fish.habitat)")
                                Spacer()
                                Text("Caught: \(count)")
                            }
                            .font(.system(size: 11, weight: .black))
                            .foregroundStyle(BlockyBassTheme.cyan)
                        }
                    }
                    .padding(14)
                    .BlockyBassPanel()
                }
            }
            .padding(16)
            .padding(.bottom, 92)
        }
        .scrollIndicators(.hidden)
    }
}

struct BlockyBassProfileScreen: View {
    @EnvironmentObject private var BlockyBassStore: BlockyBassLocalStore
    @State private var BlockyBassShowSettings = false
    var BlockyBassShowToast: (String) -> Void

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 16) {
                    BlockyBassHeader(title: "Profile", subtitle: "PLAYER PROGRESS", balance: BlockyBassStore.BlockyBassBrickText)
                    VStack(spacing: 10) {
                        Image("BlockyBassBuilder")
                            .resizable()
                            .scaledToFit()
                            .frame(height: 150)
                        Text("Brick Angler")
                            .font(.system(size: 26, weight: .black))
                        ProgressView(value: Double(BlockyBassStore.BlockyBassState.xp), total: Double(BlockyBassStore.BlockyBassXPToNextLevel))
                            .tint(BlockyBassTheme.yellow)
                        Text("Level \(BlockyBassStore.BlockyBassState.level) · \(BlockyBassStore.BlockyBassState.xp)/\(BlockyBassStore.BlockyBassXPToNextLevel) XP")
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(BlockyBassTheme.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(16)
                    .BlockyBassPanel()

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        BlockyBassStatTile(title: "Casts", value: "\(BlockyBassStore.BlockyBassState.stats.casts)", icon: "paperplane.fill", color: BlockyBassTheme.cyan)
                        BlockyBassStatTile(title: "Rare Catches", value: "\(BlockyBassStore.BlockyBassState.stats.rareCatches)", icon: "sparkles", color: BlockyBassTheme.yellow)
                        BlockyBassStatTile(title: "Biggest", value: "\(String(format: "%.1f", BlockyBassStore.BlockyBassState.stats.biggestLength)) cm", icon: "ruler.fill", color: BlockyBassTheme.green)
                        BlockyBassStatTile(title: "Bricks Earned", value: "\(BlockyBassStore.BlockyBassState.stats.bricksEarned)", icon: "cube.fill", color: BlockyBassTheme.red)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Achievements")
                            .font(.system(size: 20, weight: .black))
                        ForEach(BlockyBassStore.BlockyBassState.challenges) { challenge in
                            HStack {
                                Image(systemName: challenge.isClaimed ? "checkmark.seal.fill" : "seal.fill")
                                    .foregroundStyle(challenge.isClaimed ? BlockyBassTheme.good : BlockyBassTheme.yellow)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(challenge.id.rawValue)
                                        .font(.system(size: 13, weight: .black))
                                    Text("\(challenge.progress)/\(challenge.id.target) · reward \(challenge.id.reward) bricks")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(BlockyBassTheme.muted)
                                }
                                Spacer()
                                Button(challenge.isClaimed ? "Claimed" : (challenge.isComplete ? "Claim" : "Open")) {
                                    BlockyBassShowToast(BlockyBassStore.BlockyBassClaimChallenge(challenge.id))
                                }
                                .font(.system(size: 11, weight: .black))
                                .disabled(!challenge.isComplete || challenge.isClaimed)
                            }
                            .padding(12)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    .padding(16)
                    .BlockyBassPanel()

                    Button {
                        BlockyBassShowSettings = true
                    } label: {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
                    .buttonStyle(BlockyBassSecondaryButtonStyle())
                }
                .padding(16)
                .padding(.bottom, 92)
            }
            .scrollIndicators(.hidden)

            if BlockyBassShowSettings {
                BlockyBassSettingsModal(isPresented: $BlockyBassShowSettings)
            }
        }
    }
}

struct BlockyBassStatTile: View {
    var title: String
    var value: String
    var icon: String
    var color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 24, weight: .black))
            Text(title)
                .font(.system(size: 11, weight: .black))
                .foregroundStyle(BlockyBassTheme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .BlockyBassPanel()
    }
}

struct BlockyBassSliderRow: View {
    var title: String
    @Binding var value: Double
    var color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(title)
                    .font(.system(size: 13, weight: .black))
                Spacer()
                Text("\(Int(value * 100))%")
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(color)
            }
            Slider(value: $value, in: 0...1)
                .tint(color)
        }
    }
}

struct BlockyBassCastMeter: View {
    var title: String
    var value: Double
    var target: Double
    var targetWidth: Double
    var color: Color
    var isActive: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .black))
                Spacer()
                Text("\(Int(value * 100))%")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(isActive ? color : BlockyBassTheme.muted)
            }
            GeometryReader { proxy in
                let width = proxy.size.width
                let targetX = max(0, min(width, width * target))
                let targetPixelWidth = max(34, width * targetWidth)
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 9)
                        .fill(Color.black.opacity(0.28))
                    RoundedRectangle(cornerRadius: 9)
                        .fill(color.opacity(0.28))
                        .frame(width: targetPixelWidth)
                        .offset(x: max(0, min(width - targetPixelWidth, targetX - targetPixelWidth / 2)))
                    RoundedRectangle(cornerRadius: 9)
                        .fill(LinearGradient(colors: [color, color.opacity(0.55)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(8, width * value))
                    Capsule()
                        .fill(BlockyBassTheme.frost)
                        .frame(width: 13, height: 28)
                        .shadow(color: isActive ? color.opacity(0.6) : .clear, radius: 9)
                        .offset(x: max(0, min(width - 13, width * value - 6.5)))
                }
            }
            .frame(height: 28)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(isActive ? color.opacity(0.65) : BlockyBassTheme.line, lineWidth: 1.2))
        }
    }
}

struct BlockyBassCatchResultCard: View {
    var result: BlockyBassCastResult

    var body: some View {
        HStack(spacing: 14) {
            if let fish = result.fish {
                Image(fish.imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 110, height: 86)
            } else {
                Image(systemName: "water.waves")
                    .font(.system(size: 42, weight: .black))
                    .foregroundStyle(BlockyBassTheme.cyan)
                    .frame(width: 110, height: 86)
            }
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(result.fish?.name ?? "Line Slipped")
                        .font(.system(size: 20, weight: .black))
                    if result.isNewSpecies {
                        BlockyBassSmallPill(text: "NEW", color: BlockyBassTheme.good)
                    }
                }
                Text(result.didCatch ? "\(result.fish?.rarity.rawValue ?? "Catch") · \(String(format: "%.1f", result.length)) cm · \(result.accuracy)% accuracy" : "No catch · \(result.accuracy)% accuracy")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(BlockyBassTheme.muted)
                Text(result.didCatch ? "+\(result.bricks) bricks · +\(result.xp) XP" : "+\(result.xp) practice XP")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(result.didCatch ? BlockyBassTheme.yellow : BlockyBassTheme.cyan)
            }
            Spacer()
        }
        .padding(16)
        .BlockyBassPanel()
    }
}

struct BlockyBassBuildCard: View {
    @EnvironmentObject private var BlockyBassStore: BlockyBassLocalStore
    var item: BlockyBassBuildItem
    var action: () -> Void

    var body: some View {
        let level = BlockyBassStore.BlockyBassState.buildLevels[item] ?? 0
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: item.icon)
                .font(.system(size: 24, weight: .black))
                .foregroundStyle(BlockyBassTheme.yellow)
            Text(item.rawValue)
                .font(.system(size: 15, weight: .black))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(item.effect)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(BlockyBassTheme.muted)
                .frame(height: 32, alignment: .top)
            HStack {
                BlockyBassSmallPill(text: "Lv \(level)/5", color: BlockyBassTheme.cyan)
                Spacer()
                Text(level >= 5 ? "Max" : "\(BlockyBassStore.BlockyBassUpgradeCost(for: item))")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(BlockyBassTheme.yellow)
            }
            Button(level >= 5 ? "Complete" : "Upgrade") {
                action()
            }
            .buttonStyle(BlockyBassSecondaryButtonStyle())
            .disabled(level >= 5)
        }
        .padding(14)
        .BlockyBassPanel()
    }
}

struct BlockyBassConfirmBuildOverlay: View {
    @EnvironmentObject private var BlockyBassStore: BlockyBassLocalStore
    var item: BlockyBassBuildItem
    @Binding var isPresented: BlockyBassBuildItem?
    var onConfirm: () -> Void

    var body: some View {
        BlockyBassModalShell(title: "Confirm Upgrade", onClose: { isPresented = nil }) {
            Text("Spend \(BlockyBassStore.BlockyBassUpgradeCost(for: item)) bricks to upgrade \(item.rawValue)?")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(BlockyBassTheme.muted)
            HStack {
                Button("No") { isPresented = nil }
                    .buttonStyle(BlockyBassSecondaryButtonStyle())
                Button("Yes") {
                    onConfirm()
                    isPresented = nil
                }
                .buttonStyle(BlockyBassPrimaryButtonStyle())
            }
        }
    }
}

struct BlockyBassRecentCatches: View {
    @EnvironmentObject private var BlockyBassStore: BlockyBassLocalStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Catches")
                .font(.system(size: 20, weight: .black))
            if BlockyBassStore.BlockyBassState.recentCatches.isEmpty {
                Text("No catches yet. Make your first cast to start the dock log.")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(BlockyBassTheme.muted)
            } else {
                ForEach(BlockyBassStore.BlockyBassState.recentCatches.prefix(4)) { record in
                    let fish = BlockyBassStore.BlockyBassFish(for: record.fishID)
                    HStack {
                        Image(fish.imageName)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 44, height: 34)
                        VStack(alignment: .leading) {
                            Text(fish.name)
                                .font(.system(size: 13, weight: .black))
                            Text("\(String(format: "%.1f", record.length)) cm")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(BlockyBassTheme.muted)
                        }
                        Spacer()
                        Text("+\(record.bricks)")
                            .font(.system(size: 13, weight: .black))
                            .foregroundStyle(BlockyBassTheme.yellow)
                    }
                }
            }
        }
        .padding(16)
        .BlockyBassPanel()
    }
}

struct BlockyBassSettingsModal: View {
    @EnvironmentObject private var BlockyBassStore: BlockyBassLocalStore
    @Binding var isPresented: Bool
    @State private var BlockyBassShowPolicy = false

    var body: some View {
        ZStack {
            BlockyBassModalShell(title: "Settings", onClose: { isPresented = false }) {
                Toggle("Sound effects", isOn: $BlockyBassStore.BlockyBassState.sounds)
                Toggle("Haptics", isOn: $BlockyBassStore.BlockyBassState.haptics)
                Toggle("Reduced motion", isOn: $BlockyBassStore.BlockyBassState.reducedMotion)
                Button {
                    BlockyBassShowPolicy = true
                } label: {
                    Label("Open website", systemImage: "lock.doc.fill")
                }
                .buttonStyle(BlockyBassSecondaryButtonStyle())
                Text("Blocky Bass is a casual collection game with local progress and virtual bricks only.")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(BlockyBassTheme.muted)
            }
            if BlockyBassShowPolicy, let url = URL(string: "https://blockybassl.biz") {
                BlockyBassPolicyWebOverlay(url: url) {
                    BlockyBassShowPolicy = false
                }
            }
        }
    }
}

struct BlockyBassPolicyWebOverlay: View {
    var url: URL
    var onClose: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            BlockyBassSimpleWebView(url: url)
                .ignoresSafeArea()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(Color.black.opacity(0.72), in: Circle())
            }
            .padding(16)
        }
    }
}

struct BlockyBassSimpleWebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

private func BlockyBassRarityColor(_ rarity: BlockyBassFishRarity) -> Color {
    switch rarity {
    case .common: return BlockyBassTheme.cyan
    case .uncommon: return BlockyBassTheme.green
    case .rare: return BlockyBassTheme.red
    case .epic: return BlockyBassTheme.yellow
    }
}
