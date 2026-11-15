import StoreKit
import StoreKitTest
import XCTest

// T42.1 step B (experiment E2): StoreKit 2 against a local StoreKit configuration (NapStopPro.storekit, a resource of
// RunnerTests only; the app scheme does not use it). X01-X05 of docs/specs/T42.1.md. Runs in the ios-sim CI job
// ("XCTest (RunnerTests)"); not runnable on Windows/WSL.
//
// Every test starts from a clean session (setUp clears transactions), so tests do not depend on run order.
// Asynchronous StoreKit state is awaited by polling (at most 5 s, 100 ms steps), never by a fixed sleep.
//
// Environment probe (round 2, CI run 43662943954 on Xcode 26.6 + iOS 26.5 Simulator): the first setUp asks for the
// product for up to 10 s and prints one "StoreKitProTests diag:" line (host/test bundle, config file, StoreKit state).
// When the local StoreKit test environment returns no product although NapStopPro.storekit declares it, and the
// runtime is an iOS 26.4+ (< 27) Simulator, every test is skipped: Apple bug FB22500243 ("iOS 26.4+ simulators
// don't return StoreKit test products"), see RevenueCat/purchases-ios #6555 and #8090 (links in docs/specs/T42.1.md,
// implementation notes round 2). Anywhere else an empty product list is a real failure.
final class StoreKitProTests: XCTestCase {
  static let productId = "app.napstop.pro.lifetime"  // kProProductId in lib/features/monetization/domain/entitlement.dart
  static let storefront = "VNM"
  static let pollTimeout: TimeInterval = 5
  static let pollStepNanos: UInt64 = 100_000_000
  /// First product lookup after creating a session may come back empty for a while (RevenueCat retries 10 s).
  static let probeTimeout: TimeInterval = 10

  /// Result of the once-per-class environment probe (nil until the first setUp ran it).
  private struct Probe {
    let productCount: Int
    /// `Product.products` threw; FB22500243 shows as an empty list without an error, so this never skips.
    let lookupFailed: Bool
    let diagnostics: String
  }
  private static var probe: Probe?

  private var session: SKTestSession?

  override func setUp() async throws {
    try await super.setUp()
    // buyProduct(identifier:options:) needs iOS 17; the rest of the experiment is meaningless without it.
    guard #available(iOS 17.0, *) else {
      throw XCTSkip("StoreKitProTests need iOS 17+ (SKTestSession.buyProduct(identifier:options:))")
    }
    let url = try XCTUnwrap(
      Bundle(for: Self.self).url(forResource: "NapStopPro", withExtension: "storekit"),
      "NapStopPro.storekit is not a resource of RunnerTests (project.pbxproj)")
    let session = try SKTestSession(contentsOf: url)
    session.disableDialogs = true
    session.clearTransactions()
    session.storefront = Self.storefront
    self.session = session

    let probe = await Self.probeOnce(session: session, config: url)
    guard probe.productCount == 0 else { return }
    if !probe.lookupFailed && Self.configDeclaresProduct(url) && Self.isFB22500243Runtime {
      throw XCTSkip(
        "StoreKit test environment returns no products on this iOS 26.4+ Simulator (Apple FB22500243; "
          + "RevenueCat/purchases-ios#8090). E2 falls back to sandbox in T42.2. \(probe.diagnostics)")
    }
    XCTFail("StoreKit test environment returned no product \(Self.productId). \(probe.diagnostics)")
  }

  override func tearDown() async throws {
    session?.clearTransactions()
    session = nil
    try await super.tearDown()
  }

  // X01: the configured product loads as a family-shareable non-consumable.
  func testX01ProductLoadsAsFamilyShareableNonConsumable() async throws {
    let products = try await Product.products(for: [Self.productId])
    XCTAssertEqual(products.count, 1, "products: \(products.map(\.id))")
    let product = try XCTUnwrap(products.first)
    XCTAssertEqual(product.id, Self.productId)
    XCTAssertEqual(product.type, .nonConsumable)
    XCTAssertTrue(product.isFamilyShareable)
    XCTAssertEqual(product.displayName, "NapStop Pro")
    XCTAssertEqual(product.price, Decimal(79000))
  }

  // X02: a purchase shows up in currentEntitlements as one verified transaction of the product.
  func testX02PurchaseGrantsVerifiedEntitlement() async throws {
    let transaction = try await buyPro()
    XCTAssertEqual(transaction.productID, Self.productId)
    let granted = await waitUntil { await self.verifiedProEntitlements().count == 1 }
    XCTAssertTrue(granted, "no verified entitlement within \(Self.pollTimeout) s")
    let entitlements = await verifiedProEntitlements()
    XCTAssertEqual(entitlements.count, 1)
    XCTAssertEqual(entitlements.first?.productID, Self.productId)
    XCTAssertEqual(entitlements.first?.id, transaction.id)
  }

  // X03: refunding the purchase removes the entitlement within 5 s.
  func testX03RefundRevokesEntitlement() async throws {
    let session = try XCTUnwrap(session)
    let transaction = try await buyPro()
    let granted = await waitUntil { await self.verifiedProEntitlements().count == 1 }
    XCTAssertTrue(granted, "precondition: no entitlement after purchase")
    // SKTestSession transaction identifiers are UInt; StoreKit 2 Transaction.id is UInt64.
    try session.refundTransaction(identifier: UInt(transaction.id))
    let revoked = await waitUntil { await self.verifiedProEntitlements().isEmpty }
    XCTAssertTrue(revoked, "entitlement still present \(Self.pollTimeout) s after refund")
  }

  // X04: clearTransactions() leaves no entitlement.
  func testX04ClearTransactionsEmptiesEntitlements() async throws {
    let session = try XCTUnwrap(session)
    _ = try await buyPro()
    let granted = await waitUntil { await self.verifiedProEntitlements().count == 1 }
    XCTAssertTrue(granted, "precondition: no entitlement after purchase")
    session.clearTransactions()
    let cleared = await waitUntil { await self.allCurrentEntitlementCount() == 0 }
    XCTAssertTrue(cleared, "currentEntitlements not empty \(Self.pollTimeout) s after clearTransactions()")
  }

  // X05: the test storefront is Vietnam.
  func testX05StorefrontIsVietnam() async throws {
    var countryCode: String?
    let matched = await waitUntil {
      countryCode = await Storefront.current?.countryCode
      return countryCode == Self.storefront
    }
    XCTAssertTrue(matched, "Storefront.current?.countryCode = \(countryCode ?? "nil")")
  }

  // MARK: - Environment probe

  /// Runs once per class: polls `Product.products` for up to [probeTimeout] and prints one diagnostics line
  /// (picked up by the "XCTest cases" summary of the ios-sim job, which greps "StoreKitProTests").
  private static func probeOnce(session: SKTestSession, config url: URL) async -> Probe {
    if let cached = Self.probe { return cached }
    let start = Date()
    var products: [Product] = []
    var lookupError: String?
    while true {
      do {
        products = try await Product.products(for: [productId])
      } catch {
        lookupError = String(describing: error)
        break
      }
      if !products.isEmpty || Date().timeIntervalSince(start) >= probeTimeout { break }
      try? await Task.sleep(nanoseconds: pollStepNanos)
    }
    let elapsed = Date().timeIntervalSince(start)
    let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.intValue ?? -1
    let countryCode = await Storefront.current?.countryCode ?? "nil"
    let version = ProcessInfo.processInfo.operatingSystemVersion
    let diagnostics =
      "[iOS \(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
      + " simulator=\(isSimulator)"
      + " hostBundle=\(Bundle.main.bundleIdentifier ?? "nil")"
      + " testBundle=\(Bundle(for: StoreKitProTests.self).bundleURL.lastPathComponent)"
      + " config=\(url.lastPathComponent) size=\(size) inHostApp=\(url.path.hasPrefix(Bundle.main.bundlePath))"
      + " configDeclaresProduct=\(configDeclaresProduct(url))"
      + " products=\(products.count) after \(String(format: "%.1f", elapsed)) s"
      + " lookupError=\(lookupError ?? "none")"
      + " session.storefront=\(session.storefront) Storefront.current=\(countryCode)"
      + " session.allTransactions=\(session.allTransactions().count)]"
    print("StoreKitProTests diag: \(diagnostics)")
    let result = Probe(
      productCount: products.count, lookupFailed: lookupError != nil, diagnostics: diagnostics)
    Self.probe = result
    return result
  }

  /// Whether the configuration file itself declares the Pro product as a non-consumable (rules out a file problem).
  private static func configDeclaresProduct(_ url: URL) -> Bool {
    guard let data = try? Data(contentsOf: url),
      let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      let products = root["products"] as? [[String: Any]]
    else { return false }
    return products.contains {
      $0["productID"] as? String == productId && $0["type"] as? String == "NonConsumable"
    }
  }

  private static var isSimulator: Bool {
    #if targetEnvironment(simulator)
      return true
    #else
      return false
    #endif
  }

  /// iOS 26.4 up to (not including) 27 on the Simulator: StoreKit test products are not returned (FB22500243).
  private static var isFB22500243Runtime: Bool {
    let version = ProcessInfo.processInfo.operatingSystemVersion
    return isSimulator && version.majorVersion == 26 && version.minorVersion >= 4
  }

  // MARK: - Helpers

  private func buyPro() async throws -> Transaction {
    let session = try XCTUnwrap(session)
    guard #available(iOS 17.0, *) else { throw XCTSkip("iOS 17+ required") }
    return try await session.buyProduct(identifier: Self.productId, options: [])
  }

  /// Verified current entitlements of the Pro product only (unverified results never count, spec [A3]).
  private func verifiedProEntitlements() async -> [Transaction] {
    var result: [Transaction] = []
    for await entitlement in Transaction.currentEntitlements {
      if case .verified(let transaction) = entitlement, transaction.productID == Self.productId {
        result.append(transaction)
      }
    }
    return result
  }

  /// Every current entitlement, verified or not.
  private func allCurrentEntitlementCount() async -> Int {
    var count = 0
    for await _ in Transaction.currentEntitlements { count += 1 }
    return count
  }

  /// Polls [condition] every 100 ms until it holds or 5 s have passed; returns whether it held.
  private func waitUntil(_ condition: () async -> Bool) async -> Bool {
    let deadline = Date().addingTimeInterval(Self.pollTimeout)
    while true {
      if await condition() { return true }
      if Date() >= deadline { return false }
      try? await Task.sleep(nanoseconds: Self.pollStepNanos)
    }
  }
}
