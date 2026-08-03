import XCTest
@testable import tiktok_login_ios

final class ResponseMapperTests: XCTestCase {
  func testMapsMatchingSuccess() {
    let result = ResponseMapper.map(
      SdkAuthorizationResponse(
        authorizationCode: "code",
        state: "state",
        grantedScopes: ["user.info.basic"],
        oauthError: nil,
        errorDescription: nil,
        numericErrorCode: 0,
        diagnosticId: nil
      ),
      expectedState: "state",
      codeVerifier: String(repeating: "a", count: 64)
    )

    XCTAssertEqual(result.status, .success)
    XCTAssertEqual(result.authorizationCode, "code")
    XCTAssertEqual(result.grantedScopes, ["user.info.basic"])
  }

  func testMismatchedStateDropsCredentials() {
    let result = ResponseMapper.map(
      SdkAuthorizationResponse(
        authorizationCode: "sentinel-code",
        state: "wrong",
        grantedScopes: [],
        oauthError: nil,
        errorDescription: nil,
        numericErrorCode: 0,
        diagnosticId: nil
      ),
      expectedState: "expected",
      codeVerifier: "sentinel-" + String(repeating: "v", count: 50)
    )

    XCTAssertEqual(result.status, .failure)
    XCTAssertEqual(result.error, .callbackMismatch)
    XCTAssertNil(result.authorizationCode)
    XCTAssertNil(result.codeVerifier)
    XCTAssertNil(result.state)
  }

  func testOAuthErrorTakesPrecedence() {
    let result = ResponseMapper.map(
      SdkAuthorizationResponse(
        authorizationCode: nil,
        state: nil,
        grantedScopes: [],
        oauthError: "invalid_scope",
        errorDescription: "Invalid scope",
        numericErrorCode: -2,
        diagnosticId: "request-123"
      ),
      expectedState: "state",
      codeVerifier: String(repeating: "a", count: 64)
    )

    XCTAssertEqual(result.status, .failure)
    XCTAssertEqual(result.error, .invalidScope)
  }
}
