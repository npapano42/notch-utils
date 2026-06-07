import AppKit
import EventKit
import Foundation
import Combine

/// Fetches and caches upcoming calendar events using EventKit.
/// Read-only; does not create or modify events.
@MainActor
final class CalendarStore: ObservableObject {

    @Published private(set) var events: [CalendarEventSummary] = []
    @Published private(set) var authorizationStatus: EKAuthorizationStatus

    private let eventStore = EKEventStore()
    private var storeObserver: NSObjectProtocol?

    // MARK: - Init

    init() {
        authorizationStatus = EKEventStore.authorizationStatus(for: .event)
    }

    // MARK: - Lifecycle

    func start() {
        let status = EKEventStore.authorizationStatus(for: .event)
        authorizationStatus = status
        if authorized {
            fetchEvents()
            observeStoreChanges()
        }
    }

    func stop() {
        if let obs = storeObserver {
            NotificationCenter.default.removeObserver(obs)
            storeObserver = nil
        }
    }

    // MARK: - Access request

    func requestAccess() async {
        do {
            let granted = try await eventStore.requestFullAccessToEvents()
            authorizationStatus = granted ? .fullAccess : .denied
            if granted {
                fetchEvents()
                observeStoreChanges()
            }
        } catch {
            authorizationStatus = .denied
        }
    }

    func openSystemSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!
        NSWorkspace.shared.open(url)
    }

    // MARK: - Fetching

    func fetchEvents() {
        let now = Date()
        let end = Calendar.current.date(byAdding: .hour, value: 24, to: now) ?? now
        let predicate = eventStore.predicateForEvents(withStart: now, end: end, calendars: nil)
        events = eventStore.events(matching: predicate)
            .map { CalendarEventSummary(event: $0) }
            .sorted { $0.startDate < $1.startDate }
    }

    // MARK: - Derived

    var authorized: Bool {
        authorizationStatus == .fullAccess
    }

    /// Nearest non-all-day future event. Used by DashboardView.
    var nextEvent: CalendarEventSummary? {
        events.first(where: { !$0.isAllDay && $0.startDate > Date() })
    }

    /// One-line summary for DashboardView.
    var summary: String {
        nextEvent?.summary ?? "No upcoming events"
    }

    // MARK: - Private

    private func observeStoreChanges() {
        storeObserver = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: eventStore,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.fetchEvents() }
        }
    }
}
