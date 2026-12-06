import Foundation

// The macOS regression executable exercises SwiftUI view-model state without
// a phone's haptics. The iOS build uses the real UIKit implementation.
final class HapticManager {
    static let shared = HapticManager()
    func cardLift() {}
    func cardFlip() {}
    func cardDrop() {}
    func magicSignal() {}
    func reveal() {}
    func shuffle() {}
}

@main
struct PeekLifecycleTests {
    @MainActor static func main() async throws {
        let trick = TrickViewModel()
        let first = trick.deck[0].id
        let second = trick.deck[1].id
        trick.onRotateToLandscape()
        trick.beginPeek(id: first, touchLocation: .zero)
        trick.releasePeek(at: 0)
        trick.beginPeek(id: second, touchLocation: .zero)
        trick.updatePeekOffset(currentLocation: CGPoint(x: 0, y: -80))
        try await Task.sleep(for: .milliseconds(300))
        guard trick.peekedCardID == second && trick.deck[1].isFaceUp else {
            throw TestFailure("The earlier release must not clear a newer peek")
        }

        trick.resetDeck()
        trick.onRotateToLandscape()
        let sameCard = trick.deck[0].id
        trick.beginPeek(id: sameCard, touchLocation: .zero)
        trick.releasePeek(at: 0)
        trick.beginPeek(id: sameCard, touchLocation: .zero)
        try await Task.sleep(for: .milliseconds(300))
        guard trick.peekedCardID == sameCard else {
            throw TestFailure("Reopening the same card starts a different peek")
        }

        trick.releasePeek(at: 0)
        try await Task.sleep(for: .milliseconds(300))
        guard trick.peekedCardID == nil else {
            throw TestFailure("The current release still clears its own peek")
        }
        print("Card peek lifecycle checks passed")
    }

    struct TestFailure: LocalizedError {
        let errorDescription: String?
        init(_ message: String) { errorDescription = message }
    }
}
