// swift-tools-version: 6.2
import PackageDescription
let package = Package(
 name: "XYZOCRKit", platforms: [.iOS(.v18)],
 products: [.library(name: "XYZOCRKit", targets: ["XYZOCRKit"])],
 dependencies: [
  .package(url: "https://github.com/ReactiveX/RxSwift.git", "6.9.0"..<"6.10.0"),
  .package(url: "https://github.com/Alamofire/Alamofire.git", "5.10.2"..<"5.11.0"),
  .package(url: "https://github.com/awslabs/aws-sdk-swift.git", exact: "1.8.51"),
  .package(url: "https://github.com/smithy-lang/smithy-swift.git", exact: "0.277.0"),
 ],
 targets: [.target(name: "XYZOCRKit", dependencies: [
  .product(name: "RxSwift", package: "RxSwift"),
  .product(name: "RxCocoa", package: "RxSwift"),
  .product(name: "Alamofire", package: "Alamofire"),
  .product(name: "AWSTextract", package: "aws-sdk-swift"),
  .product(name: "AWSSDKIdentity", package: "aws-sdk-swift"),
 ], path: "XYZOCRKit/Classes", swiftSettings: [.defaultIsolation(MainActor.self)]),
  .testTarget(name: "XYZOCRKitTests", dependencies: ["XYZOCRKit", .product(name: "RxSwift", package: "RxSwift"), .product(name: "AWSTextract", package: "aws-sdk-swift"), .product(name: "AWSSDKIdentity", package: "aws-sdk-swift"), .product(name: "SmithyHTTPAPI", package: "smithy-swift")])
 ],
 swiftLanguageModes: [.v6]
)
