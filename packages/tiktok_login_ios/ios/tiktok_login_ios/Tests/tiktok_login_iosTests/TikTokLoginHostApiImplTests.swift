import XCTest
import TikTokOpenAuthSDK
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

  func testUnexpectedCallbackIsIgnoredAndLaterValidCallbackCanComplete() throws {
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

    XCTAssertFalse(
      host.handle(callbackURL: URL(
        string: "https://evil.example/tiktok/callback?state=state"
      )!)
    )
    XCTAssertNil(result)
    XCTAssertFalse(adapter.didHandleURL)

    XCTAssertFalse(
      host.handle(callbackURL: URL(
        string: "https://example.com/tiktok/callback?code=value"
      )!)
    )
    XCTAssertTrue(
      host.handle(callbackURL: URL(
        string: "https://example.com/tiktok/callback?code=value&state=state"
      )!)
    )
    adapter.request.complete(
      SdkAuthorizationResponse(
        authorizationCode: "code",
        state: "state",
        grantedScopes: [],
        oauthError: nil,
        errorDescription: nil,
        numericErrorCode: 0,
        diagnosticId: nil
      )
    )
    XCTAssertEqual(result?.status, .success)
  }

  func testWrongStateResponsePreservesPendingAuthorization() throws {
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

    adapter.request.complete(
      SdkAuthorizationResponse(
        authorizationCode: nil,
        state: "stale",
        grantedScopes: [],
        oauthError: "server_error",
        errorDescription: nil,
        numericErrorCode: -4,
        diagnosticId: nil
      )
    )
    XCTAssertNil(result)

    adapter.request.complete(
      SdkAuthorizationResponse(
        authorizationCode: "code",
        state: "state",
        grantedScopes: [],
        oauthError: nil,
        errorDescription: nil,
        numericErrorCode: 0,
        diagnosticId: nil
      )
    )
    XCTAssertEqual(result?.status, .success)
  }

  func testMatchingStateCancellationAndOAuthErrorAreTerminal() throws {
    let adapter = FakeSdkAdapter()
    let host = makeHost(adapter: adapter)
    try host.initialize(
      configuration: NativeLoginConfiguration(
        clientKey: "client",
        redirectUri: "https://example.com/tiktok/callback"
      )
    )
    var cancelled: NativeAuthorizationResult?
    host.authorize(request: makeRequest()) {
      if case .success(let value) = $0 { cancelled = value }
    }
    adapter.request.complete(
      SdkAuthorizationResponse(
        authorizationCode: nil,
        state: "state",
        grantedScopes: [],
        oauthError: "access_denied",
        errorDescription: nil,
        numericErrorCode: TikTokAuthResponseErrorCode.cancelled.rawValue,
        diagnosticId: nil
      )
    )
    XCTAssertEqual(cancelled?.status, .cancelled)

    var failed: NativeAuthorizationResult?
    host.authorize(request: makeRequest()) {
      if case .success(let value) = $0 { failed = value }
    }
    adapter.request.complete(
      SdkAuthorizationResponse(
        authorizationCode: nil,
        state: "state",
        grantedScopes: [],
        oauthError: "server_error",
        errorDescription: "server unavailable",
        numericErrorCode: -4,
        diagnosticId: "request-123"
      )
    )
    XCTAssertEqual(failed?.error, .server)
  }

  func testMatchingStateURLRejectedBySDKFinishesCredentialFreeMismatch() throws {
    let adapter = FakeSdkAdapter(handleURLResult: false)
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
      host.handle(callbackURL: URL(
        string: "https://example.com/tiktok/callback?state=state"
      )!)
    )
    XCTAssertTrue(adapter.didHandleURL)
    XCTAssertEqual(result?.error, .callbackMismatch)
    XCTAssertNil(result?.authorizationCode)
    XCTAssertNil(result?.codeVerifier)
  }

  func testStaleCallbackCannotConsumeLaterAuthorization() throws {
    let adapter = FakeSdkAdapter()
    let host = makeHost(adapter: adapter)
    try host.initialize(
      configuration: NativeLoginConfiguration(
        clientKey: "client",
        redirectUri: "https://example.com/tiktok/callback"
      )
    )
    var first: NativeAuthorizationResult?
    host.authorize(request: makeRequest()) {
      if case .success(let value) = $0 { first = value }
    }
    adapter.request.complete(
      SdkAuthorizationResponse(
        authorizationCode: "old",
        state: "state",
        grantedScopes: [],
        oauthError: nil,
        errorDescription: nil,
        numericErrorCode: 0,
        diagnosticId: nil
      )
    )
    XCTAssertEqual(first?.status, .success)

    var second: NativeAuthorizationResult?
    host.authorize(request: makeRequest(state: "new-state")) {
      if case .success(let value) = $0 { second = value }
    }
    XCTAssertFalse(
      host.handle(callbackURL: URL(
        string: "https://example.com/tiktok/callback?code=old&state=state"
      )!)
    )
    XCTAssertNil(second)

    XCTAssertTrue(
      host.handle(callbackURL: URL(
        string: "https://example.com/tiktok/callback?code=new&state=new-state"
      )!)
    )
    adapter.request.complete(
      SdkAuthorizationResponse(
        authorizationCode: "new",
        state: "new-state",
        grantedScopes: [],
        oauthError: nil,
        errorDescription: nil,
        numericErrorCode: 0,
        diagnosticId: nil
      )
    )
    XCTAssertEqual(second?.authorizationCode, "new")
  }

  func testStatelessSdkCancellationCompletesAndAllowsRetry() throws {
    let adapter = FakeSdkAdapter()
    let host = makeHost(adapter: adapter)
    try host.initialize(configuration: NativeLoginConfiguration(
      clientKey: "client",
      redirectUri: "https://example.com/tiktok/callback"
    ))
    var cancelled: NativeAuthorizationResult?
    host.authorize(request: makeRequest()) {
      if case .success(let value) = $0 { cancelled = value }
    }

    adapter.request.complete(
      SdkAuthorizationResponse(
        authorizationCode: nil,
        state: nil,
        grantedScopes: [],
        oauthError: "access_denied",
        errorDescription: "User cancelled authorization",
        numericErrorCode: TikTokAuthResponseErrorCode.cancelled.rawValue,
        diagnosticId: nil
      ).supplyingRequestStateForInternalTerminalResponse("state")
    )
    XCTAssertEqual(cancelled?.status, .cancelled)

    var retry: NativeAuthorizationResult?
    host.authorize(request: makeRequest(state: "retry-state")) {
      if case .success(let value) = $0 { retry = value }
    }
    adapter.request.complete(SdkAuthorizationResponse(
      authorizationCode: "retry-code",
      state: "retry-state",
      grantedScopes: [],
      oauthError: nil,
      errorDescription: nil,
      numericErrorCode: TikTokAuthResponseErrorCode.noError.rawValue,
      diagnosticId: nil
    ))
    XCTAssertEqual(retry?.authorizationCode, "retry-code")
  }

  func testStatelessSdkErrorCompletesAndAllowsRetry() throws {
    let adapter = FakeSdkAdapter()
    let host = makeHost(adapter: adapter)
    try host.initialize(configuration: NativeLoginConfiguration(
      clientKey: "client",
      redirectUri: "https://example.com/tiktok/callback"
    ))
    var failure: NativeAuthorizationResult?
    host.authorize(request: makeRequest()) {
      if case .success(let value) = $0 { failure = value }
    }

    adapter.request.complete(
      SdkAuthorizationResponse(
        authorizationCode: nil,
        state: nil,
        grantedScopes: [],
        oauthError: "server_error",
        errorDescription: "Unavailable",
        numericErrorCode: TikTokAuthResponseErrorCode.webviewError.rawValue,
        diagnosticId: nil
      ).supplyingRequestStateForInternalTerminalResponse("state")
    )
    XCTAssertEqual(failure?.status, .failure)
    XCTAssertEqual(failure?.error, .server)

    var retry: NativeAuthorizationResult?
    host.authorize(request: makeRequest(state: "retry-state")) {
      if case .success(let value) = $0 { retry = value }
    }
    adapter.request.complete(SdkAuthorizationResponse(
      authorizationCode: "retry-code",
      state: "retry-state",
      grantedScopes: [],
      oauthError: nil,
      errorDescription: nil,
      numericErrorCode: TikTokAuthResponseErrorCode.noError.rawValue,
      diagnosticId: nil
    ))
    XCTAssertEqual(retry?.authorizationCode, "retry-code")
  }

  func testClearForDetachCompletesPendingAuthorizationOnce() throws {
    let adapter = FakeSdkAdapter()
    let host = makeHost(adapter: adapter)
    try host.initialize(configuration: NativeLoginConfiguration(
      clientKey: "client",
      redirectUri: "https://example.com/tiktok/callback"
    ))
    var results: [NativeAuthorizationResult] = []
    host.authorize(request: makeRequest()) {
      if case .success(let value) = $0 { results.append(value) }
    }

    host.clearForDetach()
    host.clearForDetach()

    XCTAssertEqual(results.count, 1)
    XCTAssertEqual(results.first?.status, .failure)
    XCTAssertEqual(results.first?.error, .platform)
  }

  func testLoggingIsOptInAndUsesOnlyFixedLifecycleEvents() throws {
    var events: [String] = []
    let host = makeHost(adapter: FakeSdkAdapter(), logger: { events.append($0) })
    let request = makeRequest(state: "secret")
    try host.initialize(configuration: request.configuration)
    XCTAssertTrue(events.isEmpty)
    try host.setDebugLoggingEnabled(enabled: true)
    host.authorize(request: request) { _ in }
    XCTAssertTrue(try host.cancelAuthorization())
    try host.setDebugLoggingEnabled(enabled: false)
    try host.initialize(configuration: request.configuration)
    #if DEBUG
      XCTAssertEqual(events, ["authorize:started", "cancel:application"])
    #else
      XCTAssertTrue(events.isEmpty)
    #endif
  }

  private func makeHost(
    adapter: FakeSdkAdapter,
    logger: @escaping (String) -> Void = { _ in }
  ) -> TikTokLoginHostApiImpl {
    TikTokLoginHostApiImpl(
      sdk: adapter,
      logger: logger,
      infoDictionaryProvider: {
        [
          "TikTokClientKey": "client",
          "CFBundleURLTypes": [["CFBundleURLSchemes": ["client"]]],
        ]
      }
    )
  }

  private func makeRequest(state: String = "state") -> NativeAuthorizationRequest {
    NativeAuthorizationRequest(
      configuration: NativeLoginConfiguration(
        clientKey: "client",
        redirectUri: "https://example.com/tiktok/callback"
      ),
      scopes: ["user.info.basic"],
      state: state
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
  let handleURLResult: Bool
  var didHandleURL = false

  init(handleURLResult: Bool = true) {
    self.handleURLResult = handleURLResult
  }

  func makeRequest(
    scopes: Set<String>,
    redirectURI: String,
    state: String
  ) -> TikTokAuthorizationRequestProtocol {
    request
  }

  func handleOpenURL(_ url: URL) -> Bool {
    didHandleURL = true
    return handleURLResult
  }

  func isTikTokInstalled() -> Bool { true }
}
