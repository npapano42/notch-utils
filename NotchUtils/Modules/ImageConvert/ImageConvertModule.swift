import SwiftUI

/// Module that owns the image-conversion store.
/// The expanded view shows recent conversions and quality settings.
/// Drop handling is wired at the AppKit layer in NotchWindowController.
@MainActor
final class ImageConvertModule: NotchModule {

    static let moduleID = "convert"

    let id    = moduleID
    let title = "Convert"
    let icon  = "photo.on.rectangle.angled"

    let store: ConversionStore

    init(activityQueue: LiveActivityQueue) {
        store = ConversionStore(activityQueue: activityQueue)
    }

    func makeExpandedView() -> AnyView {
        AnyView(ImageConvertView(store: store))
    }

    // Peeks are enqueued directly by ConversionStore; no provider needed.
    var liveActivityProvider: (any LiveActivityProviding)? { nil }
}
