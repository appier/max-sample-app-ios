# Internal notes

Nothing in this folder goes to customers.

## Make the customer package

```bash
git archive --format=zip --prefix=AppierMAXSample/ -o AppierMAXSample.zip HEAD
```

Only committed files are included. Never commit a filled-in `Config.xcconfig`.

## Update the bundled SDKs

```bash
./internal/build_frameworks.sh
```

Change the refs and versions at the top of the script, or override them through the environment.
Build with Xcode 26: Xcode 27 does not support iOS 13, and raises `AppierAds` to iOS 15.
It needs the sibling checkouts `appier-ads-ios`, `appier-ads-ios-applovin-mediation` and
`ads-aistra-ios`, plus XcodeGen. It writes `Frameworks/` and, for symbolicating crashes,
`internal/dSYMs/` (git-ignored: keep the copy that matches the package you sent).

## Change the project

Edit `project.yml`, run `xcodegen generate`, and commit the generated `.xcodeproj`.
