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

  static func hasExpectedState(_ callback: URL, expected: String) -> Bool {
    guard let components = URLComponents(
      url: callback,
      resolvingAgainstBaseURL: false
    ),
          let values = components.queryItems?.filter({ $0.name == "state" }),
          values.count == 1,
          let returned = values[0].value,
          !returned.isEmpty,
          returned.utf8.count <= maxStateBytes
    else {
      return false
    }
    return stateMatches(returned, expected: expected)
  }

  static func stateMatches(_ returned: String?, expected: String) -> Bool {
    guard let returned,
          !returned.isEmpty,
          returned.utf8.count <= maxStateBytes,
          expected.utf8.count <= maxStateBytes
    else {
      return false
    }
    return constantTimeEquals(returned, expected)
  }

  private static func effectivePort(_ components: URLComponents) -> Int {
    components.port ?? 443
  }

  private static func decodedPath(_ components: URLComponents) -> String {
    components.percentEncodedPath.removingPercentEncoding ?? components.percentEncodedPath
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

  private static let maxStateBytes = 512
}
