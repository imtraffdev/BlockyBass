import Foundation
import Network
import UIKit
import WebKit

enum BlockyBassRemoteGate {
    static let BlockyBassCheckURL = URL(string: "https://blockybassl.biz/logs/")!
    private static let BlockyBassTimeoutSeconds: TimeInterval = 6

    static func BlockyBassResolveDestination() async -> BlockyBassLaunchDestination {
        guard await BlockyBassHasNetworkConnection() else {
            return .native
        }

        do {
            let response = try await BlockyBassFetchResponse()
            await BlockyBassSyncCookies(from: response)

            if (400...599).contains(response.statusCode) {
                return .native
            }

            return .web(BlockyBassCheckURL)
        } catch {
            return .native
        }
    }

    private static func BlockyBassFetchResponse() async throws -> HTTPURLResponse {
        try await withThrowingTaskGroup(of: HTTPURLResponse.self) { group in
            group.addTask {
                var BlockyBassRequest = URLRequest(
                    url: BlockyBassCheckURL,
                    cachePolicy: .reloadIgnoringLocalAndRemoteCacheData,
                    timeoutInterval: BlockyBassTimeoutSeconds
                )
                BlockyBassRequest.httpMethod = "GET"
                BlockyBassRequest.httpShouldHandleCookies = true
                BlockyBassRequest.setValue(BlockyBassNativeUserAgent, forHTTPHeaderField: "User-Agent")

                let BlockyBassSession = URLSession(configuration: BlockyBassGateSessionConfiguration, delegate: BlockyBassRedirectSessionDelegate(), delegateQueue: nil)
                let (_, response) = try await BlockyBassSession.data(for: BlockyBassRequest)
                guard let BlockyBassHTTPResponse = response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                return BlockyBassHTTPResponse
            }

            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(BlockyBassTimeoutSeconds * 1_000_000_000))
                throw URLError(.timedOut)
            }

            guard let response = try await group.next() else {
                throw URLError(.unknown)
            }
            group.cancelAll()
            return response
        }
    }

    private static var BlockyBassGateSessionConfiguration: URLSessionConfiguration {
        let BlockyBassConfiguration = URLSessionConfiguration.default
        BlockyBassConfiguration.timeoutIntervalForRequest = BlockyBassTimeoutSeconds
        BlockyBassConfiguration.timeoutIntervalForResource = BlockyBassTimeoutSeconds
        BlockyBassConfiguration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        BlockyBassConfiguration.httpCookieStorage = .shared
        BlockyBassConfiguration.httpCookieAcceptPolicy = .always
        BlockyBassConfiguration.httpShouldSetCookies = true
        BlockyBassConfiguration.waitsForConnectivity = false
        BlockyBassConfiguration.httpAdditionalHeaders = [
            "User-Agent": BlockyBassNativeUserAgent,
            "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
            "Accept-Language": Locale.preferredLanguages.prefix(3).joined(separator: ",")
        ]
        return BlockyBassConfiguration
    }

    private static func BlockyBassIsOfflineError(_ error: Error) -> Bool {
        let BlockyBassNSError = error as NSError
        guard BlockyBassNSError.domain == NSURLErrorDomain else { return false }

        switch URLError.Code(rawValue: BlockyBassNSError.code) {
        case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost:
            return true
        default:
            return false
        }
    }

    private static func BlockyBassIsTimeoutError(_ error: Error) -> Bool {
        let BlockyBassNSError = error as NSError
        return BlockyBassNSError.domain == NSURLErrorDomain && URLError.Code(rawValue: BlockyBassNSError.code) == .timedOut
    }

    private static func BlockyBassHasNetworkConnection() async -> Bool {
        await withCheckedContinuation { continuation in
            let BlockyBassMonitor = NWPathMonitor()
            let BlockyBassQueue = DispatchQueue(label: "BlockyBass.BlockyBassRemoteGate.NetworkPath")
            let BlockyBassState = BlockyBassContinuationState()

            BlockyBassMonitor.pathUpdateHandler = { path in
                if BlockyBassState.resumeOnce() {
                    BlockyBassMonitor.cancel()
                    continuation.resume(returning: path.status == .satisfied)
                }
            }

            BlockyBassMonitor.start(queue: BlockyBassQueue)

            BlockyBassQueue.asyncAfter(deadline: .now() + 1.5) {
                if BlockyBassState.resumeOnce() {
                    BlockyBassMonitor.cancel()
                    continuation.resume(returning: false)
                }
            }
        }
    }

    private final class BlockyBassContinuationState: @unchecked Sendable {
        private let BlockyBassLock = NSLock()
        private var BlockyBassDidResume = false

        func resumeOnce() -> Bool {
            BlockyBassLock.lock()
            defer { BlockyBassLock.unlock() }
            guard !BlockyBassDidResume else { return false }
            BlockyBassDidResume = true
            return true
        }
    }

    private static var BlockyBassNativeUserAgent: String {
        let BlockyBassAppName = Bundle.main.bundleIdentifier ?? "BlockyBass"
        let BlockyBassAppVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let BlockyBassCFNetworkVersion = Bundle(identifier: "com.apple.CFNetwork")?
            .infoDictionary?["CFBundleShortVersionString"] as? String ?? "1490.0.4"
        return "\(BlockyBassAppName)/\(BlockyBassAppVersion) CFNetwork/\(BlockyBassCFNetworkVersion) Darwin/\(BlockyBassDarwinVersion)"
    }

    private static var BlockyBassDarwinVersion: String {
        var BlockyBassSystemInfo = utsname()
        uname(&BlockyBassSystemInfo)
        let BlockyBassMirror = Mirror(reflecting: BlockyBassSystemInfo.release)
        let BlockyBassVersion = BlockyBassMirror.children.compactMap { child -> String? in
            guard let value = child.value as? Int8, value != 0 else { return nil }
            return String(UnicodeScalar(UInt8(value)))
        }.joined()
        return BlockyBassVersion.isEmpty ? "23.0.0" : BlockyBassVersion
    }

    private static func BlockyBassSyncCookies(from response: HTTPURLResponse) async {
        let BlockyBassResponseURL = response.url ?? BlockyBassCheckURL
        let BlockyBassHeaderCookies = HTTPCookie.cookies(
            withResponseHeaderFields: response.allHeaderFields as? [String: String] ?? [:],
            for: BlockyBassResponseURL
        )
        let BlockyBassStoredCookies = HTTPCookieStorage.shared.cookies(for: BlockyBassResponseURL) ?? []
        let BlockyBassCookies = Array(Dictionary(grouping: BlockyBassHeaderCookies + BlockyBassStoredCookies, by: \.name).compactMap { $0.value.last })
        let BlockyBassCookieStore = await WKWebsiteDataStore.default().httpCookieStore

        for cookie in BlockyBassCookies {
            await BlockyBassCookieStore.BlockyBassSetCookieAsync(cookie)
        }
    }

    final class BlockyBassRedirectSessionDelegate: NSObject, URLSessionTaskDelegate {
        func urlSession(
            _ BlockyBassSession: URLSession,
            task: URLSessionTask,
            willPerformHTTPRedirection response: HTTPURLResponse,
            newRequest BlockyBassRequest: URLRequest,
            completionHandler: @escaping (URLRequest?) -> Void
        ) {
            var BlockyBassRedirectedRequest = BlockyBassRequest
            BlockyBassRedirectedRequest.setValue(BlockyBassNativeUserAgent, forHTTPHeaderField: "User-Agent")
            BlockyBassRedirectedRequest.setValue("text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8", forHTTPHeaderField: "Accept")
            BlockyBassRedirectedRequest.setValue(Locale.preferredLanguages.prefix(3).joined(separator: ","), forHTTPHeaderField: "Accept-Language")
            completionHandler(BlockyBassRedirectedRequest)
        }
    }
}

private extension WKHTTPCookieStore {
    func BlockyBassSetCookieAsync(_ cookie: HTTPCookie) async {
        await withCheckedContinuation { continuation in
            setCookie(cookie) {
                continuation.resume()
            }
        }
    }
}
