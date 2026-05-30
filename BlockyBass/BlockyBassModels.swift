import Foundation

enum BlockyBassLaunchDestination: Equatable {
    case native
    case web(URL)
    case offline
}

enum BlockyBassTab: String, CaseIterable, Identifiable, Codable {
    case dock = "Dock"
    case cast = "Cast"
    case build = "Build"
    case fishBook = "Fish Book"
    case profile = "Profile"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dock: return "square.grid.2x2.fill"
        case .cast: return "scope"
        case .build: return "hammer.fill"
        case .fishBook: return "book.closed.fill"
        case .profile: return "person.crop.circle.fill"
        }
    }
}

enum BlockyBassFishRarity: String, Codable, CaseIterable {
    case common = "Common"
    case uncommon = "Uncommon"
    case rare = "Rare"
    case epic = "Epic"

    var colorName: String {
        switch self {
        case .common: return "blue"
        case .uncommon: return "green"
        case .rare: return "red"
        case .epic: return "gold"
        }
    }
}

struct BlockyBassFish: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let rarity: BlockyBassFishRarity
    let habitat: String
    let imageName: String
    let description: String
    let baseXP: Int
    let brickReward: Int
}

enum BlockyBassBuildItem: String, CaseIterable, Identifiable, Codable {
    case castingPier = "Casting Pier"
    case baitBench = "Bait Bench"
    case colorBuoys = "Color Buoys"
    case miniAquarium = "Mini Aquarium"
    case photoStand = "Photo Stand"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .castingPier: return "water.waves"
        case .baitBench: return "shippingbox.fill"
        case .colorBuoys: return "circle.hexagongrid.fill"
        case .miniAquarium: return "drop.fill"
        case .photoStand: return "camera.fill"
        }
    }

    var effect: String {
        switch self {
        case .castingPier: return "Better cast accuracy"
        case .baitBench: return "More bricks from catches"
        case .colorBuoys: return "Higher rare fish chance"
        case .miniAquarium: return "Collection XP boost"
        case .photoStand: return "More achievement progress"
        }
    }
}

enum BlockyBassChallengeID: String, CaseIterable, Identifiable, Codable {
    case firstCast = "Make your first cast"
    case fiveCatches = "Catch 5 fish"
    case rareCatch = "Catch a rare fish"
    case buildUpgrade = "Upgrade one build item"
    case openBook = "Open the Fish Book"

    var id: String { rawValue }

    var target: Int {
        switch self {
        case .firstCast, .rareCatch, .buildUpgrade, .openBook: return 1
        case .fiveCatches: return 5
        }
    }

    var reward: Int {
        switch self {
        case .firstCast: return 120
        case .fiveCatches: return 260
        case .rareCatch: return 360
        case .buildUpgrade: return 220
        case .openBook: return 140
        }
    }
}

struct BlockyBassChallenge: Identifiable, Codable {
    let id: BlockyBassChallengeID
    var progress: Int
    var isClaimed: Bool

    var isComplete: Bool { progress >= id.target }
}

struct BlockyBassStats: Codable {
    var casts = 0
    var catches = 0
    var perfectCasts = 0
    var rareCatches = 0
    var biggestLength = 0.0
    var bricksEarned = 0
}

struct BlockyBassCatchRecord: Identifiable, Codable {
    let id: UUID
    let fishID: String
    let length: Double
    let bricks: Int
    let date: Date
}

struct BlockyBassGameState: Codable {
    var bricks = 1_000
    var level = 1
    var xp = 0
    var selectedTab = BlockyBassTab.dock
    var selectedHabitat = "Brick Bay"
    var ownedFishCounts: [String: Int] = [:]
    var bestLengths: [String: Double] = [:]
    var buildLevels: [BlockyBassBuildItem: Int] = Dictionary(uniqueKeysWithValues: BlockyBassBuildItem.allCases.map { ($0, 0) })
    var challenges: [BlockyBassChallenge] = BlockyBassChallengeID.allCases.map { BlockyBassChallenge(id: $0, progress: 0, isClaimed: false) }
    var stats = BlockyBassStats()
    var recentCatches: [BlockyBassCatchRecord] = []
    var sounds = true
    var haptics = true
    var reducedMotion = false
    var lastDailyReward: Date?
}

struct BlockyBassCastResult: Identifiable {
    let id = UUID()
    let fish: BlockyBassFish?
    let accuracy: Int
    let length: Double
    let bricks: Int
    let xp: Int
    let isNewSpecies: Bool
    let didCatch: Bool
    let message: String
}

let BlockyBassFishCatalog: [BlockyBassFish] = [
    BlockyBassFish(id: "yellow_snapper", name: "Yellow Brick Snapper", rarity: .common, habitat: "Brick Bay", imageName: "BlockyBassFishYellow", description: "A bright starter fish that likes shallow studs and clean casts.", baseXP: 40, brickReward: 85),
    BlockyBassFish(id: "red_roundfish", name: "Red Studfin", rarity: .common, habitat: "Brick Bay", imageName: "BlockyBassFishRed", description: "Round, bold, and easy to spot near red buoy blocks.", baseXP: 45, brickReward: 95),
    BlockyBassFish(id: "orange_bobberfish", name: "Orange Bobberfish", rarity: .common, habitat: "Brick Bay", imageName: "BlockyBassFishOrange", description: "A smooth orange swimmer that reacts well to medium power casts.", baseXP: 48, brickReward: 105),
    BlockyBassFish(id: "blue_streamfish", name: "Blue Stream Brickfish", rarity: .uncommon, habitat: "Reed Blocks", imageName: "BlockyBassFishBlue", description: "A glassy blue fish that likes angled throws along the current lane.", baseXP: 68, brickReward: 145),
    BlockyBassFish(id: "green_blockfish", name: "Green Block Bass", rarity: .uncommon, habitat: "Reed Blocks", imageName: "BlockyBassFishGreen", description: "A chunky brick-built bass hiding around plant-colored pieces.", baseXP: 70, brickReward: 150),
    BlockyBassFish(id: "emerald_platefish", name: "Emerald Platefish", rarity: .rare, habitat: "Deep Plate", imageName: "BlockyBassFishEmerald", description: "A rare green plate fish that appears when the line tension is set cleanly.", baseXP: 115, brickReward: 265),
    BlockyBassFish(id: "purple_deepfish", name: "Purple Platefish", rarity: .rare, habitat: "Deep Plate", imageName: "BlockyBassFishPurple", description: "A glossy rare catch that appears after accurate casts.", baseXP: 120, brickReward: 280),
    BlockyBassFish(id: "golden_trophy", name: "Golden Trophy Bass", rarity: .epic, habitat: "Trophy Dock", imageName: "BlockyBassFishGold", description: "A premium-looking collector fish for high-level builders.", baseXP: 190, brickReward: 420)
]

let BlockyBassHabitats = ["Brick Bay", "Reed Blocks", "Deep Plate", "Trophy Dock"]
