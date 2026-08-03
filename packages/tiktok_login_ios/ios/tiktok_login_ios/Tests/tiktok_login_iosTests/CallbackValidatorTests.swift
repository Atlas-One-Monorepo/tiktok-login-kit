import XCTest
@testable import tiktok_login_ios

final class CallbackValidatorTests: XCTestCase {
  func testMatchesExactBaseAndAllowsCallbackQuery() throws {
    let expected = try XCTUnwrap(URL(string: "https://Example.com:443/tiktok/callback"))
    let actual = try XCTUnwrap(
      URL(string: "https://example.com/tiktok/callback?code=secret&state=value")
    )

    XCTAssertTrue(CallbackValidator.matches(callback: actual, expectedBase: expected))
  }

  func testRejectsPathPrefixHostAndFragmentMismatches() throws {
    let expected = try XCTUnwrap(URL(string: "https://example.com/tiktok/callback"))
    let invalid = [
      "https://example.com/tiktok/callback/extra?code=value",
      "https://other.example/tiktok/callback?code=value",
      "http://example.com/tiktok/callback?code=value",
      "https://example.com/tiktok/callback?code=value#fragment",
    ]

    for value in invalid {
      XCTAssertFalse(
        CallbackValidator.matches(
          callback: try XCTUnwrap(URL(string: value)),
          expectedBase: expected
        ),
        value
      )
    }
  }
}
