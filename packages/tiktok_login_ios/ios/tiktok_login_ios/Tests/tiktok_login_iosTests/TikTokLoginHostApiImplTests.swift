import XCTest
@testable import tiktok_login_ios

final class TikTokLoginHostApiImplTests: XCTestCase {
  func testCompletesMatchingAuthorizationOnce() throws {
    let adapter = FakeSdkAdapter()
    let host = makeHost(adapter: adapter)
    try host.initialize(
      configuration: NativeLoginConfiguration(
        clientKey: "client",
        redirectUri: "https://example.com/tiktok/callback"
      )
    )
    var results: [NativeAuthorizationResult] = []

    host.authorize(
      request: makeRequest()
    ) { result in
      if case .success(let value) = result { results.append(value) }
    }
    adapter.request.complete(
      SdkAuthorizationResponse(
        authorizationCode: "code",
        state: "state",
        grantedScopes: ["user.info.basic"],
        oauthError: nil,
        errorDescription: nil,
        numericErrorCode: 0,
        diagnosticId: nil
      )
    )
    adapter.request.complete(
      SdkAuthorizationResponse(
        authorizationCode: "duplicate",
        state: "state",
        grantedScopes: [],
        oauthError: nil,
        errorDescription: nil,
        numericErrorCode: 0,
        diagnosticId: nil
      )
    )

    XCTAssertEqual(results.count, 1)
    XCTAssertEqual(results.first?.authorizationCode, "code")
  }

  func testUnexpectedCallbackFailsClosed() throws {
    let adapter = FakeSdkAdapter()
    let host = makeHost(adapter: adapter)
    try host.initialize(
      configuration: NativeLoginConfiguration(
        clientKey: "client",
        redirectUri: "https://example.com/tiktok/callback"
      )
    )
    var result: NativeAuthorizationResult?
    host.authorize(request: makeRequest()) {
      if case .success(let value) = $0 { result = value }
    }

    XCTAssertTrue(
      host.handle(callbackURL: URL(string: "https://evil.example/tiktok/callback")!)
    )
    XCTAssertEqual(result?.error, .callbackMismatch)
    XCTAssertFalse(adapter.didHandleURL)
  }

  private func makeHost(adapter: FakeSdkAdapter) -> TikTokLoginHostApiImpl {
    TikTokLoginHostApiImpl(
      sdk: adapter,
      infoDictionaryProvider: {
        [
          "TikTokClientKey": "client",
          "CFBundleURLTypes": [["CFBundleURLSchemes": ["client"]]],
        ]
      }
    )
  }

  private func makeRequest() -> NativeAuthorizationRequest {
    NativeAuthorizationRequest(
      configuration: NativeLoginConfiguration(
        clientKey: "client",
        redirectUri: "https://example.com/tiktok/callback"
      ),
      scopes: ["user.info.basic"],
      state: "state"
    )
  }
}

private final class FakeRequest: TikTokAuthorizationRequestProtocol {
  let codeVerifier = String(repeating: "a", count: 64)
  var completion: ((SdkAuthorizationResponse) -> Void)?

  func send(completion: @escaping (SdkAuthorizationResponse) -> Void) -> Bool {
    self.completion = completion
    return true
  }

  func complete(_ response: SdkAuthorizationResponse) {
    completion?(response)
  }
}

private final class FakeSdkAdapter: TikTokSdkAdapterProtocol {
  let request = FakeRequest()
  var didHandleURL = false

  func makeRequest(
    scopes: Set<String>,
    redirectURI: String,
    state: String
  ) -> TikTokAuthorizationRequestProtocol {
    request
  }

  func handleOpenURL(_ url: URL) -> Bool {
    didHandleURL = true
    return true
  }

  func isTikTokInstalled() -> Bool { true }
}
