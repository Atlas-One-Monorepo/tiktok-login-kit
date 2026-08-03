import Foundation

enum Sanitizer {
  static func diagnostic(_ value: String?, maxLength: Int = 128) -> String? {
    guard let value, !value.isEmpty, value.count <= maxLength else { return nil }
    let lower = value.lowercased()
    let forbidden = [
      "://", "code=", "state=", "code_verifier", "access_token", "refresh_token",
    ]
    guard !forbidden.contains(where: lower.contains),
          value.unicodeScalars.allSatisfy({
            !CharacterSet.controlCharacters.contains($0)
          })
    else {
      return nil
    }
    return value
  }

  static func identifier(_ value: String?) -> String? {
    guard let value = diagnostic(value),
          value.range(of: #"^[A-Za-z0-9._:-]{1,128}$"#, options: .regularExpression) != nil
    else {
      return nil
    }
    return value
  }
}
