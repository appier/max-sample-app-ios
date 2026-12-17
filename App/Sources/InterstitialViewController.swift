import AppLovinSDK
import UIKit

final class InterstitialViewController: AdPageViewController {
    private var interstitial: MAInterstitialAd?
    private var showButton: UIButton?

    override func buildContent() {
        guard let adUnitID = AppConfiguration.current.adUnitID(for: .interstitial) else { return }
        let interstitial = MAInterstitialAd(adUnitIdentifier: adUnitID)
        interstitial.delegate = self
        interstitial.revenueDelegate = self
        self.interstitial = interstitial

        addHeading("Interstitial")
        addLoadButton("Load interstitial") { [weak self] in
            self?.log("Interstitial loading")
            self?.interstitial?.load()
        }
        showButton = addButton("Show interstitial") { [weak self] in
            guard let self, self.interstitial?.isReady == true else { return }
            self.interstitial?.show(forPlacement: nil, customData: nil, viewController: self)
        }
        showButton?.isEnabled = false
    }
}

extension InterstitialViewController: MAAdDelegate {
    func didLoad(_ ad: MAAd) {
        logLoaded(ad)
        showButton?.isEnabled = true
    }

    func didFailToLoadAd(forAdUnitIdentifier adUnitIdentifier: String, withError error: MAError) {
        logLoadFailure("Interstitial", error)
    }

    func didDisplay(_ ad: MAAd) {
        log("Interstitial displayed")
        showButton?.isEnabled = false
    }

    func didFail(toDisplay ad: MAAd, withError error: MAError) {
        log("Interstitial failed to display: \(WaterfallEntry.describe(error))")
        showButton?.isEnabled = false
    }

    func didClick(_ ad: MAAd) { log("Interstitial clicked") }
    func didHide(_ ad: MAAd) { log("Interstitial hidden") }
}
