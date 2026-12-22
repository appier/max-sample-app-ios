import AdSupport
import AppLovinSDK
import AppTrackingTransparency
import UIKit

/// Starts the AppLovin SDK once, after the tracking prompt is answered.
final class MAXService {
    enum State: String {
        case notConfigured = "Not configured: MAX_SDK_KEY is empty"
        case waiting = "Waiting for the tracking prompt"
        case initializing = "Initializing"
        case ready = "Initialized"
    }

    static let shared = MAXService()
    static let didChange = Notification.Name("MAXServiceDidChange")

    private(set) var state: State = AppConfiguration.current.sdkKey == nil ? .notConfigured : .waiting {
        didSet {
            EventLog.shared.add("MAX SDK: \(state.rawValue)", source: "App")
            NotificationCenter.default.post(name: Self.didChange, object: nil)
        }
    }
    private var started = false

    func start() {
        guard !started, let sdkKey = AppConfiguration.current.sdkKey else { return }
        started = true
        // Before iOS 14 there is no tracking prompt.
        guard #available(iOS 14, *) else { return initializeSDK(key: sdkKey) }
        ATTrackingManager.requestTrackingAuthorization { _ in
            DispatchQueue.main.async { self.initializeSDK(key: sdkKey) }
        }
    }

    private func initializeSDK(key: String) {
        state = .initializing
        let configuration = ALSdkInitializationConfiguration(sdkKey: key) { builder in
            builder.mediationProvider = ALMediationProviderMAX
        }
        ALSdk.shared().initialize(with: configuration) { _ in
            DispatchQueue.main.async { self.state = .ready }
        }
    }

    // MARK: - Facts for the status section

    static var adapterVersion: String? {
        NSClassFromString(WaterfallSummary.appierAdapterClassName).flatMap { version(of: Bundle(for: $0)) }
    }

    static var appierSDKVersion: String? {
        Bundle(identifier: "com.appier.AppierAds").flatMap(version)
    }

    static var advertisingIdentifier: String? {
        if #available(iOS 14, *) {
            guard ATTrackingManager.trackingAuthorizationStatus == .authorized else { return nil }
        } else {
            guard ASIdentifierManager.shared().isAdvertisingTrackingEnabled else { return nil }
        }
        return ASIdentifierManager.shared().advertisingIdentifier.uuidString
    }

    private static func version(of bundle: Bundle) -> String? {
        bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }
}
