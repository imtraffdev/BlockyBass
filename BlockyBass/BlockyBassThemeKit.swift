import SwiftUI

enum BlockyBassTheme {
    static let navy = Color(red: 0.05, green: 0.11, blue: 0.22)
    static let deep = Color(red: 0.02, green: 0.07, blue: 0.14)
    static let water = Color(red: 0.06, green: 0.43, blue: 0.66)
    static let cyan = Color(red: 0.18, green: 0.82, blue: 0.95)
    static let yellow = Color(red: 1.00, green: 0.75, blue: 0.13)
    static let red = Color(red: 0.95, green: 0.19, blue: 0.16)
    static let green = Color(red: 0.20, green: 0.72, blue: 0.33)
    static let cream = Color(red: 0.98, green: 0.96, blue: 0.86)
    static let panel = Color(red: 0.08, green: 0.16, blue: 0.27)
    static let raised = Color(red: 0.12, green: 0.23, blue: 0.34)
    static let line = Color.white.opacity(0.13)
    static let muted = Color(red: 0.67, green: 0.78, blue: 0.86)
    static let frost = Color(red: 0.94, green: 0.98, blue: 1.00)
    static let abyss = Color(red: 0.01, green: 0.04, blue: 0.08)
    static let good = Color(red: 0.40, green: 0.94, blue: 0.55)
    static let warning = Color(red: 1.00, green: 0.38, blue: 0.25)
}

struct BlockyBassFrozenLakeBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [BlockyBassTheme.deep, BlockyBassTheme.navy, Color(red: 0.05, green: 0.29, blue: 0.45)], startPoint: .top, endPoint: .bottom)
            BlockyBassStudPattern()
                .opacity(0.23)
            VStack {
                Spacer()
                Rectangle()
                    .fill(LinearGradient(colors: [BlockyBassTheme.water.opacity(0.35), BlockyBassTheme.cyan.opacity(0.12)], startPoint: .top, endPoint: .bottom))
                    .frame(height: 170)
                    .overlay(BlockyBassWaveLines().opacity(0.34))
            }
        }
        .ignoresSafeArea()
    }
}

struct BlockyBassStudPattern: View {
    var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                let step: CGFloat = 42
                for x in stride(from: CGFloat(18), through: size.width + step, by: step) {
                    for y in stride(from: CGFloat(24), through: size.height + step, by: step) {
                        let rect = CGRect(x: x, y: y, width: 11, height: 11)
                        context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.16)))
                        context.stroke(Path(ellipseIn: rect.insetBy(dx: -2, dy: -2)), with: .color(.black.opacity(0.12)), lineWidth: 1)
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

struct BlockyBassWaveLines: View {
    var body: some View {
        Canvas { context, size in
            for index in 0..<7 {
                var path = Path()
                let y = CGFloat(index) * 24 + 18
                path.move(to: CGPoint(x: 0, y: y))
                for x in stride(from: CGFloat(0), through: size.width, by: 24) {
                    path.addQuadCurve(to: CGPoint(x: x + 24, y: y), control: CGPoint(x: x + 12, y: y + (index.isMultiple(of: 2) ? 7 : -7)))
                }
                context.stroke(path, with: .color(BlockyBassTheme.cyan.opacity(0.4)), lineWidth: 2)
            }
        }
    }
}

struct BlockyBassSplashView: View {
    var stage: Int
    var progress: Double
    var isOffline = false

    private var message: String {
        if isOffline { return "Building offline dock" }
        return ["Sorting bricks", "Snapping the dock", "Tuning the rod", "Opening Brick Bay"][min(stage, 3)]
    }

    var body: some View {
        ZStack {
            BlockyBassFrozenLakeBackground()
            VStack(spacing: 22) {
                Image("BlockyBassLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 285)
                    .shadow(color: BlockyBassTheme.red.opacity(0.38), radius: 18, y: 10)
                ZStack {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(BlockyBassTheme.panel.opacity(0.78))
                        .frame(height: 190)
                        .overlay(RoundedRectangle(cornerRadius: 28).stroke(BlockyBassTheme.line, lineWidth: 1))
                    HStack(alignment: .bottom, spacing: 8) {
                        Image("BlockyBassBuilder")
                            .resizable()
                            .scaledToFit()
                            .frame(height: 156)
                        VStack(alignment: .leading, spacing: 10) {
                            Image("BlockyBassRod")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 88, height: 70)
                                .rotationEffect(.degrees(-16))
                            Text(message)
                                .font(.system(size: 17, weight: .black))
                            ProgressView(value: progress)
                                .tint(BlockyBassTheme.yellow)
                        }
                    }
                    .padding(16)
                }
                .padding(.horizontal, 24)
            }
        }
    }
}
