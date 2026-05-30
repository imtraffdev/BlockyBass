import Foundation
import SwiftUI

final class BlockyBassLocalStore: ObservableObject {
    private enum BlockyBassKeys {
        static let state = "blockybass_game_state_v2"
    }

    @Published var BlockyBassState: BlockyBassGameState {
        didSet { BlockyBassPersistState() }
    }

    init() {
        BlockyBassState = Self.BlockyBassRestoreState() ?? BlockyBassGameState()
        BlockyBassNormalizeState()
    }

    var BlockyBassBrickText: String {
        BlockyBassState.bricks.formatted()
    }

    var BlockyBassXPToNextLevel: Int {
        max(300, BlockyBassState.level * 300)
    }

    var BlockyBassCanClaimDaily: Bool {
        guard let date = BlockyBassState.lastDailyReward else { return true }
        return !Calendar.current.isDateInToday(date)
    }

    var BlockyBassCollectionPercent: Int {
        let caught = BlockyBassFishCatalog.filter { (BlockyBassState.ownedFishCounts[$0.id] ?? 0) > 0 }.count
        return Int((Double(caught) / Double(BlockyBassFishCatalog.count)) * 100)
    }

    func BlockyBassSelectTab(_ tab: BlockyBassTab) {
        BlockyBassState.selectedTab = tab
        if tab == .fishBook {
            BlockyBassAdvanceChallenge(.openBook, by: 1)
        }
    }

    func BlockyBassSelectHabitat(_ habitat: String) {
        BlockyBassState.selectedHabitat = habitat
    }

    func BlockyBassClaimDailyReward() -> String {
        guard BlockyBassCanClaimDaily else { return "Daily brick crate is already claimed." }
        let reward = 250 + BlockyBassState.level * 25
        BlockyBassState.bricks += reward
        BlockyBassState.stats.bricksEarned += reward
        BlockyBassState.lastDailyReward = Date()
        return "Daily crate opened: +\(reward) bricks."
    }

    func BlockyBassMakeCast(power: Double, aim: Double, tension: Double) -> BlockyBassCastResult {
        let accuracy = BlockyBassAccuracy(power: power, aim: aim, tension: tension)
        let missChance: Int
        switch accuracy {
        case ..<30: missChance = 92
        case 30..<42: missChance = 62
        case 42..<52: missChance = 28
        default: missChance = 0
        }

        BlockyBassState.stats.casts += 1
        BlockyBassAdvanceChallenge(.firstCast, by: 1)

        if missChance > 0 && Int.random(in: 1...100) <= missChance {
            let consolationXP = max(4, accuracy / 3)
            BlockyBassState.xp += consolationXP
            BlockyBassLevelUpIfNeeded()
            return BlockyBassCastResult(
                fish: nil,
                accuracy: accuracy,
                length: 0,
                bricks: 0,
                xp: consolationXP,
                isNewSpecies: false,
                didCatch: false,
                message: "Line slipped. Better timing needed."
            )
        }

        let fish = BlockyBassPickFish(accuracy: accuracy)
        let existingCount = BlockyBassState.ownedFishCounts[fish.id] ?? 0
        let isNew = existingCount == 0
        let length = BlockyBassLength(for: fish, accuracy: accuracy)
        let buildBoost = (BlockyBassState.buildLevels[.baitBench] ?? 0) * 8
        let bricks = fish.brickReward + Int(Double(accuracy) * 1.4) + buildBoost + (isNew ? 80 : 0)
        let xp = fish.baseXP + accuracy / 2 + (isNew ? 60 : 0)

        BlockyBassState.bricks += bricks
        BlockyBassState.xp += xp
        BlockyBassLevelUpIfNeeded()
        BlockyBassState.ownedFishCounts[fish.id] = existingCount + 1
        BlockyBassState.bestLengths[fish.id] = max(BlockyBassState.bestLengths[fish.id] ?? 0, length)
        BlockyBassState.stats.catches += 1
        BlockyBassState.stats.bricksEarned += bricks
        BlockyBassState.stats.biggestLength = max(BlockyBassState.stats.biggestLength, length)
        if accuracy >= 90 { BlockyBassState.stats.perfectCasts += 1 }
        if fish.rarity == .rare || fish.rarity == .epic {
            BlockyBassState.stats.rareCatches += 1
            BlockyBassAdvanceChallenge(.rareCatch, by: 1)
        }
        BlockyBassAdvanceChallenge(.fiveCatches, by: 1)

        let record = BlockyBassCatchRecord(id: UUID(), fishID: fish.id, length: length, bricks: bricks, date: Date())
        BlockyBassState.recentCatches.insert(record, at: 0)
        BlockyBassState.recentCatches = Array(BlockyBassState.recentCatches.prefix(8))

        return BlockyBassCastResult(
            fish: fish,
            accuracy: accuracy,
            length: length,
            bricks: bricks,
            xp: xp,
            isNewSpecies: isNew,
            didCatch: true,
            message: isNew ? "New species added to the Fish Book." : "Catch logged in your collection."
        )
    }

    func BlockyBassUpgradeCost(for item: BlockyBassBuildItem) -> Int {
        let level = BlockyBassState.buildLevels[item] ?? 0
        return 180 + level * 160
    }

    func BlockyBassUpgrade(_ item: BlockyBassBuildItem) -> String {
        let level = BlockyBassState.buildLevels[item] ?? 0
        guard level < 5 else { return "\(item.rawValue) is fully built." }
        let cost = BlockyBassUpgradeCost(for: item)
        guard BlockyBassState.bricks >= cost else { return "Not enough bricks." }
        BlockyBassState.bricks -= cost
        BlockyBassState.buildLevels[item] = level + 1
        BlockyBassAdvanceChallenge(.buildUpgrade, by: 1)
        return "\(item.rawValue) upgraded to level \(level + 1)."
    }

    func BlockyBassClaimChallenge(_ id: BlockyBassChallengeID) -> String {
        guard let index = BlockyBassState.challenges.firstIndex(where: { $0.id == id }) else { return "Challenge not found." }
        guard BlockyBassState.challenges[index].isComplete else { return "Challenge is not complete yet." }
        guard !BlockyBassState.challenges[index].isClaimed else { return "Already claimed." }
        let reward = id.reward
        BlockyBassState.challenges[index].isClaimed = true
        BlockyBassState.bricks += reward
        BlockyBassState.stats.bricksEarned += reward
        return "Challenge reward: +\(reward) bricks."
    }

    func BlockyBassFish(for id: String) -> BlockyBassFish {
        BlockyBassFishCatalog.first(where: { $0.id == id }) ?? BlockyBassFishCatalog[0]
    }

    private func BlockyBassAccuracy(power: Double, aim: Double, tension: Double) -> Int {
        let powerScore = max(0, 1 - abs(power - 0.72) / 0.72)
        let aimScore = max(0, 1 - abs(aim - 0.48) / 0.52)
        let tensionScore = max(0, 1 - abs(tension - 0.62) / 0.62)
        let build = Double(BlockyBassState.buildLevels[.castingPier] ?? 0) * 0.025
        return min(100, max(18, Int((powerScore * 42 + aimScore * 33 + tensionScore * 22 + build * 100).rounded())))
    }

    private func BlockyBassPickFish(accuracy: Int) -> BlockyBassFish {
        let rareBoost = (BlockyBassState.buildLevels[.colorBuoys] ?? 0) * 18
        let roll = Int.random(in: 1...1000) + accuracy + rareBoost
        let available = BlockyBassFishCatalog.filter { fish in
            fish.habitat == BlockyBassState.selectedHabitat || fish.habitat == "Brick Bay" || BlockyBassState.level >= 3
        }
        if roll > 1060 { return available.filter { $0.rarity == .epic }.randomElement() ?? BlockyBassFishCatalog.last! }
        if roll > 910 { return available.filter { $0.rarity == .rare }.randomElement() ?? BlockyBassFishCatalog[6] }
        if roll > 640 { return available.filter { $0.rarity == .uncommon }.randomElement() ?? BlockyBassFishCatalog[3] }
        return available.filter { $0.rarity == .common }.randomElement() ?? BlockyBassFishCatalog[0]
    }

    private func BlockyBassLength(for fish: BlockyBassFish, accuracy: Int) -> Double {
        let base: Double
        switch fish.rarity {
        case .common: base = Double.random(in: 16...31)
        case .uncommon: base = Double.random(in: 28...48)
        case .rare: base = Double.random(in: 42...68)
        case .epic: base = Double.random(in: 64...96)
        }
        let rod = Double(BlockyBassState.buildLevels[.miniAquarium] ?? 0) * 1.5
        return ((base + Double(accuracy) * 0.12 + rod) * 10).rounded() / 10
    }

    private func BlockyBassLevelUpIfNeeded() {
        while BlockyBassState.xp >= BlockyBassXPToNextLevel {
            BlockyBassState.xp -= BlockyBassXPToNextLevel
            BlockyBassState.level += 1
            BlockyBassState.bricks += 150
        }
    }

    private func BlockyBassAdvanceChallenge(_ id: BlockyBassChallengeID, by amount: Int) {
        guard let index = BlockyBassState.challenges.firstIndex(where: { $0.id == id }) else { return }
        guard !BlockyBassState.challenges[index].isClaimed else { return }
        BlockyBassState.challenges[index].progress = min(id.target, BlockyBassState.challenges[index].progress + amount)
    }

    private func BlockyBassNormalizeState() {
        for item in BlockyBassBuildItem.allCases where BlockyBassState.buildLevels[item] == nil {
            BlockyBassState.buildLevels[item] = 0
        }
        for id in BlockyBassChallengeID.allCases where !BlockyBassState.challenges.contains(where: { $0.id == id }) {
            BlockyBassState.challenges.append(BlockyBassChallenge(id: id, progress: 0, isClaimed: false))
        }
    }

    private func BlockyBassPersistState() {
        guard let data = try? JSONEncoder().encode(BlockyBassState) else { return }
        UserDefaults.standard.set(data, forKey: BlockyBassKeys.state)
    }

    private static func BlockyBassRestoreState() -> BlockyBassGameState? {
        guard let data = UserDefaults.standard.data(forKey: BlockyBassKeys.state) else { return nil }
        return try? JSONDecoder().decode(BlockyBassGameState.self, from: data)
    }
}
