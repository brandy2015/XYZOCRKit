import Foundation
import UIKit
import XCTest
import RxSwift
import AWSTextract
import AWSSDKIdentity
import SmithyHTTPAPI
@testable import XYZOCRKit

private nonisolated struct InProcessTextract: HTTPClient {
    let image: Data

    func send(request: HTTPRequest) async throws -> HTTPResponse {
        let body = try await request.body.readData()
        let bytes = try XCTUnwrap(body)
        XCTAssertNotNil(bytes.range(of: Data("Document".utf8)))
        XCTAssertNotNil(bytes.range(of: Data("Bytes".utf8)))
        XCTAssertNotNil(bytes.range(of: image))
        XCTAssertEqual(request.host, "textract.ap-southeast-1.amazonaws.com")
        XCTAssertEqual(request.method, .post)
        XCTAssertEqual(request.path, "/service/Textract/operation/DetectDocumentText")
        XCTAssertEqual(request.headers.value(for: "smithy-protocol"), "rpc-v2-cbor")
        XCTAssertEqual(request.headers.value(for: "x-amz-security-token"), "synthetic-session-token")
        XCTAssertNotNil(request.headers.value(for: "authorization"))
        // CBOR for {"Blocks":[{"BlockType":"LINE","Id":"line1","Text":"TEST ONLY","Confidence":99.5},
        //                     {"BlockType":"WORD","Text":"TEST ONLY"}]}.
        let response = Data([
            0xa1, 0x66, 0x42, 0x6c, 0x6f, 0x63, 0x6b, 0x73, 0x82, 0xa4, 0x69, 0x42,
            0x6c, 0x6f, 0x63, 0x6b, 0x54, 0x79, 0x70, 0x65, 0x64, 0x4c, 0x49, 0x4e,
            0x45, 0x62, 0x49, 0x64, 0x65, 0x6c, 0x69, 0x6e, 0x65, 0x31, 0x64, 0x54,
            0x65, 0x78, 0x74, 0x69, 0x54, 0x45, 0x53, 0x54, 0x20, 0x4f, 0x4e, 0x4c,
            0x59, 0x6a, 0x43, 0x6f, 0x6e, 0x66, 0x69, 0x64, 0x65, 0x6e, 0x63, 0x65,
            0xfa, 0x42, 0xc7, 0x00, 0x00, 0xa2, 0x69, 0x42, 0x6c, 0x6f, 0x63, 0x6b,
            0x54, 0x79, 0x70, 0x65, 0x64, 0x57, 0x4f, 0x52, 0x44, 0x64, 0x54, 0x65,
            0x78, 0x74, 0x69, 0x54, 0x45, 0x53, 0x54, 0x20, 0x4f, 0x4e, 0x4c, 0x59,
        ])
        return HTTPResponse(
            headers: Headers(["content-type": "application/cbor", "smithy-protocol": "rpc-v2-cbor"]),
            statusCode: .ok, body: .data(response)
        )
    }
}

final class TextractTransportTests: XCTestCase {
    @MainActor func testActualSDKRequestAndResponseWithoutNetwork() throws {
        let image = try XCTUnwrap(syntheticImage().jpegData(compressionQuality: 0.8))
        let config = TextractConfiguration(region: "ap-southeast-1") {
            AWSCredentialIdentity(accessKey: "SYNTHETIC_ACCESS_KEY", secret: "not-a-credential", sessionToken: "synthetic-session-token")
        }
        let result = expectation(description: "Decode full SDK response")
        let disposable = TextractSPMTransport.recognize(image, configuration: config, makeClient: { region, identity in
            var cfg = try await TextractClient.TextractClientConfig(
                awsCredentialIdentityResolver: StaticAWSCredentialIdentityResolver(identity),
                ignoreConfiguredEndpointURLs: true, region: region
            )
            cfg.httpClientEngine = InProcessTextract(image: image)
            return TextractClient(config: cfg)
        }).subscribe(onNext: { dictionary in
            XCTAssertEqual(AWSTextractService.extractAllText(from: dictionary), "TEST ONLY")
            let blocks = dictionary["Blocks"] as? [[String: Any]]
            XCTAssertEqual(blocks?.first?["Confidence"] as? Double, 99.5)
            result.fulfill()
        }, onError: { error in
            XCTFail("Mock SDK contract failed: \(type(of: error)): \(error)")
            result.fulfill()
        })
        wait(for: [result], timeout: 10)
        disposable.dispose()
    }

    @MainActor func testExpiredSessionStopsBeforeConstructingClient() {
        let config = TextractConfiguration(region: "ap-southeast-1") {
            AWSCredentialIdentity(accessKey: "SYNTHETIC_ACCESS_KEY", secret: "not-a-credential",
                                  expiration: .distantPast, sessionToken: "synthetic-session-token")
        }
        let result = expectation(description: "Reject expired session")
        let disposable = TextractSPMTransport.recognize(Data([0]), configuration: config, makeClient: { _, _ in
            XCTFail("Expired session reached HTTP client")
            throw TextractSPMTransport.ConfigurationError.expiredCredentials
        }).subscribe(onNext: { _ in XCTFail("Expired session returned a result") }, onError: { error in
            if case .expiredCredentials? = error as? TextractSPMTransport.ConfigurationError {} else {
                XCTFail("Unexpected configuration error")
            }
            result.fulfill()
        })
        wait(for: [result], timeout: 3)
        disposable.dispose()
    }

    @MainActor func testLiveTextractWithApprovedSandbox() throws {
        let env = ProcessInfo.processInfo.environment
        guard env["XYZ_TEXTRACT_SANDBOX_TEST"] == "1",
              let key = env["AWS_ACCESS_KEY_ID"], !key.isEmpty,
              let secret = env["AWS_SECRET_ACCESS_KEY"], !secret.isEmpty,
              let token = env["AWS_SESSION_TOKEN"], !token.isEmpty else {
            throw XCTSkip("AWS sandbox test is disabled or lacks a temporary session.")
        }
        let region = env["AWS_REGION"] ?? "ap-southeast-1"
        XYZOCRTextract.configure(region: region) {
            AWSCredentialIdentity(accessKey: key, secret: secret, sessionToken: token)
        }
        defer { XYZOCRTextract.clearConfiguration() }
        let result = expectation(description: "Recognize one synthetic page via Textract")
        let disposable = AWSTextractService().recognizeText(image: syntheticImage()).subscribe(onNext: { dictionary in
            XCTAssertTrue(AWSTextractService.extractAllText(from: dictionary).uppercased().contains("TEST ONLY"))
            result.fulfill()
        }, onError: { error in
            // Do not log service payloads, credentials or emitted request details.
            XCTFail("Textract request failed: \(type(of: error))")
            result.fulfill()
        })
        wait(for: [result], timeout: 35)
        disposable.dispose()
    }

    @MainActor private func syntheticImage() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 640, height: 280)).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 640, height: 280))
            ("TEST ONLY" as NSString).draw(at: CGPoint(x: 40, y: 50), withAttributes: [
                .font: UIFont.systemFont(ofSize: 70, weight: .semibold), .foregroundColor: UIColor.black
            ])
        }
    }
}
