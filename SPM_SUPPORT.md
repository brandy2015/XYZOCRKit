# XYZOCRKit SwiftPM / 支持说明
iOS/iPadOS 18+, Swift 6, Swift tools 6.2+. In Xcode Add Package Dependencies choose the `spm-ios18` branch. This is not a stable release.

```swift
.package(url: "https://github.com/brandy2015/XYZOCRKit.git", branch: "spm-ios18")
.product(name: "XYZOCRKit", package: "XYZOCRKit")
// source:
import XYZOCRKit
```

- SPM 改用 AWS SDK for Swift 1.8.51 的 Textract，保留 OCR 字典输出与 RxSwift。宿主必须显式提供带 session token 的短期凭证。Podspec 和旧安装通道保留。
- No production credentials, image uploads or AWS API traffic were used for validation. The package refuses to start an OCR request without host configuration; embedded long-lived credentials are not supported by the SwiftPM transport.
- 验证 / Validation: M6-2 / Xcode 27.3 / Swift 6.4.4: iOS 18-target consumer build; two offline tests on the existing iOS 27.3 simulator covered legacy output projection and rejection before network without host credentials.
- Original Podspec remains available; do not link both the Pod and SPM in one target.
- Hosted CI, iOS 18 physical runtime, full Pods integration, and signed release archive not verified.

### Host configuration / 宿主配置
```swift
import XYZOCRKit

// Call from MainActor. Obtain short-lived credentials from your existing
// credentials broker; don't put AWS keys in the app bundle.
XYZOCRTextract.configure(region: "ap-southeast-1") {
    try await yourCredentialBroker.temporaryTextractIdentity()
}
```

This package uses the AWS Swift SDK's official Smithy code-generation plug-in. Review and approve the pinned upstream plug-in in Xcode when prompted. The command-line verification reviewed the two upstream revisions and did not change global trust settings. A live AWS response, IAM permissions and application privacy configuration remain unverified.
