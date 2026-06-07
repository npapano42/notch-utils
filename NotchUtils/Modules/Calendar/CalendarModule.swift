import SwiftUI

/// Read-only calendar module: upcoming events list + pre-meeting peek alerts.
@MainActor
final class CalendarModule: NotchModule {

    static let moduleID = "calendar"

    let id = moduleID
    let title = "Calendar"
    let icon = "calendar"

    let store: CalendarStore
    private let activityProvider: CalendarLiveActivityProvider

    init(store: CalendarStore, activityQueue: LiveActivityQueue) {
        self.store = store
        activityProvider = CalendarLiveActivityProvider(activityQueue: activityQueue)
        activityProvider.store = store
        store.start()
        activityProvider.start()
    }

    func makeExpandedView() -> AnyView {
        AnyView(CalendarView(store: store))
    }

    var liveActivityProvider: (any LiveActivityProviding)? { activityProvider }
}
