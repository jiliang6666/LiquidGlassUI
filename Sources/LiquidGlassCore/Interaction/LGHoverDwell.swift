import Foundation
import Observation

/// Delays hover state activation to avoid mounting heavy interactive card layers during quick pointer sweeps.
@MainActor
@Observable
public final class LGHoverDwell {
    public typealias Wait = @MainActor (Duration) async throws -> Void

    public private(set) var pointerInside = false
    public private(set) var isHovered = false

    private var isEnabled = false
    private var isScrolling = false
    public private(set) var hoverTask: Task<Void, Never>?

    public static let defaultDelay: Duration = .milliseconds(120)
    private let delay: Duration
    private let wait: Wait

    public init(
        delay: Duration = LGHoverDwell.defaultDelay,
        wait: @escaping Wait = { try await Task.sleep(for: $0) }
    ) {
        self.delay = delay
        self.wait = wait
    }

    public func update(pointerInside: Bool, isEnabled: Bool, isScrolling: Bool) {
        self.pointerInside = pointerInside
        self.isEnabled = isEnabled
        self.isScrolling = isScrolling
        hoverTask?.cancel()
        hoverTask = nil

        guard pointerInside, isEnabled, !isScrolling else {
            isHovered = false
            return
        }
        guard !isHovered else { return }

        let wait = self.wait
        let delay = self.delay
        hoverTask = Task { @MainActor [weak self, wait] in
            do {
                try await wait(delay)
            } catch {
                return
            }
            guard let self,
                  !Task.isCancelled,
                  self.pointerInside,
                  self.isEnabled,
                  !self.isScrolling
            else { return }
            self.isHovered = true
            self.hoverTask = nil
        }
    }

    public func reset() {
        hoverTask?.cancel()
        hoverTask = nil
        pointerInside = false
        isHovered = false
        isEnabled = false
        isScrolling = false
    }
}
