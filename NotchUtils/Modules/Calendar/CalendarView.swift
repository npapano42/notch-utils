import SwiftUI

/// Expanded view for the Calendar module.
struct CalendarView: View {
    @ObservedObject var store: CalendarStore

    var body: some View {
        VStack(spacing: 0) {
            header

            Divider().background(.white.opacity(0.1))

            if store.authorized {
                eventList
            } else {
                unauthorizedState
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Label("Calendar", systemImage: "calendar")
                .font(.system(size: 13, weight: .semibold))
            Spacer()
            if store.authorized {
                Text("Next 24h")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    // MARK: - Event list

    private var eventList: some View {
        ScrollView {
            if store.events.isEmpty {
                emptyState
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(store.events) { event in
                        EventRow(event: event)
                        if event.id != store.events.last?.id {
                            Divider()
                                .background(.white.opacity(0.08))
                                .padding(.leading, 16)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "calendar.badge.checkmark")
                .font(.system(size: 28))
                .foregroundStyle(.white.opacity(0.3))
            Text("No events in the next 24 hours")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    // MARK: - Unauthorized state

    private var unauthorizedState: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 28))
                .foregroundStyle(.white.opacity(0.3))

            Text("Calendar access required")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))

            Text("NotchUtils needs access to show\nyour upcoming events.")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.4))
                .multilineTextAlignment(.center)

            if store.authorizationStatus == .denied {
                Button("Open System Settings") {
                    store.openSystemSettings()
                }
                .buttonStyle(NotchCapsuleButtonStyle())
            } else {
                Button("Grant Calendar Access") {
                    Task { await store.requestAccess() }
                }
                .buttonStyle(NotchCapsuleButtonStyle())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 30)
        .padding(.horizontal, 24)
    }
}

// MARK: - Event row

private struct EventRow: View {
    let event: CalendarEventSummary

    var body: some View {
        HStack(spacing: 10) {
            // Time column
            Text(event.timeLabel)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.5))
                .frame(width: 54, alignment: .trailing)

            // Title
            Text(event.title)
                .font(.system(size: 12))
                .foregroundStyle(.white)
                .lineLimit(1)

            Spacer()

            if event.isAllDay {
                Text("All Day")
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(0.4))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.white.opacity(0.1))
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

// MARK: - Shared button style

private struct NotchCapsuleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(.white.opacity(configuration.isPressed ? 0.25 : 0.15))
            .clipShape(Capsule())
    }
}
