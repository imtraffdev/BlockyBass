import SwiftUI
import UIKit
import WebKit

final class BlockyBassWebNavigationController: ObservableObject {
    @Published var BlockyBassCanGoBack = false
    @Published var BlockyBassCanGoForward = false

    private weak var BlockyBassWebView: WKWebView?
    private var BlockyBassStartURL: URL?

    func BlockyBassAttach(_ BlockyBassWebView: WKWebView, startURL: URL) {
        self.BlockyBassWebView = BlockyBassWebView
        self.BlockyBassStartURL = startURL
        BlockyBassUpdateState()
    }

    func BlockyBassUpdateState() {
        BlockyBassCanGoBack = BlockyBassPreviousAllowedItem() != nil
        BlockyBassCanGoForward = BlockyBassWebView?.canGoForward ?? false
    }

    func BlockyBassGoBack() {
        guard let BlockyBassWebView, let item = BlockyBassPreviousAllowedItem() else { return }
        BlockyBassWebView.go(to: item)
        BlockyBassUpdateStateSoon()
    }

    func BlockyBassGoForward() {
        guard let BlockyBassWebView, BlockyBassWebView.canGoForward else { return }
        BlockyBassWebView.goForward()
        BlockyBassUpdateStateSoon()
    }

    private func BlockyBassUpdateStateSoon() {
        BlockyBassUpdateState()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            self?.BlockyBassUpdateState()
        }
    }

    private func BlockyBassPreviousAllowedItem() -> WKBackForwardListItem? {
        guard let BlockyBassWebView else { return nil }
        return BlockyBassWebView.backForwardList.backList.reversed().first { item in
            !BlockyBassIsStartURL(item.url)
        }
    }

    private func BlockyBassIsStartURL(_ url: URL) -> Bool {
        guard let BlockyBassStartURL else { return false }
        return BlockyBassNormalizedURL(url) == BlockyBassNormalizedURL(BlockyBassStartURL)
    }

    private func BlockyBassNormalizedURL(_ url: URL) -> String {
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.fragment = nil
        var normalized = components?.url?.absoluteString ?? url.absoluteString
        while normalized.hasSuffix("/") {
            normalized.removeLast()
        }
        return normalized.lowercased()
    }
}

struct BlockyBassGateWebContainer: View {
    let BlockyBassURL: URL
    let BlockyBassOnBlockedResponse: () -> Void
    @State private var BlockyBassIsWebViewVisible = false
    @StateObject private var BlockyBassNavigationController = BlockyBassWebNavigationController()

    init(url: URL, onBlockedResponse: @escaping () -> Void) {
        self.BlockyBassURL = url
        self.BlockyBassOnBlockedResponse = onBlockedResponse
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            BlockyBassGateWebView(url: BlockyBassURL, onReady: {
                BlockyBassIsWebViewVisible = true
            }, onBlockedResponse: BlockyBassOnBlockedResponse, onWebViewReady: { BlockyBassWebView in
                BlockyBassNavigationController.BlockyBassAttach(BlockyBassWebView, startURL: BlockyBassURL)
            }, onNavigationStateChange: { BlockyBassCanGoBack, BlockyBassCanGoForward in
                BlockyBassNavigationController.BlockyBassUpdateState()
            })
            .background(Color.black)
            .opacity(BlockyBassIsWebViewVisible ? 1 : 0)

            BlockyBassWebNavigationOverlay(
                BlockyBassCanGoBack: BlockyBassNavigationController.BlockyBassCanGoBack,
                BlockyBassCanGoForward: BlockyBassNavigationController.BlockyBassCanGoForward,
                BlockyBassGoBack: BlockyBassNavigationController.BlockyBassGoBack,
                BlockyBassGoForward: BlockyBassNavigationController.BlockyBassGoForward
            )
            .opacity(BlockyBassIsWebViewVisible ? 1 : 0)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            BlockyBassOrientationController.current = UIDevice.current.userInterfaceIdiom == .pad ? .all : .allButUpsideDown
        }
        .onDisappear {
            BlockyBassOrientationController.current = UIDevice.current.userInterfaceIdiom == .pad ? .all : .allButUpsideDown
        }
    }
}

struct BlockyBassGateWebView: UIViewRepresentable {
    let url: URL
    let onReady: () -> Void
    let onBlockedResponse: () -> Void
    let onWebViewReady: (WKWebView) -> Void
    let onNavigationStateChange: (Bool, Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(
            onReady: onReady,
            onBlockedResponse: onBlockedResponse,
            onNavigationStateChange: onNavigationStateChange
        )
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsAirPlayForMediaPlayback = true
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.customUserAgent = BlockyBassWebUserAgent.BlockyBassSafariLike
        webView.isOpaque = true
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic
        context.coordinator.webView = webView
        onWebViewReady(webView)
        webView.load(BlockyBassWebUserAgent.BlockyBassSafariRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let onReady: () -> Void
        let onBlockedResponse: () -> Void
        let onNavigationStateChange: (Bool, Bool) -> Void
        weak var webView: WKWebView?

        init(
            onReady: @escaping () -> Void,
            onBlockedResponse: @escaping () -> Void,
            onNavigationStateChange: @escaping (Bool, Bool) -> Void
        ) {
            self.onReady = onReady
            self.onBlockedResponse = onBlockedResponse
            self.onNavigationStateChange = onNavigationStateChange
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }

            if navigationAction.targetFrame == nil, ["http", "https"].contains(url.scheme?.lowercased()) {
                webView.load(navigationAction.request)
                decisionHandler(.cancel)
                return
            }

            if let scheme = url.scheme?.lowercased(), !["http", "https", "about"].contains(scheme) {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }

            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
            BlockyBassUpdateNavigationState(webView)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            BlockyBassUpdateNavigationState(webView)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            BlockyBassUpdateNavigationState(webView)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            BlockyBassUpdateNavigationState(webView)
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            if navigationResponse.isForMainFrame,
               let response = navigationResponse.response as? HTTPURLResponse,
               (400...599).contains(response.statusCode) {
                decisionHandler(.cancel)
                DispatchQueue.main.async { [onBlockedResponse] in
                    onBlockedResponse()
                }
                return
            }

            if navigationResponse.isForMainFrame {
                DispatchQueue.main.async { [onReady] in
                    onReady()
                }
            }

            decisionHandler(.allow)
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if let requestURL = navigationAction.request.url {
                webView.load(BlockyBassWebUserAgent.BlockyBassSafariRequest(url: requestURL))
            } else {
                webView.load(navigationAction.request)
            }
            return nil
        }

        func webViewDidClose(_ webView: WKWebView) {
            self.webView?.goBack()
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptAlertPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping () -> Void
        ) {
            BlockyBassPresentWebDialog(
                title: webView.url?.host ?? "Message",
                message: message,
                actions: [UIAlertAction(title: "OK", style: .default) { _ in completionHandler() }],
                fallback: completionHandler
            )
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptConfirmPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (Bool) -> Void
        ) {
            BlockyBassPresentWebDialog(
                title: webView.url?.host ?? "Confirm",
                message: message,
                actions: [
                    UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) },
                    UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) }
                ],
                fallback: { completionHandler(false) }
            )
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptTextInputPanelWithPrompt prompt: String,
            defaultText: String?,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (String?) -> Void
        ) {
            let alert = UIAlertController(title: webView.url?.host ?? "Input", message: prompt, preferredStyle: .alert)
            alert.addTextField { textField in
                textField.text = defaultText
            }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(nil) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                completionHandler(alert.textFields?.first?.text)
            })

            BlockyBassPresentAlertController(alert, fallback: { completionHandler(nil) })
        }

        func webView(
            _ webView: WKWebView,
            requestMediaCapturePermissionFor origin: WKSecurityOrigin,
            initiatedByFrame frame: WKFrameInfo,
            type: WKMediaCaptureType,
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
            decisionHandler(.prompt)
        }

        private func BlockyBassUpdateNavigationState(_ webView: WKWebView) {
            DispatchQueue.main.async { [onNavigationStateChange] in
                onNavigationStateChange(webView.canGoBack, webView.canGoForward)
            }
        }

        private func BlockyBassPresentWebDialog(
            title: String,
            message: String,
            actions: [UIAlertAction],
            fallback: @escaping () -> Void
        ) {
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            actions.forEach(alert.addAction)
            BlockyBassPresentAlertController(alert, fallback: fallback)
        }

        private func BlockyBassPresentAlertController(_ alert: UIAlertController, fallback: @escaping () -> Void) {
            DispatchQueue.main.async {
                guard let presenter = UIApplication.shared.BlockyBassTopMostViewController() else {
                    fallback()
                    return
                }

                if presenter.presentedViewController == nil {
                    presenter.present(alert, animated: true)
                } else {
                    fallback()
                }
            }
        }
    }
}

struct BlockyBassWebNavigationOverlay: View {
    var BlockyBassCanGoBack: Bool
    var BlockyBassCanGoForward: Bool
    var BlockyBassGoBack: () -> Void
    var BlockyBassGoForward: () -> Void

    var body: some View {
        GeometryReader { proxy in
            VStack {
                Spacer()
                HStack(spacing: 10) {
                    BlockyBassNavButton(direction: .left, enabled: BlockyBassCanGoBack, action: BlockyBassGoBack)
                    BlockyBassNavButton(direction: .right, enabled: BlockyBassCanGoForward, action: BlockyBassGoForward)
                }
                .padding(8)
                .background(Color.black.opacity(0.42), in: Capsule())
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 14)
                .padding(.bottom, max(6, proxy.safeAreaInsets.bottom - 18))
            }
            .ignoresSafeArea(.container, edges: .bottom)
        }
    }

    private func BlockyBassNavButton(direction: BlockyBassWebArrowDirection, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            BlockyBassWebArrow(direction: direction, color: enabled ? Color.white : Color.white.opacity(0.28))
                .frame(width: 13, height: 13)
                .frame(width: 32, height: 32)
                .background(Color.white.opacity(enabled ? 0.14 : 0.06), in: Circle())
                .contentShape(Circle())
        }
        .disabled(!enabled)
        .buttonStyle(.plain)
        .allowsHitTesting(enabled)
    }
}

private enum BlockyBassWebArrowDirection {
    case left
    case right
}

private struct BlockyBassWebArrow: View {
    var direction: BlockyBassWebArrowDirection
    var color: Color

    var body: some View {
        Image(systemName: direction == .left ? "chevron.left" : "chevron.right")
            .font(.system(size: 13, weight: .black))
            .foregroundStyle(color)
    }
}

private enum BlockyBassWebUserAgent {
    static var BlockyBassSafariLike: String {
        let osVersion = UIDevice.current.systemVersion.replacingOccurrences(of: ".", with: "_")
        let majorVersion = UIDevice.current.systemVersion.split(separator: ".").first.map(String.init) ?? "18"
        return "Mozilla/5.0 (iPhone; CPU iPhone OS \(osVersion) like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/\(majorVersion).0 Mobile/15E148 Safari/604.1"
    }

    static func BlockyBassSafariRequest(url: URL) -> URLRequest {
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.setValue(BlockyBassSafariLike, forHTTPHeaderField: "User-Agent")
        request.setValue("text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8", forHTTPHeaderField: "Accept")
        request.setValue(Locale.preferredLanguages.prefix(3).joined(separator: ","), forHTTPHeaderField: "Accept-Language")
        return request
    }
}

private extension UIApplication {
    func BlockyBassTopMostViewController(
        base: UIViewController? = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?
            .rootViewController
    ) -> UIViewController? {
        if let navigationController = base as? UINavigationController {
            return BlockyBassTopMostViewController(base: navigationController.visibleViewController)
        }

        if let tabBarController = base as? UITabBarController {
            return BlockyBassTopMostViewController(base: tabBarController.selectedViewController)
        }

        if let presented = base?.presentedViewController {
            return BlockyBassTopMostViewController(base: presented)
        }

        return base
    }
}
