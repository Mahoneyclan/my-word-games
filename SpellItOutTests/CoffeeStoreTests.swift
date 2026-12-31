// "Shout me a coffee": coffees show smallest first with our names, the section hides when Apple supplies none, each
// outcome gets a plain message, and Apple's own test shop lists what the app asks for.
import Foundation
import StoreKitTest
import Testing
@testable import SpellItOut

/// A stand-in App Store.
private struct FakeShop: CoffeeShop {
    var found: [Coffee] = []
    var failLoad = false
    var outcome: Result<CoffeeOutcome, URLError> = .success(.thanked)

    func coffees(_ ids: [String]) async throws -> [Coffee] {
        if failLoad { throw URLError(.notConnectedToInternet) }
        return found
    }
    func buy(_ id: String) async throws -> CoffeeOutcome { try outcome.get() }
    func finishLatePurchases() async {}
}

/// Finds the test bundle.
private final class BundleMarker {}

@MainActor
@Suite(.serialized)
struct CoffeeStoreTests {
    private static let small = Coffee(id: "com.mahoney.mywordgames.tip.small", name: "Small", price: "A$1.99")
    private static let apple = [Coffee(id: "com.mahoney.mywordgames.tip.large", name: "Big", price: "A$9.99"),
                                small, Coffee(id: "com.other.unknown", name: "?", price: "A$1")]

    @Test func coffeesAreOrderedAndNamedAndUnknownOnesDropped() async {
        let store = CoffeeStore(shop: FakeShop(found: Self.apple))
        await store.load()
        #expect(store.coffees.map(\.name) == ["Small coffee", "Coffee and cake"])
        #expect(store.coffees.map(\.price) == ["A$1.99", "A$9.99"]) // Apple's prices are kept
    }

    @Test func noCoffeesWhenTheAppStoreFails() async {
        let store = CoffeeStore(shop: FakeShop(failLoad: true))
        await store.load()
        #expect(store.coffees.isEmpty)
    }

    @Test(arguments: [(CoffeeOutcome.thanked, "Thank you"), (.pending, "waiting for approval"),
                      (.unverified, "couldn't confirm")])
    func eachOutcomeSaysWhatHappened(outcome: CoffeeOutcome, words: String) async {
        let store = CoffeeStore(shop: FakeShop(found: Self.apple, outcome: .success(outcome)))
        await store.buy(Self.small)
        #expect(store.message?.contains(words) == true)
        #expect(store.details == nil && store.buying == nil)
        await store.load()
        #expect(store.message == nil) // gone the next time Settings opens
    }

    @Test func cancellingSaysNothingAndAFailureSaysNotCharged() async {
        let cancelled = CoffeeStore(shop: FakeShop(outcome: .success(.cancelled)))
        await cancelled.buy(Self.small)
        #expect(cancelled.message == nil)
        let failed = CoffeeStore(shop: FakeShop(outcome: .failure(URLError(.timedOut))))
        await failed.buy(Self.small)
        #expect(failed.message?.contains("haven't been charged") == true && failed.details != nil)
    }

    /// The real loading code against Apple's test shop. Buying is tried by hand from Xcode before a release: on a
    /// freshly cleared simulator, Apple's purchase step waits for an Apple Account sign-in.
    @Test func applesTestShopListsEveryCoffee() async throws {
        let url = try #require(Bundle(for: BundleMarker.self).url(forResource: "SpellItOut", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        let shop = AppStoreCoffeeShop()
        // Asked directly first, because the store hides a loading error by design.
        #expect(try await shop.coffees(CoffeeStore.catalogue.map(\.id)).count == 3)
        let store = CoffeeStore(shop: shop)
        await store.load()
        #expect(store.coffees.map(\.id) == CoffeeStore.catalogue.map(\.id))
    }
}
