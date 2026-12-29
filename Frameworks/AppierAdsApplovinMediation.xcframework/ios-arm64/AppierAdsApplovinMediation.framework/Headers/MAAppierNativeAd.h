#import <AppLovinSDK/AppLovinSDK.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// The slice of the Appier native ad (`APRNativeAd`) that the MAX native ad reads and drives.
/// `APRNativeAd` is a final Swift class; this seam lets tests observe the impression and click
/// calls that would otherwise be lost silently. In production the conforming object is always
/// the `APRNativeAd` the adapter loaded.
@protocol APRMaxNativeAdTracking <NSObject>
@property (nonatomic, readonly, copy, nullable) NSString *title;
@property (nonatomic, readonly, copy, nullable) NSString *mainText;
@property (nonatomic, readonly, copy, nullable) NSString *callToAction;
@property (nonatomic, readonly, strong, nullable) UIImage *iconImage;
@property (nonatomic, readonly, strong, nullable) UIImage *mainImage;
@property (nonatomic, readonly, strong, nullable) UIImage *privacyInformationImage;
@property (nonatomic, readonly) BOOL hasVideoContent;
@property (nonatomic, readonly) CGFloat mediationVideoAspectRatio;
- (nullable UIView *)makeVideoAdView;
- (void)recordImpression;
- (void)clickAdViewWithSender:(nullable id)sender;
- (void)clickPrivacyInformationViewWithSender:(nullable id)sender;
- (void)untrackAdView;
- (void)teardownVideoAdView;
@end

/// `UIGestureRecognizer.name` of every tap recognizer the MAX native ad installs, so it can be told
/// apart from the recognizers UIKit puts on views such as `UIButton`.
extern NSString *const MAAppierNativeAdTapRecognizerName;

/// The native ad handed to MAX. It renders the Appier assets, binds taps to Appier clicks, and
/// records the impression once the container is on screen, reporting it to MAX.
@interface MAAppierNativeAd : MANativeAd

- (instancetype)initWithTracking:(id<APRMaxNativeAdTracking>)tracking
                        delegate:(id<MANativeAdAdapterDelegate>)delegate;
- (instancetype)initWithFormat:(MAAdFormat *)format builderBlock:(NS_NOESCAPE MANativeAdBuilderBlock)builderBlock NS_UNAVAILABLE;

/// Whether the app is active. Defaults to reading `UIApplication`; tests replace it.
@property (nonatomic, copy) BOOL (^isAppActive)(void);

/// One visibility check; the poll timer started by prepare calls it every 0.2 s.
- (void)evaluateImpression;

/// Handles a tap installed by prepare.
- (void)handleTap:(UITapGestureRecognizer *)recognizer;

/// Stops impression tracking and releases the Appier ad's view state.
- (void)destroy;

@end

NS_ASSUME_NONNULL_END
