import EventKit
import Foundation

/// A value-type snapshot of an EKEvent — decoupled from EventKit for testability.
struct CalendarEventSummary: Identifiable, Equatable {
    let id: String
    let title: String
    let startDate: Date
    let endDate: Date
    let isAllDay: Bool

    // MARK: - Init from EKEvent

    init(event: EKEvent) {
        id        = event.eventIdentifier ?? UUID().uuidString
        title     = event.title ?? "Untitled"
        startDate = event.startDate
        endDate   = event.endDate
        isAllDay  = event.isAllDay
    }

    /// Injectable init for unit tests (no EKEvent required).
    init(id: String = UUID().uuidString,
         title: String,
         startDate: Date,
         endDate: Date,
         isAllDay: Bool = false) {
        self.id        = id
        self.title     = title
        self.startDate = startDate
        self.endDate   = endDate
        self.isAllDay  = isAllDay
    }

    // MARK: - Derived

    /// Short time string ("2:30 PM") or "All Day".
    var timeLabel: String {
        if isAllDay { return "All Day" }
        let f = DateFormatter()
        f.timeStyle = .short
        f.dateStyle = .none
        return f.string(from: startDate)
    }

    /// Single-line summary for Dashboard / peek subtitle.
    var summary: String { "\(timeLabel) · \(title)" }

    // MARK: - Alert logic (pure, injectable date for testing)

    /// Returns `true` when this non-all-day event starts within the next 5 minutes.
    static func shouldAlert(event: CalendarEventSummary, now: Date = Date()) -> Bool {
        guard !event.isAllDay else { return false }
        let diff = event.startDate.timeIntervalSince(now)
        return diff >= 0 && diff <= 5 * 60
    }

    /// Whole minutes until event start (floored, min 1).
    static func minutesUntil(event: CalendarEventSummary, now: Date = Date()) -> Int {
        max(1, Int(event.startDate.timeIntervalSince(now) / 60))
    }
}
