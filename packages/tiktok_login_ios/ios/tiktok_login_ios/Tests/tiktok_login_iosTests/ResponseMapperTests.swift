import XCTest
import TikTokOpenAuthSDK
@testable import tiktok_login_ios

final class ResponseMapperTests: XCTestCase {
  func testMapsMatchingSuccess() throws {
    let result = try XCTUnwrap(ResponseMapper.map(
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
    ))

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

    XCTAssertNil(result)
  }

  func testOAuthErrorRequiresMatchingState() throws {
    let rejected = ResponseMapper.map(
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

    XCTAssertNil(rejected)

    let result = try XCTUnwrap(ResponseMapper.map(
      SdkAuthorizationResponse(
        authorizationCode: nil,
        state: "state",
        grantedScopes: [],
        oauthError: "invalid_scope",
        errorDescription: "Invalid scope",
        numericErrorCode: -2,
        diagnosticId: "request-123"
      ),
      expectedState: "state",
      codeVerifier: String(repeating: "a", count: 64)
    ))

    XCTAssertEqual(result.status, .failure)
    XCTAssertEqual(result.error, .invalidScope)
  }

  func testMatchingStateCancellationIsTerminal() throws {
    let result = try XCTUnwrap(ResponseMapper.map(
      SdkAuthorizationResponse(
        authorizationCode: nil,
        state: "state",
        grantedScopes: [],
        oauthError: "access_denied",
        errorDescription: nil,
        numericErrorCode: TikTokAuthResponseErrorCode.cancelled.rawValue,
        diagnosticId: nil
      ),
      expectedState: "state",
      codeVerifier: String(repeating: "a", count: 64)
    ))

    XCTAssertEqual(result.status, .cancelled)
  }

  func testSdkBoundarySuppliesStateOnlyForStatelessTerminalResponses() {
    let cancellation = SdkAuthorizationResponse(
      authorizationCode: nil,
      state: nil,
      grantedScopes: [],
      oauthError: "access_denied",
      errorDescription: "User cancelled authorization",
      numericErrorCode: TikTokAuthResponseErrorCode.cancelled.rawValue,
      diagnosticId: nil
    ).supplyingRequestStateForInternalTerminalResponse("expected")
    XCTAssertEqual(cancellation.state, "expected")

    let error = SdkAuthorizationResponse(
      authorizationCode: nil,
      state: nil,
      grantedScopes: [],
      oauthError: "server_error",
      errorDescription: "Unavailable",
      numericErrorCode: TikTokAuthResponseErrorCode.webviewError.rawValue,
      diagnosticId: nil
    ).supplyingRequestStateForInternalTerminalResponse("expected")
    XCTAssertEqual(error.state, "expected")

    let stateLessSuccess = SdkAuthorizationResponse(
      authorizationCode: "sentinel-code",
      state: nil,
      grantedScopes: [],
      oauthError: nil,
      errorDescription: nil,
      numericErrorCode: TikTokAuthResponseErrorCode.noError.rawValue,
      diagnosticId: nil
    ).supplyingRequestStateForInternalTerminalResponse("expected")
    XCTAssertNil(stateLessSuccess.state)

    let mismatched = SdkAuthorizationResponse(
      authorizationCode: nil,
      state: "stale",
      grantedScopes: [],
      oauthError: "server_error",
      errorDescription: nil,
      numericErrorCode: TikTokAuthResponseErrorCode.webviewError.rawValue,
      diagnosticId: nil
    ).supplyingRequestStateForInternalTerminalResponse("expected")
    XCTAssertEqual(mismatched.state, "stale")
  }
}
