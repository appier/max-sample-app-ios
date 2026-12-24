import AppierAdsApplovinMediation
import AppLovinSDK
import UIKit

/// Loads an Appier test zone through the bundled MAX adapter, the way MAX calls it, but without a MAX
/// ad unit. It covers the adapter and the Appier SDK; the MAX waterfall is only covered by the
/// Interstitial page.
final class InterstitialTestViewController: AdPageViewController {
    private var adapter: AppierMediationAdapter?
    private var listener: AdapterInterstitialListener?
    private var parameters: AdapterTestParameters?
    private var showButton: UIButton?

    deinit { adapter?.destroy() }

    override func buildContent() {
        guard let zoneID = AppConfiguration.current.testInterstitialZoneID else { return }
        addHeading("Appier test zone \(zoneID)")
        addButton("Load test interstitial") { [weak self] in self?.load(zoneID: zoneID) }
        showButton = addButton("Show test interstitial") { [weak self] in self?.show() }
        showButton?.isEnabled = false
    }

    private func load(zoneID: String) {
        // Like MAX, one adapter per request. A replaced adapter reports nothing more.
        adapter?.destroy()
        showButton?.isEnabled = false

        let adapter = AppierMediationAdapter()
        let parameters = AdapterTestParameters(zoneID: zoneID, presenter: self)
        let listener = AdapterInterstitialListener { [weak self] event in self?.handle(event) }
        self.adapter = adapter
        self.parameters = parameters
        self.listener = listener

        log("Test interstitial loading")
        adapter.initialize(with: parameters) { [weak self, weak adapter] status, error in
            DispatchQueue.main.async {
                guard let self, let adapter, adapter === self.adapter else { return }
                if status == .initializedFailure {
                    // Expected when the bundle ID is not in the App Store. Ads still load.
                    self.log("Appier SDK start: \(error ?? "failed"), loading anyway")
                }
                adapter.loadInterstitialAd(for: parameters, andNotify: listener)
            }
        }
    }

    private func show() {
        guard let adapter, let parameters, let listener else { return }
        showButton?.isEnabled = false
        adapter.showInterstitialAd(for: parameters, andNotify: listener)
    }

    private func handle(_ event: AdapterInterstitialListener.Event) {
        if case .loaded = event { showButton?.isEnabled = true }
        log("Test interstitial \(event.text)")
    }
}

/// Turns the adapter's callbacks into events. Separate from the page because the adapter keeps a
/// strong reference to it.
final class AdapterInterstitialListener: NSObject, MAInterstitialAdapterDelegate {
    enum Event {
        case loaded, displayed, clicked, hidden
        case failedToLoad(MAAdapterError), failedToDisplay(MAAdapterError)

        var text: String {
            switch self {
            case .loaded: return "loaded"
            case .displayed: return "displayed"
            case .clicked: return "clicked"
            case .hidden: return "hidden"
            case .failedToLoad(let error): return "failed to load: \(error.code.rawValue) \(error.message)"
            case .failedToDisplay(let error): return "failed to display: \(error.code.rawValue) \(error.message)"
            }
        }
    }

    private let onEvent: (Event) -> Void

    init(onEvent: @escaping (Event) -> Void) { self.onEvent = onEvent }

    func didLoadInterstitialAd() { onEvent(.loaded) }
    func didLoadInterstitialAd(withExtraInfo extraInfo: [String: Any]?) { onEvent(.loaded) }
    func didFailToLoadInterstitialAdWithError(_ adapterError: MAAdapterError) { onEvent(.failedToLoad(adapterError)) }
    func didDisplayInterstitialAd() { onEvent(.displayed) }
    func didDisplayInterstitialAd(withExtraInfo extraInfo: [String: Any]?) { onEvent(.displayed) }
    func didClickInterstitialAd() { onEvent(.clicked) }
    func didClickInterstitialAd(withExtraInfo extraInfo: [String: Any]?) { onEvent(.clicked) }
    func didHideInterstitialAd() { onEvent(.hidden) }
    func didHideInterstitialAd(withExtraInfo extraInfo: [String: Any]?) { onEvent(.hidden) }
    func didFailToDisplayInterstitialAdWithError(_ adapterError: MAAdapterError) { onEvent(.failedToDisplay(adapterError)) }
    func didFailToDisplayInterstitialAdWithError(_ adapterError: MAAdapterError, extraInfo: [String: Any]?) {
        onEvent(.failedToDisplay(adapterError))
    }
}

/// What MAX would pass the adapter for an ad unit whose Placement ID is `zoneID`.
final class AdapterTestParameters: NSObject, MAAdapterInitializationParameters, MAAdapterResponseParameters {
    let thirdPartyAdPlacementIdentifier: String
    let adUnitIdentifier = "appier-interstitial-test"
    let bidResponse = ""
    let isBidding = false
    let bidExpirationMillis: Int64 = 0
    let localExtraParameters: [String: Any] = [:]
    let serverParameters: [String: Any] = [:]
    let customParameters: [String: Any] = [:]
    let userConsent: NSNumber? = nil
    let doNotSell: NSNumber? = nil
    let consentString: String? = nil
    let isTesting = true
    private(set) weak var presentingViewController: UIViewController?

    init(zoneID: String, presenter: UIViewController) {
        thirdPartyAdPlacementIdentifier = zoneID
        presentingViewController = presenter
    }
}
