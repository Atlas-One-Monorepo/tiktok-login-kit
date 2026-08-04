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

  func testAuthenticatesOneBoundedQueryState() throws {
    let valid = try XCTUnwrap(
      URL(string: "https://example.com/tiktok/callback?code=value&state=state")
    )
    let missing = try XCTUnwrap(URL(string: "https://example.com/tiktok/callback"))
    let empty = try XCTUnwrap(URL(string: "https://example.com/tiktok/callback?state="))
    let duplicate = try XCTUnwrap(
      URL(string: "https://example.com/tiktok/callback?state=one&state=two")
    )
    let oversized = try XCTUnwrap(
      URL(string: "https://example.com/tiktok/callback?state=" + String(repeating: "x", count: 513))
    )

    XCTAssertTrue(CallbackValidator.hasExpectedState(valid, expected: "state"))
    XCTAssertFalse(CallbackValidator.hasExpectedState(missing, expected: "state"))
    XCTAssertFalse(CallbackValidator.hasExpectedState(empty, expected: "state"))
    XCTAssertFalse(CallbackValidator.hasExpectedState(duplicate, expected: "state"))
    XCTAssertFalse(CallbackValidator.hasExpectedState(oversized, expected: "state"))
    XCTAssertFalse(CallbackValidator.hasExpectedState(valid, expected: "stale"))
  }

  func testRejectsMalformedStateEncoding() {
    let malformed = URL(string: "https://example.com/tiktok/callback?state=%ZZ")
    XCTAssertNotNil(malformed)
    XCTAssertFalse(
      CallbackValidator.hasExpectedState(malformed!, expected: "state")
    )
  }

  func testStateComparisonRejectsMissingAndOversizedValues() {
    XCTAssertTrue(CallbackValidator.stateMatches("state", expected: "state"))
    XCTAssertFalse(CallbackValidator.stateMatches(nil, expected: "state"))
    XCTAssertFalse(CallbackValidator.stateMatches("", expected: "state"))
    XCTAssertFalse(CallbackValidator.stateMatches("stale", expected: "state"))
    XCTAssertFalse(
      CallbackValidator.stateMatches(
        String(repeating: "x", count: 513),
        expected: "state"
      )
    )
  }
}
