import Foundation

struct LoginConfiguration: Equatable {
  let clientKey: String
  let redirectURL: URL
}

enum ConfigurationValidator {
  static func validate(
    clientKey: String,
    redirectURI: String,
    infoDictionary: [String: Any] = Bundle.main.infoDictionary ?? [:]
  ) throws -> LoginConfiguration {
    guard !clientKey.isEmpty,
          let redirectURL = URL(string: redirectURI),
          CallbackValidator.isSecureBaseURL(redirectURL)
    else {
      throw safeConfigurationError("Invalid TikTok Login runtime configuration.")
    }

    guard infoDictionary["TikTokClientKey"] as? String == clientKey else {
      throw safeConfigurationError("TikTokClientKey does not match the Dart client key.")
    }

    let urlTypes = infoDictionary["CFBundleURLTypes"] as? [[String: Any]] ?? []
    let schemes = urlTypes.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
    guard schemes.contains(clientKey) else {
      throw safeConfigurationError("The TikTok client-key URL scheme is missing.")
    }

    return LoginConfiguration(clientKey: clientKey, redirectURL: redirectURL)
  }

  private static func safeConfigurationError(_ message: String) -> PigeonError {
    PigeonError(code: "invalid_configuration", message: message, details: nil)
  }
}
