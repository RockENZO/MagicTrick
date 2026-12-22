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

        // Run every trick check before failing, so one CI log shows all of them.
        var failures: [String] = []
        if !brushedCardKeepsTheSeenPick() {
            failures.append("Brushing a card without flipping it must not replace the card the spectator saw")
        }
        if !unseenCardIsNotAPick() {
            failures.append("A card that never flipped must not count as the spectator's pick")
        }
        for sameCardAgain in [false, true] {
            if let problem = magicSurvivesPullingBack(sameCardAgain: sameCardAgain) { failures.append(problem) }
        }
        guard failures.isEmpty else { throw TestFailure(failures.joined(separator: "; ")) }
        print("Chosen card checks passed")
    }

    private static func flip(_ trick: TrickViewModel, _ index: Int) {
        trick.beginPeek(id: trick.deck[index].id, touchLocation: .zero)
        trick.updatePeekOffset(currentLocation: CGPoint(x: 0, y: -80))
    }

    @MainActor private static func brushedCardKeepsTheSeenPick() -> Bool {
        let trick = TrickViewModel()
        trick.onRotateToLandscape()
        let seen = trick.deck[10].fullName
        flip(trick, 10)
        trick.releasePeek(at: 10)
        // Within the two-second display, a finger brushes another card but never turns it over.
        trick.beginPeek(id: trick.deck[20].id, touchLocation: .zero)
        trick.updatePeekOffset(currentLocation: CGPoint(x: 0, y: -10))
        trick.releasePeek(at: 20)
        trick.onRotateToPortrait()
        return trick.chosenCard?.fullName == seen && trick.hasPickedCard
    }

    @MainActor private static func unseenCardIsNotAPick() -> Bool {
        let trick = TrickViewModel()
        trick.onRotateToLandscape()
        trick.beginPeek(id: trick.deck[10].id, touchLocation: .zero)
        trick.updatePeekOffset(currentLocation: CGPoint(x: 0, y: -10))
        trick.releasePeek(at: 10)
        trick.onRotateToPortrait()
        return trick.chosenCard == nil && !trick.hasPickedCard
    }

    /// The magician flips a card, drags it back into the fan, then pulls a card again.
    @MainActor private static func magicSurvivesPullingBack(sameCardAgain: Bool) -> String? {
        let trick = TrickViewModel()
        trick.onRotateToLandscape()
        let chosen = trick.deck[10].fullName
        flip(trick, 10)
        trick.onRotateToPortrait()
        trick.onShakeStart()
        trick.secretTriggerTapped()
        trick.onShakeEnd()
        trick.onRotateToLandscape()

        flip(trick, 30)
        trick.updatePeekOffset(currentLocation: .zero)
        trick.releasePeek(at: 30)
        let second = sameCardAgain ? 30 : 40
        flip(trick, second)

        let label = sameCardAgain ? "same card again" : "another card"
        guard trick.deck[second].fullName == chosen else { return "Magic reveal shows the wrong card (\(label))" }
        let faces = Set(trick.deck.map(\.fullName)).count
        return faces == 52 ? nil : "Deck holds \(faces) distinct cards instead of 52 after pulling \(label)"
    }

    struct TestFailure: LocalizedError {
        let errorDescription: String?
        init(_ message: String) { errorDescription = message }
    }
}
