import SwiftUI

/// Quick-note scratchpad module — always-on, auto-saved, no permissions required.
@MainActor
final class NotesModule: NotchModule {

    static let moduleID = "notes"

    let id = moduleID
    let title = "Notes"
    let icon = "note.text"

    let store: NotesStore

    init(store: NotesStore) {
        self.store = store
    }

    func makeExpandedView() -> AnyView {
        AnyView(NotesView(store: store))
    }

    // No live activity for Notes.
}
