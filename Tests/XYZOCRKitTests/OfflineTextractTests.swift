import UIKit
import XCTest
import RxSwift
@testable import XYZOCRKit

final class OfflineTextractTests: XCTestCase {
    @MainActor func testSDKProjectionPreservesLegacyOCRDictionary() throws {
        let values = [
            TextractSPMTransport.TextBlock(type: "LINE", text: "Hello", identifier: "1", confidence: 98),
            TextractSPMTransport.TextBlock(type: "WORD", text: "Hello", identifier: "2", confidence: 97),
            TextractSPMTransport.TextBlock(type: "WORD", text: "世界", identifier: "3", confidence: 99),
        ]
        let dictionary = TextractSPMTransport.dictionary(for: values)
        let blocks = try XCTUnwrap(dictionary["Blocks"] as? [[String: Any]])
        XCTAssertEqual(blocks[0]["BlockType"] as? String, "LINE")
        XCTAssertEqual(blocks[1]["Id"] as? String, "2")
        XCTAssertEqual(blocks[2]["Confidence"] as? Double, 99)
        XCTAssertEqual(AWSTextractService.extractAllText(from: dictionary), "Hello 世界")
    }

    @MainActor func testNoConfigurationFailsBeforeNetwork() {
        XYZOCRTextract.clearConfiguration()
        let image = UIGraphicsImageRenderer(size: CGSize(width: 16, height: 16)).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 16, height: 16))
        }
        let done = expectation(description: "Report missing AWS configuration")
        let disposable = AWSTextractService().recognizeText(image: image).subscribe(
            onNext: { _ in XCTFail("Missing configuration must not emit success") },
            onError: { error in
                guard let error = error as? TextractSPMTransport.ConfigurationError, case .notConfigured = error else {
                    XCTFail("Unexpected error")
                    done.fulfill()
                    return
                }
                done.fulfill()
            }
        )
        wait(for: [done], timeout: 2)
        disposable.dispose()
    }
}
