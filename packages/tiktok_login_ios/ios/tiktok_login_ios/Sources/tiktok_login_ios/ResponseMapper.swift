import Foundation
import TikTokOpenAuthSDK

enum ResponseMapper {
  static func map(
    _ response: SdkAuthorizationResponse,
    expectedState: String,
    codeVerifier: String
  ) -> NativeAuthorizationResult {
    if isCancellation(response) {
      return NativeAuthorizationResult(status: .cancelled, grantedScopes: [])
    }
    if let error = mapError(response) {
      return NativeAuthorizationResult(
        status: .failure,
        grantedScopes: [],
        error: error,
        message: Sanitizer.diagnostic(response.errorDescription, maxLength: 256),
        platformCode: Sanitizer.identifier(platformCode(response)),
        diagnosticId: Sanitizer.identifier(response.diagnosticId)
      )
    }
    guard let code = response.authorizationCode,
          !code.isEmpty,
          !codeVerifier.isEmpty,
          let returnedState = response.state,
          constantTimeEquals(returnedState, expectedState)
    else {
      return callbackMismatch()
    }
    return NativeAuthorizationResult(
      status: .success,
      authorizationCode: code,
      codeVerifier: codeVerifier,
      state: returnedState,
      grantedScopes: response.grantedScopes.sorted()
    )
  }

  static func callbackMismatch() -> NativeAuthorizationResult {
    NativeAuthorizationResult(
      status: .failure,
      grantedScopes: [],
      error: .callbackMismatch,
      message: "The authorization callback could not be validated."
    )
  }

  static func platformFailure() -> NativeAuthorizationResult {
    NativeAuthorizationResult(
      status: .failure,
      grantedScopes: [],
      error: .platform,
      message: "TikTok Login could not start."
    )
  }

  private static func isCancellation(_ response: SdkAuthorizationResponse) -> Bool {
    response.numericErrorCode == TikTokAuthResponseErrorCode.cancelled.rawValue
      && (response.oauthError == nil || response.oauthError == "access_denied")
  }

  private static func mapError(_ response: SdkAuthorizationResponse) -> NativeLoginError? {
    switch response.oauthError {
    case "invalid_request": return .invalidRequest
    case "invalid_scope": return .invalidScope
    case "access_denied": return .accessDenied
    case "unauthorized_client": return .unauthorizedClient
    case "unsupported_response_type": return .unsupported
    case "server_error": return .server
    case "temporarily_unavailable": return .temporarilyUnavailable
    case .some(_): return .unknown
    case nil: break
    }
    switch response.numericErrorCode {
    case TikTokAuthResponseErrorCode.noError.rawValue: return nil
    case TikTokAuthResponseErrorCode.denied.rawValue: return .accessDenied
    case TikTokAuthResponseErrorCode.unsupported.rawValue: return .unsupported
    case TikTokAuthResponseErrorCode.webviewError.rawValue: return .network
    case TikTokAuthResponseErrorCode.missingParams.rawValue: return .invalidRequest
    default: return .unknown
    }
  }

  private static func platformCode(_ response: SdkAuthorizationResponse) -> String? {
    response.oauthError ?? String(response.numericErrorCode)
  }

  private static func constantTimeEquals(_ left: String, _ right: String) -> Bool {
    let lhs = Array(left.utf8)
    let rhs = Array(right.utf8)
    var difference = lhs.count ^ rhs.count
    for index in 0..<max(lhs.count, rhs.count) {
      difference |= (index < lhs.count ? Int(lhs[index]) : 0)
        ^ (index < rhs.count ? Int(rhs[index]) : 0)
    }
    return difference == 0
  }
}
