import Foundation
import Combine

/// Thread-safe priority queue for transient live activities shown while the notch is collapsed.
@MainActor
final class LiveActivityQueue: ObservableObject {

    @Published private(set) var current: LiveActivity?

    private var queue: [LiveActivity] = []
    private var dismissTask: Task<Void, Never>?

    // MARK: - Public

    func enqueue(_ activity: LiveActivity) {
        queue.append(activity)
        queue.sort { $0.priority > $1.priority }
        if current == nil {
            showNext()
        }
    }

    func dismiss(_ id: UUID) {
        if current?.id == id {
            current = nil
            dismissTask?.cancel()
            showNext()
        } else {
            queue.removeAll { $0.id == id }
        }
    }

    // MARK: - Private

    private func showNext() {
        guard !queue.isEmpty else { return }
        let next = queue.removeFirst()
        current = next

        guard next.duration > 0 else { return }
        dismissTask?.cancel()
        dismissTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(next.duration))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                self?.current = nil
                self?.showNext()
            }
        }
    }
}
