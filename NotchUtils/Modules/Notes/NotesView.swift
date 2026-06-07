import SwiftUI

/// Full expanded view for the Notes module: a plain text scratchpad.
struct NotesView: View {
    @ObservedObject var store: NotesStore

    var body: some View {
        VStack(spacing: 0) {
            // Header — matches AIAgentView style
            HStack {
                Label("Notes", systemImage: "note.text")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                if !store.text.isEmpty {
                    Text("\(store.text.count) chars")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.35))
                        .monospacedDigit()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 8)

            Divider().background(.white.opacity(0.1))

            ZStack(alignment: .topLeading) {
                // Placeholder
                if store.text.isEmpty {
                    Text("Start typing…")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.3))
                        .padding(.horizontal, 20)
                        .padding(.top, 10)
                        .allowsHitTesting(false)
                }

                TextEditor(text: $store.text)
                    .font(.system(size: 12))
                    .foregroundStyle(.white)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
