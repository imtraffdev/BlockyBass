import SwiftUI
import UIKit

@main
struct BlockyBassApp: App {
    @UIApplicationDelegateAdaptor(BlockyBassAppDelegate.self) private var appDelegate
    @StateObject private var BlockyBassStore = BlockyBassLocalStore()

    var body: some Scene {
        WindowGroup {
            BlockyBassRootView()
                .environmentObject(BlockyBassStore)
        }
    }
}

@MainActor
final class BlockyBassAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        BlockyBassOrientationController.current
    }
}

@MainActor
enum BlockyBassOrientationController {
    static var current: UIInterfaceOrientationMask = .allButUpsideDown {
        didSet {
            BlockyBassRefreshSupportedInterfaceOrientations()
        }
    }

    private static func BlockyBassRefreshSupportedInterfaceOrientations() {
        let windowScenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }

        for scene in windowScenes {
            for window in scene.windows {
                BlockyBassUpdateSupportedInterfaceOrientations(from: window.rootViewController)
            }

            if #available(iOS 16.0, *) {
                scene.requestGeometryUpdate(.iOS(interfaceOrientations: current))
            }
        }
    }

    private static func BlockyBassUpdateSupportedInterfaceOrientations(from viewController: UIViewController?) {
        viewController?.setNeedsUpdateOfSupportedInterfaceOrientations()

        if let navigationController = viewController as? UINavigationController {
            BlockyBassUpdateSupportedInterfaceOrientations(from: navigationController.visibleViewController)
        }

        if let tabBarController = viewController as? UITabBarController {
            BlockyBassUpdateSupportedInterfaceOrientations(from: tabBarController.selectedViewController)
        }

        if let presentedViewController = viewController?.presentedViewController {
            BlockyBassUpdateSupportedInterfaceOrientations(from: presentedViewController)
        }
    }
}
