import AppLovinSDK
import UIKit

/// Native ad, manual integration: the app builds the view and MAX fills in the assets.
final class NativeViewController: AdPageViewController {
    private enum Tag {
        static let title = 1001, advertiser = 1002, body = 1003, icon = 1004
        static let options = 1005, media = 1006, callToAction = 1007
    }

    private var loader: MANativeAdLoader?
    private var loadedAd: MAAd?
    private let adView = MANativeAdView(frame: .zero)
    private let mediaView = UIView()
    private var mediaHeight: NSLayoutConstraint?

    override func buildContent() {
        guard let adUnitID = AppConfiguration.current.adUnitID(for: .native) else { return }
        let loader = MANativeAdLoader(adUnitIdentifier: adUnitID)
        loader.nativeAdDelegate = self
        loader.revenueDelegate = self
        self.loader = loader

        addHeading("Native")
        buildAdView()
        adView.isHidden = true
        addContent(adView)
        addLoadButton("Load native") { [weak self] in
            guard let self else { return }
            self.log("Native loading")
            self.loader?.loadAd(into: self.adView)
        }
    }

    deinit {
        if let loadedAd { loader?.destroy(loadedAd) }
    }

    private func buildAdView() {
        let icon = UIImageView()
        icon.contentMode = .scaleAspectFit
        let title = UILabel()
        title.font = .preferredFont(forTextStyle: .headline)
        let advertiser = UILabel()
        advertiser.font = .preferredFont(forTextStyle: .caption1)
        advertiser.textColor = .secondaryLabel
        let body = UILabel()
        body.font = .preferredFont(forTextStyle: .subheadline)
        body.numberOfLines = 3
        let callToAction = UIButton(type: .system)
        callToAction.backgroundColor = .systemBlue
        callToAction.setTitleColor(.white, for: .normal)
        callToAction.layer.cornerRadius = 8
        let options = UIView()

        let views: [(UIView, Int)] = [(icon, Tag.icon), (title, Tag.title), (advertiser, Tag.advertiser), (body, Tag.body),
                                      (options, Tag.options), (mediaView, Tag.media), (callToAction, Tag.callToAction)]
        for (view, tag) in views {
            view.tag = tag
            view.translatesAutoresizingMaskIntoConstraints = false
            adView.addSubview(view)
        }
        adView.backgroundColor = .secondarySystemBackground
        adView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            adView.widthAnchor.constraint(equalToConstant: 320),
            icon.topAnchor.constraint(equalTo: adView.topAnchor, constant: 8),
            icon.leadingAnchor.constraint(equalTo: adView.leadingAnchor, constant: 8),
            icon.widthAnchor.constraint(equalToConstant: 48),
            icon.heightAnchor.constraint(equalToConstant: 48),
            options.topAnchor.constraint(equalTo: adView.topAnchor, constant: 8),
            options.trailingAnchor.constraint(equalTo: adView.trailingAnchor, constant: -8),
            options.widthAnchor.constraint(equalToConstant: 20),
            options.heightAnchor.constraint(equalToConstant: 20),
            title.topAnchor.constraint(equalTo: icon.topAnchor),
            title.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 8),
            title.trailingAnchor.constraint(equalTo: options.leadingAnchor, constant: -8),
            advertiser.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 2),
            advertiser.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            advertiser.trailingAnchor.constraint(equalTo: title.trailingAnchor),
            body.topAnchor.constraint(equalTo: icon.bottomAnchor, constant: 8),
            body.leadingAnchor.constraint(equalTo: icon.leadingAnchor),
            body.trailingAnchor.constraint(equalTo: options.trailingAnchor),
            mediaView.topAnchor.constraint(equalTo: body.bottomAnchor, constant: 8),
            mediaView.leadingAnchor.constraint(equalTo: adView.leadingAnchor),
            mediaView.trailingAnchor.constraint(equalTo: adView.trailingAnchor),
            callToAction.topAnchor.constraint(equalTo: mediaView.bottomAnchor, constant: 8),
            callToAction.leadingAnchor.constraint(equalTo: icon.leadingAnchor),
            callToAction.trailingAnchor.constraint(equalTo: options.trailingAnchor),
            callToAction.heightAnchor.constraint(equalToConstant: 44),
            callToAction.bottomAnchor.constraint(equalTo: adView.bottomAnchor, constant: -8)
        ])
        setMediaAspectRatio(16.0 / 9.0)

        adView.bindViews(with: MANativeAdViewBinder { builder in
            builder.titleLabelTag = Tag.title
            builder.advertiserLabelTag = Tag.advertiser
            builder.bodyLabelTag = Tag.body
            builder.iconImageViewTag = Tag.icon
            builder.optionsContentViewTag = Tag.options
            builder.mediaContentViewTag = Tag.media
            builder.callToActionButtonTag = Tag.callToAction
        })
    }

    private func setMediaAspectRatio(_ ratio: CGFloat) {
        mediaHeight?.isActive = false
        mediaHeight = mediaView.heightAnchor.constraint(equalTo: mediaView.widthAnchor, multiplier: 1 / ratio)
        mediaHeight?.isActive = true
    }
}

extension NativeViewController: MANativeAdDelegate {
    func didLoadNativeAd(_ nativeAdView: MANativeAdView?, for ad: MAAd) {
        if let loadedAd { loader?.destroy(loadedAd) }
        loadedAd = ad
        adView.isHidden = false
        if let ratio = ad.nativeAd?.mediaContentAspectRatio, ratio > 0 { setMediaAspectRatio(ratio) }
        logLoaded(ad)
    }

    func didFailToLoadNativeAd(forAdUnitIdentifier adUnitIdentifier: String, withError error: MAError) {
        logLoadFailure("Native", error)
    }

    func didClickNativeAd(_ ad: MAAd) { log("Native clicked") }
}
