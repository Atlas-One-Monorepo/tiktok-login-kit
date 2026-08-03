import Foundation
import TikTokOpenAuthSDK
import TikTokOpenSDKCore
import UIKit

struct SdkAuthorizationResponse {
  let authorizationCode: String?
  let state: String?
  let grantedScopes: Set<String>
  let oauthError: String?
  let errorDescription: String?
  let numericErrorCode: Int
  let diagnosticId: String?
}

protocol TikTokAuthorizationRequestProtocol: AnyObject {
  var codeVerifier: String { get }
  func send(completion: @escaping (SdkAuthorizationResponse) -> Void) -> Bool
}

protocol TikTokSdkAdapterProtocol {
  func makeRequest(
    scopes: Set<String>,
    redirectURI: String,
    state: String
  ) -> TikTokAuthorizationRequestProtocol
  func handleOpenURL(_ url: URL) -> Bool
  func isTikTokInstalled() -> Bool
}

final class OfficialTikTokAuthorizationRequest: TikTokAuthorizationRequestProtocol {
  init(scopes: Set<String>, redirectURI: String, state: String) {
    request = TikTokAuthRequest(scopes: scopes, redirectURI: redirectURI)
    request.state = state
    request.isWebAuth = false
  }

  private let request: TikTokAuthRequest

  var codeVerifier: String { request.pkce.codeVerifier }

  func send(completion: @escaping (SdkAuthorizationResponse) -> Void) -> Bool {
    request.send { response in
      guard let response = response as? TikTokAuthResponse else {
        completion(
          SdkAuthorizationResponse(
            authorizationCode: nil,
            state: nil,
            grantedScopes: [],
            oauthError: nil,
            errorDescription: nil,
            numericErrorCode: TikTokAuthResponseErrorCode.unknown.rawValue,
            diagnosticId: nil
          )
        )
        return
      }
      completion(
        SdkAuthorizationResponse(
          authorizationCode: response.authCode,
          state: response.state,
          grantedScopes: response.grantedPermissions ?? [],
          oauthError: response.error,
          errorDescription: response.errorDescription,
          numericErrorCode: response.errorCode.rawValue,
          diagnosticId: response.responseID
        )
      )
    }
  }
}

struct OfficialTikTokSdkAdapter: TikTokSdkAdapterProtocol {
  func makeRequest(
    scopes: Set<String>,
    redirectURI: String,
    state: String
  ) -> TikTokAuthorizationRequestProtocol {
    OfficialTikTokAuthorizationRequest(
      scopes: scopes,
      redirectURI: redirectURI,
      state: state
    )
  }

  func handleOpenURL(_ url: URL) -> Bool {
    TikTokURLHandler.handleOpenURL(url)
  }

  func isTikTokInstalled() -> Bool {
    UIApplication.shared.isTikTokInstalled()
  }
}
