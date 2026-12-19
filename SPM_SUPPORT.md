# XYZOCRKit SwiftPM / 支持说明
iOS/iPadOS 18+, Swift 6, Swift tools 6.2+. In Xcode Add Package Dependencies choose the `main` branch. No new version tag has been published.

```swift
.package(url: "https://github.com/brandy2015/XYZOCRKit.git", branch: "main")
.product(name: "XYZOCRKit", package: "XYZOCRKit")
// source:
import XYZOCRKit
```

- SPM 改用 AWS SDK for Swift 1.8.51 的 Textract，保留 OCR 字典输出与 RxSwift。宿主必须显式提供带 session token 的短期凭证。SwiftPM 是唯一继续维护的安装方式。既有 CocoaPods 版本与标签保留，不再发布 Pod 更新。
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

### SwiftPM 传输与 AWS 沙箱验收

- 离线测试使用真实 AWS Swift SDK 的序列化、签名入口和响应解码，在进程内拦截 HTTP，不访问 AWS。检查请求地区、操作名、临时会话头、合成图片内容及响应映射；过期会话在创建客户端前被拒绝。
- 在线验收默认禁用。仅在批准的测试账户中给 XCTest 进程注入短期 AWS 会话，并显式设置 `XYZ_TEXTRACT_SANDBOX_TEST=1`；测试仅上传一张内存中生成的 “TEST ONLY” 图片，验证真实识别内容。权限只需 `textract:DetectDocumentText`。凭证不应存入仓库、共享 Scheme、聊天或日志。
- SwiftPM 已合入 `main`，但 AWS 在线验收按决定延后。只有在线用例实际通过才标记 AWS 端到端已验证；跳过不是通过。不使用正式账户或真实资料替代。

- 2026-12-19: four offline tests passed on iOS 27.3, including RPCv2 CBOR request/response and expired sessions; live sandbox test skipped because no approved short-lived session was configured.
