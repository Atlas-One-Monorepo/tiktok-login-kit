import Foundation

final class TikTokLoginHostApiImpl: TikTokLoginHostApi {
  init(
    sdk: TikTokSdkAdapterProtocol = OfficialTikTokSdkAdapter(),
    logger: @escaping (String) -> Void = { NSLog("TikTokLogin %@", $0) },
    infoDictionaryProvider: @escaping () -> [String: Any] = {
      Bundle.main.infoDictionary ?? [:]
    }
  ) {
    self.sdk = sdk
    self.logger = logger
    self.infoDictionaryProvider = infoDictionaryProvider
  }

  private let logger: (String) -> Void
  private let sdk: TikTokSdkAdapterProtocol
  private let infoDictionaryProvider: () -> [String: Any]
  private var configuration: LoginConfiguration?
  private var pending: PendingAuthorization?
  private var loggingEnabled = false

  func initialize(configuration message: NativeLoginConfiguration) throws {
    precondition(Thread.isMainThread)
    let validated = try ConfigurationValidator.validate(
      clientKey: message.clientKey,
      redirectURI: message.redirectUri,
      infoDictionary: infoDictionaryProvider()
    )
    if let configuration, configuration != validated {
      throw PigeonError(
        code: "invalid_configuration",
        message: "TikTok Login is already initialized with different values.",
        details: nil
      )
    }
    configuration = validated
    log("initialize:accepted")
  }

  func authorize(
    request: NativeAuthorizationRequest,
    completion: @escaping (Result<NativeAuthorizationResult, Error>) -> Void
  ) {
    precondition(Thread.isMainThread)
    guard pending == nil else {
      completion(.success(failure(.platform, "An authorization is already pending.")))
      return
    }
    guard let configuration,
          configuration.clientKey == request.configuration.clientKey,
          configuration.redirectURL.absoluteString == request.configuration.redirectUri,
          !request.scopes.isEmpty,
          !request.state.isEmpty
    else {
      completion(.success(failure(.invalidConfiguration, "Invalid authorization request.")))
      return
    }

    let sdkRequest = sdk.makeRequest(
      scopes: Set(request.scopes),
      redirectURI: configuration.redirectURL.absoluteString,
      state: request.state
    )
    let verifier = sdkRequest.codeVerifier
    guard isValidVerifier(verifier) else {
      completion(.success(failure(.platform, "TikTok Login could not create PKCE data.")))
      return
    }

    let operation = PendingAuthorization(
      expectedRedirect: configuration.redirectURL,
      expectedState: request.state,
      codeVerifier: verifier,
      sdkRequest: sdkRequest,
      completion: completion
    )
    pending = operation
    log("authorize:started")
    let started = sdkRequest.send { [weak self, weak operation] response in
      let finish = {
        guard let self, let operation else { return }
        self.handle(response: response, operation: operation)
      }
      if Thread.isMainThread {
        finish()
      } else {
        DispatchQueue.main.async(execute: finish)
      }
    }
    if !started, takePending(operation) != nil {
      log("authorize:platform")
      completion(.success(ResponseMapper.platformFailure()))
    }
  }

  func cancelAuthorization() throws -> Bool {
    precondition(Thread.isMainThread)
    guard let operation = pending else { return false }
    pending = nil
    log("cancel:application")
    operation.completion(
      .success(NativeAuthorizationResult(status: .cancelled, grantedScopes: []))
    )
    return true
  }

  func isTikTokInstalled() throws -> Bool {
    precondition(Thread.isMainThread)
    return sdk.isTikTokInstalled()
  }

  func setDebugLoggingEnabled(enabled: Bool) throws {
    precondition(Thread.isMainThread)
    #if DEBUG
      loggingEnabled = enabled
    #else
      loggingEnabled = false
    #endif
  }

  private func log(_ event: String) {
    #if DEBUG
      if loggingEnabled { logger(event) }
    #endif
  }

  func handle(callbackURL: URL) -> Bool {
    precondition(Thread.isMainThread)
    guard let operation = pending else { return false }
    guard CallbackValidator.matches(
      callback: callbackURL,
      expectedBase: operation.expectedRedirect
    ) else {
      return false
    }
    guard CallbackValidator.hasExpectedState(
      callbackURL,
      expected: operation.expectedState
    ) else {
      return false
    }
    guard sdk.handleOpenURL(callbackURL) else {
      finish(operation, with: ResponseMapper.callbackMismatch())
      return true
    }
    return true
  }

  func clearForDetach() {
    precondition(Thread.isMainThread)
    guard let operation = pending else { return }
    finish(operation, with: ResponseMapper.platformFailure())
  }

  private func handle(
    response: SdkAuthorizationResponse,
    operation: PendingAuthorization
  ) {
    guard pending === operation else { return }
    let result = ResponseMapper.map(
      response,
      expectedState: operation.expectedState,
      codeVerifier: operation.codeVerifier
    )
    guard let result else { return }
    finish(operation, with: result)
  }

  private func finish(
    _ operation: PendingAuthorization,
    with result: NativeAuthorizationResult
  ) {
    guard takePending(operation) != nil else { return }
    switch result.status {
    case .success: log("authorize:success")
    case .failure: log("authorize:failure")
    case .cancelled: log("authorize:cancelled")
    }
    operation.completion(.success(result))
  }

  private func takePending(_ operation: PendingAuthorization) -> PendingAuthorization? {
    guard pending === operation else { return nil }
    pending = nil
    return operation
  }

  private func failure(_ error: NativeLoginError, _ message: String) -> NativeAuthorizationResult {
    NativeAuthorizationResult(
      status: .failure,
      grantedScopes: [],
      error: error,
      message: message
    )
  }

  private func isValidVerifier(_ value: String) -> Bool {
    (43...128).contains(value.count)
      && value.range(of: #"^[A-Za-z0-9._~-]+$"#, options: .regularExpression) != nil
  }
}

private final class PendingAuthorization: CustomStringConvertible {
  init(
    expectedRedirect: URL,
    expectedState: String,
    codeVerifier: String,
    sdkRequest: TikTokAuthorizationRequestProtocol,
    completion: @escaping (Result<NativeAuthorizationResult, Error>) -> Void
  ) {
    self.expectedRedirect = expectedRedirect
    self.expectedState = expectedState
    self.codeVerifier = codeVerifier
    self.sdkRequest = sdkRequest
    self.completion = completion
  }

  let expectedRedirect: URL
  let expectedState: String
  let codeVerifier: String
  let sdkRequest: TikTokAuthorizationRequestProtocol
  let completion: (Result<NativeAuthorizationResult, Error>) -> Void

  var description: String { "PendingAuthorization(<redacted>)" }
}
