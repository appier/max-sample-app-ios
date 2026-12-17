import AppLovinSDK
import UIKit

final class BannerViewController: AdPageViewController {
    private var adViews: [MAAdView] = []

    override func buildContent() {
        addAdView(.banner, format: .banner, heading: "Banner 320×50", size: CGSize(width: 320, height: 50))
        addAdView(.mrec, format: .mrec, heading: "MREC 300×250", size: CGSize(width: 300, height: 250))
    }

    private func addAdView(_ slot: AdSlot, format: MAAdFormat, heading: String, size: CGSize) {
        guard let adUnitID = AppConfiguration.current.adUnitID(for: slot) else { return }
        let adView = MAAdView(adUnitIdentifier: adUnitID, adFormat: format)
        adView.delegate = self
        adView.revenueDelegate = self
        adView.backgroundColor = .secondarySystemBackground
        // One request per tap, so the log matches what the tester did.
        adView.setExtraParameterForKey("allow_pause_auto_refresh_immediately", value: "true")
        adView.stopAutoRefresh()
        adView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            adView.widthAnchor.constraint(equalToConstant: size.width),
            adView.heightAnchor.constraint(equalToConstant: size.height)
        ])
        adViews.append(adView)

        addHeading(heading)
        addContent(adView)
        addLoadButton("Load \(format.label)") { [weak self, weak adView] in
            self?.log("\(format.label) loading")
            adView?.loadAd()
        }
    }
}

extension BannerViewController: MAAdViewAdDelegate {
    func didLoad(_ ad: MAAd) { logLoaded(ad) }

    func didFailToLoadAd(forAdUnitIdentifier adUnitIdentifier: String, withError error: MAError) {
        let format = adViews.first { $0.adUnitIdentifier == adUnitIdentifier }?.adFormat?.label
        logLoadFailure(format ?? adUnitIdentifier, error)
    }

    func didFail(toDisplay ad: MAAd, withError error: MAError) {
        log("\(ad.format.label) failed to display: \(WaterfallEntry.describe(error))")
    }

    func didDisplay(_ ad: MAAd) { log("\(ad.format.label) displayed") }
    func didHide(_ ad: MAAd) { log("\(ad.format.label) hidden") }
    func didClick(_ ad: MAAd) { log("\(ad.format.label) clicked") }
    func didExpand(_ ad: MAAd) { log("\(ad.format.label) expanded") }
    func didCollapse(_ ad: MAAd) { log("\(ad.format.label) collapsed") }
}
