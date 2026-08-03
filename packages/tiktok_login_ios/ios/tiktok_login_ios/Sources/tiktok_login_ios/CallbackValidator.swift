import Foundation

enum CallbackValidator {
  static func isSecureBaseURL(_ url: URL) -> Bool {
    guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
      return false
    }
    return components.scheme?.lowercased() == "https"
      && !(components.host ?? "").isEmpty
      && components.user == nil
      && components.password == nil
      && components.query == nil
      && components.fragment == nil
  }

  static func matches(callback: URL, expectedBase: URL) -> Bool {
    guard isSecureBaseURL(expectedBase),
          let actual = URLComponents(url: callback, resolvingAgainstBaseURL: false),
          let expected = URLComponents(url: expectedBase, resolvingAgainstBaseURL: false),
          actual.scheme?.lowercased() == expected.scheme?.lowercased(),
          actual.host?.lowercased() == expected.host?.lowercased(),
          effectivePort(actual) == effectivePort(expected),
          decodedPath(actual) == decodedPath(expected),
          actual.user == nil,
          actual.password == nil,
          actual.fragment == nil
    else {
      return false
    }
    return true
  }

  private static func effectivePort(_ components: URLComponents) -> Int {
    components.port ?? 443
  }

  private static func decodedPath(_ components: URLComponents) -> String {
    components.percentEncodedPath.removingPercentEncoding ?? components.percentEncodedPath
  }
}
