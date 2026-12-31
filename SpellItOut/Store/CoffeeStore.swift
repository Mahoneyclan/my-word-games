// "Shout me a coffee": the app is free, with three optional coffees as consumable in-app purchases. They unlock
// nothing. If Apple can't supply them, the list is empty and the Support section hides itself. The App Store sits
// behind `CoffeeShop`, so the rules can be tested without it.
import Foundation
import StoreKit

/// One coffee as shown: its name and Apple's localised price.
struct Coffee: Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let price: String
}

/// How a purchase ended.
enum CoffeeOutcome: Equatable, Sendable {
    case thanked
    /// Waiting for approval (Ask to Buy); it completes later on its own.
    case pending
    case cancelled
    /// Apple's signature didn't check out, so it isn't counted.
    case unverified
}

/// Where coffees come from: the App Store in the app, a stand-in in tests.
protocol CoffeeShop: Sendable {
    func coffees(_ ids: [String]) async throws -> [Coffee]
    func buy(_ id: String) async throws -> CoffeeOutcome
    /// Finishes purchases that complete outside a purchase call. Runs for as long as the app does.
    func finishLatePurchases() async
}

/// The coffees and the last purchase's result, for the Support section.
@MainActor
@Observable
final class CoffeeStore {
    /// Product IDs, smallest first, with their names on screen. Permanent: they must match App Store Connect
    /// and `SpellItOut.storekit`.
    nonisolated static let catalogue: [(id: String, name: String)] = [
        ("com.mahoney.mywordgames.tip.small", "Small coffee"),
        ("com.mahoney.mywordgames.tip.medium", "Large coffee"),
        ("com.mahoney.mywordgames.tip.large", "Coffee and cake"),
    ]

    /// The coffees Apple supplied, in catalogue order; empty hides the section.
    private(set) var coffees: [Coffee] = []
    /// The coffee being bought, so its button shows progress and the others wait.
    private(set) var buying: String?
    /// Shown after a purchase: a thank-you, or why it didn't go through.
    private(set) var message: String?
    /// Technical detail for a failure, behind "Details".
    private(set) var details: String?

    private let shop: any CoffeeShop

    init(shop: any CoffeeShop) { self.shop = shop }

    /// The App Store, or a stand-in under tests.
    static func forThisLaunch() -> CoffeeStore {
        #if DEBUG
        // Unit tests launch the app too. If it connected to the App Store first, the coffee tests' requests
        // would go to Apple's server instead of the test shop.
        let inUnitTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        if inUnitTests || CommandLine.arguments.contains("-uiTestFreshGames") {
            return CoffeeStore(shop: SampleCoffeeShop())
        }
        #endif
        return CoffeeStore(shop: AppStoreCoffeeShop())
    }

    /// Call once, when the app opens.
    func finishLatePurchases() async { await shop.finishLatePurchases() }

    /// Called each time Settings opens, so the coffees appear once the phone is back online.
    func load() async {
        guard buying == nil else { return }
        message = nil
        details = nil
        // No coffees (offline, or none set up) just hides the section; nothing else depends on them.
        coffees = Self.ordered((try? await shop.coffees(Self.catalogue.map(\.id))) ?? [])
    }

    /// Buys one coffee. Nothing is unlocked; the result is only a message.
    func buy(_ coffee: Coffee) async {
        guard buying == nil else { return }
        buying = coffee.id
        message = nil
        details = nil
        defer { buying = nil }
        do {
            message = Self.message(for: try await shop.buy(coffee.id))
        } catch {
            message = "That didn't go through. You haven't been charged."
            details = error.localizedDescription
        }
    }

    /// Keeps only known coffees, smallest first, with our names.
    private static func ordered(_ found: [Coffee]) -> [Coffee] {
        catalogue.compactMap { entry in
            found.first { $0.id == entry.id }.map { Coffee(id: $0.id, name: entry.name, price: $0.price) }
        }
    }

    /// What to say after a purchase; nil when the person cancelled.
    private static func message(for outcome: CoffeeOutcome) -> String? {
        switch outcome {
        case .thanked: "Thank you! That really helps."
        case .pending: "Your coffee is waiting for approval. Thank you!"
        case .cancelled: nil
        case .unverified: "The App Store couldn't confirm that, so it wasn't counted."
        }
    }
}

/// The real App Store, through StoreKit 2.
struct AppStoreCoffeeShop: CoffeeShop {
    func coffees(_ ids: [String]) async throws -> [Coffee] {
        try await Product.products(for: ids).map { Coffee(id: $0.id, name: $0.displayName, price: $0.displayPrice) }
    }

    func buy(_ id: String) async throws -> CoffeeOutcome {
        guard let product = try await Product.products(for: [id]).first else { throw StoreKitError.notAvailableInStorefront }
        switch try await product.purchase() {
        case .success(.verified(let transaction)):
            await transaction.finish() // a consumable: finishing it is all that's needed
            return .thanked
        case .success(.unverified(let transaction, _)):
            await transaction.finish()
            return .unverified
        case .pending: return .pending
        case .userCancelled: return .cancelled
        @unknown default: return .cancelled
        }
    }

    func finishLatePurchases() async {
        for await update in Transaction.updates {
            if case .verified(let transaction) = update { await transaction.finish() }
        }
    }
}

#if DEBUG
/// Tests: sample prices (Apple sets the real ones), and no App Store.
struct SampleCoffeeShop: CoffeeShop {
    func coffees(_ ids: [String]) async throws -> [Coffee] {
        zip(ids, ["$1.99", "$4.99", "$9.99"]).map { Coffee(id: $0, name: "", price: $1) }
    }
    func buy(_ id: String) async throws -> CoffeeOutcome { .thanked }
    func finishLatePurchases() async {}
}
#endif
