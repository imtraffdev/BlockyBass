import SwiftUI
import UIKit
import AudioToolbox

struct BlockyBassHeader: View {
    var title: String
    var subtitle: String
    var balance: String

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 29, weight: .black))
                Text(subtitle)
                    .font(.system(size: 12, weight: .heavy))
                    .tracking(1.2)
                    .foregroundStyle(BlockyBassTheme.cyan)
            }
            Spacer()
            BlockyBassCurrencyPill(balance: balance)
        }
    }
}

struct BlockyBassCurrencyPill: View {
    var balance: String

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: "cube.fill")
            Text(balance)
        }
        .font(.system(size: 13, weight: .black))
        .foregroundStyle(BlockyBassTheme.abyss)
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(BlockyBassTheme.yellow, in: Capsule())
    }
}

struct BlockyBassPanelModifier: ViewModifier {
    var cornerRadius: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .background(BlockyBassTheme.panel.opacity(0.94), in: RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius).stroke(BlockyBassTheme.line, lineWidth: 1))
    }
}

extension View {
    func BlockyBassPanel(cornerRadius: CGFloat = 18) -> some View {
        modifier(BlockyBassPanelModifier(cornerRadius: cornerRadius))
    }

    func BlockyBassInputSurface() -> some View {
        padding(13)
            .background(BlockyBassTheme.raised, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(BlockyBassTheme.line, lineWidth: 1))
    }
}

struct BlockyBassPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .black))
            .foregroundStyle(BlockyBassTheme.abyss)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                LinearGradient(
                    colors: [
                        BlockyBassTheme.yellow.opacity(configuration.isPressed ? 0.72 : 1),
                        BlockyBassTheme.red.opacity(configuration.isPressed ? 0.76 : 1)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 14)
            )
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.28), lineWidth: 1))
    }
}

struct BlockyBassSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .black))
            .foregroundStyle(BlockyBassTheme.frost)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(configuration.isPressed ? BlockyBassTheme.water.opacity(0.72) : BlockyBassTheme.raised, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(BlockyBassTheme.line, lineWidth: 1))
    }
}

struct BlockyBassSmallPill: View {
    var text: String
    var color: Color = BlockyBassTheme.cyan

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .black))
            .foregroundStyle(color)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(color.opacity(0.15), in: Capsule())
    }
}

struct BlockyBassToastView: View {
    var text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(BlockyBassTheme.frost)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(Color.black.opacity(0.82), in: Capsule())
            .overlay(Capsule().stroke(BlockyBassTheme.line))
    }
}

struct BlockyBassModalShell<Content: View>: View {
    var title: String
    var onClose: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            Color.black.opacity(0.58).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(title)
                        .font(.system(size: 22, weight: .black))
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .black))
                            .foregroundStyle(BlockyBassTheme.frost)
                            .frame(width: 34, height: 34)
                            .background(Color.white.opacity(0.10), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                content
            }
            .padding(18)
            .BlockyBassPanel(cornerRadius: 22)
            .padding(18)
        }
    }
}

enum BlockyBassSound {
    static func BlockyBassPlay(_ id: SystemSoundID, enabled: Bool) {
        guard enabled else { return }
        AudioServicesPlaySystemSound(id)
    }
}

enum BlockyBassHaptics {
    static func BlockyBassTap(enabled: Bool = true) {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func BlockyBassSuccess(enabled: Bool = true) {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
